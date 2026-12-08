"""
Resilient Ollama client used by every agent.

Key behaviours:
* default model is ``gemma4:12b`` (strict: no silent substitution);
* explicit health-check + "model not installed" diagnostics with the exact
  ``ollama pull`` command;
* JSON mode with retries and schema validation (see ``structured.py``);
* optional on-disk response cache for reproducible/offline development;
* deterministic offline mode so the studio can still run in CI without a GPU.
"""
from __future__ import annotations

import hashlib
import json
import logging
import os
import subprocess
import threading
import time
from typing import Any, Dict, List, Optional, Tuple

import requests

from . import structured

logger = logging.getLogger("OllamaClient")

DEFAULT_MODEL = "gemma4:12b"


class OllamaClient:
    def __init__(
        self,
        base_url: str = "http://localhost:11434",
        default_model: str = DEFAULT_MODEL,
        timeout: int = 240,
        offline: bool = False,
        cache_dir: Optional[str] = None,
        enable_cache: bool = False,
        num_ctx: int = 8192,
        num_predict: int = 1600,
        keep_alive: str = "30m",
    ):
        self.base_url = base_url.rstrip("/")
        self.default_model = default_model or DEFAULT_MODEL
        self.timeout = timeout
        self.offline = offline
        self.cache_dir = cache_dir
        self.enable_cache = enable_cache and bool(cache_dir)
        self.num_ctx = num_ctx
        self.num_predict = num_predict
        self.keep_alive = keep_alive
        self._lock = threading.Lock()
        self.stats: Dict[str, Any] = {
            "calls": 0,
            "json_calls": 0,
            "cache_hits": 0,
            "errors": 0,
            "fallbacks": 0,
            "prompt_chars": 0,
            "response_chars": 0,
            "total_seconds": 0.0,
            "model": self.default_model,
        }
        self.last_raw_response: str = ""
        self.is_connected = False if offline else self.check_connection()
        if self.enable_cache:
            os.makedirs(self.cache_dir, exist_ok=True)

    # ------------------------------------------------------------------
    # Diagnostics
    # ------------------------------------------------------------------
    def check_connection(self) -> bool:
        if self.offline:
            return False
        try:
            response = requests.get(f"{self.base_url}/api/tags", timeout=2)
            if response.status_code == 200:
                logger.info("Ollama connesso su %s", self.base_url)
                return True
        except Exception as exc:
            logger.warning("Ollama non raggiungibile (%s): uso la modalita offline se configurata.", exc)
        return False

    def list_models(self) -> List[str]:
        if self.offline:
            return []
        try:
            response = requests.get(f"{self.base_url}/api/tags", timeout=5)
            if response.status_code == 200:
                return [m.get("name", "") for m in response.json().get("models", []) if m.get("name")]
        except Exception:
            pass
        return []

    def model_available(self, model: Optional[str] = None) -> bool:
        target = (model or self.default_model).strip()
        installed = self.list_models()
        if not installed:
            return False
        if target in installed:
            return True
        # Accept e.g. gemma4:12b when Ollama reports gemma4:12b-q4_0.
        base, _, tag = target.partition(":")
        for name in installed:
            name_base, _, name_tag = name.partition(":")
            if name_base == base and (not tag or name_tag == tag or name_tag.startswith(tag)):
                return True
        return False

    def model_diagnostic(self, model: Optional[str] = None) -> str:
        target = (model or self.default_model).strip()
        if self.offline:
            return f"Modalita offline attiva (modello richiesto: {target})."
        installed = self.list_models()
        if target in installed:
            return f"Modello '{target}' installato."
        return (
            f"Modello '{target}' non trovato. Installa con: ollama pull {target}\n"
            f"Modelli disponibili: {', '.join(installed) if installed else 'nessuno'}"
        )

    def ensure_model(self, model: Optional[str] = None, auto_pull: bool = False) -> bool:
        target = (model or self.default_model).strip()
        if self.offline:
            return False
        if self.model_available(target):
            return True
        logger.warning(self.model_diagnostic(target))
        if auto_pull:
            try:
                print(f"[OllamaClient] Download del modello richiesto: ollama pull {target}")
                subprocess.run(["ollama", "pull", target], check=False, timeout=3600)
                return self.model_available(target)
            except Exception as exc:
                logger.error("Auto-pull fallito per %s: %s", target, exc)
        return False

    def describe(self) -> str:
        with self._lock:
            stats = dict(self.stats)
        average = stats["total_seconds"] / stats["calls"] if stats["calls"] else 0.0
        return (
            f"modello={self.default_model} | connesso={self.is_connected} | offline={self.offline} | "
            f"chiamate={stats['calls']} | json={stats['json_calls']} | cache={stats['cache_hits']} | "
            f"fallback={stats['fallbacks']} | errori={stats['errors']} | media={average:.1f}s"
        )

    # ------------------------------------------------------------------
    # Chat
    # ------------------------------------------------------------------
    def _cache_key(self, system_prompt: str, user_prompt: str, model: str, temperature: float, format_json: bool) -> str:
        digest = hashlib.sha256(
            "\u0001".join([model, str(temperature), str(format_json), system_prompt, user_prompt]).encode("utf-8")
        ).hexdigest()
        return digest

    def _read_cache(self, key: str) -> Optional[str]:
        if not self.enable_cache:
            return None
        path = os.path.join(self.cache_dir, "llm", f"{key}.json")
        if not os.path.exists(path):
            return None
        try:
            with open(path, "r", encoding="utf-8") as handle:
                return str(json.load(handle).get("content", ""))
        except Exception:
            return None

    def _write_cache(self, key: str, content: str, meta: Dict[str, Any]) -> None:
        if not self.enable_cache:
            return
        directory = os.path.join(self.cache_dir, "llm")
        os.makedirs(directory, exist_ok=True)
        path = os.path.join(directory, f"{key}.json")
        try:
            with open(path, "w", encoding="utf-8") as handle:
                json.dump({"content": content, "meta": meta}, handle, ensure_ascii=False, indent=2)
        except Exception:
            pass

    def _http_chat(
        self,
        model: str,
        system_prompt: str,
        user_prompt: str,
        temperature: float,
        format_json: bool,
        retries: int,
    ) -> Optional[str]:
        payload: Dict[str, Any] = {
            "model": model,
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
            "options": {
                "temperature": temperature,
                "num_ctx": self.num_ctx,
                "num_predict": self.num_predict,
            },
            "stream": False,
            "keep_alive": self.keep_alive,
        }
        if format_json:
            payload["format"] = "json"

        for attempt in range(retries + 1):
            started = time.time()
            try:
                response = requests.post(f"{self.base_url}/api/chat", json=payload, timeout=self.timeout)
                elapsed = time.time() - started
                with self._lock:
                    self.stats["total_seconds"] += elapsed
                if response.status_code == 200:
                    data = response.json()
                    content = str(data.get("message", {}).get("content", "")).strip()
                    if content:
                        return content
                    logger.warning("Risposta Ollama vuota (tentativo %s/%s)", attempt + 1, retries + 1)
                elif response.status_code == 404:
                    logger.error(
                        "Modello '%s' non trovato su Ollama. Esegui: ollama pull %s",
                        model, model,
                    )
                    with self._lock:
                        self.stats["errors"] += 1
                    return None
                else:
                    logger.error("Ollama HTTP %s: %s", response.status_code, response.text[:400])
                    with self._lock:
                        self.stats["errors"] += 1
            except requests.exceptions.Timeout:
                logger.warning("Timeout Ollama (%ss) al tentativo %s/%s", self.timeout, attempt + 1, retries + 1)
                with self._lock:
                    self.stats["errors"] += 1
            except Exception as exc:
                logger.error("Errore di comunicazione con Ollama: %s", exc)
                with self._lock:
                    self.stats["errors"] += 1
            if attempt < retries:
                time.sleep(min(6.0, 1.5 * (attempt + 1)))
        return None

    def chat(
        self,
        system_prompt: str,
        user_prompt: str,
        model: Optional[str] = None,
        temperature: float = 0.3,
        *,
        format_json: bool = False,
        retries: int = 1,
        use_cache: bool = True,
    ) -> str:
        selected_model = (model or self.default_model).strip()
        with self._lock:
            self.stats["calls"] += 1
            self.stats["prompt_chars"] += len(system_prompt) + len(user_prompt)

        if self.offline:
            with self._lock:
                self.stats["fallbacks"] += 1
            return self._simulate_response(system_prompt, user_prompt)

        if not self.is_connected:
            self.is_connected = self.check_connection()
        if not self.is_connected:
            with self._lock:
                self.stats["fallbacks"] += 1
            return self._simulate_response(system_prompt, user_prompt)

        cache_key = self._cache_key(system_prompt, user_prompt, selected_model, temperature, format_json)
        if use_cache:
            cached = self._read_cache(cache_key)
            if cached is not None:
                with self._lock:
                    self.stats["cache_hits"] += 1
                return cached

        content = self._http_chat(selected_model, system_prompt, user_prompt, temperature, format_json, retries)
        if content is None:
            with self._lock:
                self.stats["fallbacks"] += 1
            content = self._simulate_response(system_prompt, user_prompt)
        else:
            self.last_raw_response = content
            self._write_cache(cache_key, content, {"model": selected_model, "temperature": temperature})
        with self._lock:
            self.stats["response_chars"] += len(content)
        return content

    # ------------------------------------------------------------------
    # JSON chat with validation + repair loop
    # ------------------------------------------------------------------
    def chat_json(
        self,
        system_prompt: str,
        user_prompt: str,
        schema: Optional[Dict[str, Any]] = None,
        model: Optional[str] = None,
        temperature: float = 0.2,
        retries: int = 1,
    ) -> Optional[Dict[str, Any]]:
        """Returns a validated JSON object, or ``None`` if the model failed."""
        with self._lock:
            self.stats["json_calls"] += 1

        if self.offline:
            return None

        guard = (
            "\n\nREGOLE DI OUTPUT OBBLIGATORIE:\n"
            "- Rispondi ESCLUSIVAMENTE con un oggetto JSON valido (nessun markdown, nessuna introduzione).\n"
            "- Usa esclusivamente i campi richiesti; i numeri devono essere numeri JSON.\n"
            "- Non inventare ID diversi da quelli indicati."
        )
        attempt = 0
        last_errors: List[str] = []
        while attempt <= retries:
            prompt = user_prompt if attempt == 0 else (
                user_prompt
                + "\n\nLa tua risposta precedente non rispettava il contratto JSON. "
                + "Correggi questi problemi e restituisci solo l'oggetto JSON:\n- "
                + "\n- ".join(last_errors[:10])
            )
            raw = self.chat(system_prompt + guard, prompt, model=model, temperature=temperature, format_json=True, retries=1)
            data = structured.extract_json(raw)
            if not isinstance(data, dict):
                last_errors = ["output non parsabile come oggetto JSON"]
                attempt += 1
                continue
            if schema is not None:
                errors = structured.validate_schema(data, schema)
                if errors:
                    last_errors = errors
                    attempt += 1
                    logger.warning("Risposta JSON non conforme (tentativo %s): %s", attempt, errors[:3])
                    continue
            return data
        logger.warning("Impossibile ottenere JSON conforme dopo %s tentativi: %s", retries + 1, last_errors[:3])
        return None

    # ------------------------------------------------------------------
    # Offline fallback
    # ------------------------------------------------------------------
    def _simulate_response(self, system_prompt: str, user_prompt: str) -> str:
        """Deterministic placeholder used only when Ollama is unavailable.

        The studio never parses this as content: it switches to its own
        deterministic templates, so no placeholder text ends up in the game.
        """
        return (
            "[OFFLINE] Ollama non raggiungibile o modalita offline attiva. "
            "Nessun contenuto e stato generato dal modello. "
            f"Richiesta: {user_prompt[:120].replace(chr(10), ' ')}"
        )
