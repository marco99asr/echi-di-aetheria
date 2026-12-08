"""
Autonomous Game Development Studio for "Echi di Aetheria".

This engine is goal-driven: it builds a *valid, playable* met1n2-inspired
action MMORPG vertical slice, one verified sprint at a time.

Sprint lifecycle
----------------
1. **Goal selection** - retry failed tasks, then fix quality-gate failures,
   then close Definition-of-Done gaps, then follow the curated roadmap and only
   finally design a new expansion.
2. **Snapshot** - every watched file is captured; a failed content sprint is
   rolled back byte-for-byte.
3. **Six phases** - Game Design, Architecture/DB, Server+Client (parallel),
   2D+3D art (parallel), Integration (zones, loot, feature catalog), QA.
4. **Quality gate** - whole-project audit + Node.js/PyTest runtime; the new
   content must be reachable in game (zone, loot table, protocol, assets).
5. **Commit or rollback** - only green sprints are marked ``[VERIFIED]``.

The studio also runs without Ollama (``--offline``) using deterministic
templates, which keeps CI and regression tests meaningful.
"""
from __future__ import annotations

import datetime
import hashlib
import json
import os
import re
import signal
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from typing import Any, Callable, Dict, Iterable, List, Optional, Tuple

from rich.console import Console
from rich.panel import Panel
from rich.table import Table

from scripts_pipeline.comfyui_pipeline import ComfyUIPipeline
from scripts_pipeline.model3d_pipeline import Model3DPipeline
from scripts_pipeline.sync_items import sync_all_items

from . import catalog, structured
from .agents import (
    ArchitectAgent,
    Artist2DAgent,
    Artist3DAgent,
    AssetArtistAgent,
    BugHunterAgent,
    ClientDevAgent,
    GameDesignerAgent,
    LeadIntegratorAgent,
    OrchestratorAgent,
    QAAgent,
    ServerDevAgent,
    UXDesignerAgent,
)
from .config import OrchestratorConfig
from .ollama_client import OllamaClient
from .quality_gates import Finding, ProjectAuditor, validate_sprint_artifacts
from .roadmap import Roadmap, RoadmapTask
from .workspace import Workspace, WorkspaceSnapshot, next_numeric_id

console = Console(legacy_windows=False, safe_box=True)

WATCHED_PATHS = [
    "docs/items.json",
    "docs/mobs.json",
    "docs/skills.json",
    "docs/world_zones.json",
    "docs/NETWORK_SPEC.json",
    "docs/DB_SCHEMA.sql",
    "docs/FEATURES.json",
    "docs/drops.json",
    "docs/ASSET_MANIFEST.json",
    "docs/GDD.md",
    "docs/FEATURE_ROADMAP.md",
    "game_server/src/features",
    "game_client/scripts/features",
    "game_client/scripts/GameData.gd",
    "game_client/scripts/FeatureRegistryClient.gd",
]

# ---------------------------------------------------------------------------
# JSON contracts handed to the LLM
# ---------------------------------------------------------------------------
PHASE1_SCHEMA: Dict[str, Any] = {
    "type": "object",
    "required": ["gdd_section_title", "formula_and_rules", "feature_kind", "new_item", "new_mob"],
    "properties": {
        "gdd_section_title": {"type": "string", "min_len": 3, "max_len": 120},
        "formula_and_rules": {"type": "string", "min_len": 12, "max_len": 4000},
        "feature_kind": {"type": "enum", "values": catalog.FEATURE_KINDS},
        "new_item": {
            "type": "object",
            "required": ["name", "type", "prompt_visual", "sell_value"],
            "properties": {
                "name": {"type": "string", "min_len": 2, "max_len": 64},
                "type": {"type": "enum", "values": catalog.ITEM_TYPES},
                "prompt_visual": {"type": "string", "min_len": 4, "max_len": 300},
                "sell_value": {"type": "integer", "min": 1, "max": 5000000},
            },
        },
        "new_mob": {
            "type": "object",
            "required": ["name", "level", "max_hp", "attack_power", "defense_power"],
            "properties": {
                "name": {"type": "string", "min_len": 2, "max_len": 64},
                "level": {"type": "integer", "min": 1, "max": 120},
                "max_hp": {"type": "integer", "min": 80, "max": 250000},
                "attack_power": {"type": "integer", "min": 1, "max": 5000},
                "defense_power": {"type": "integer", "min": 0, "max": 2000},
                "speed": {"type": "number", "min": 1.0, "max": 10.0},
                "attack_range": {"type": "number", "min": 1.0, "max": 8.0},
                "aggro_range": {"type": "number", "min": 2.0, "max": 20.0},
                "prompt_visual": {"type": "string", "min_len": 4, "max_len": 300},
            },
        },
    },
}

PHASE2_SCHEMA: Dict[str, Any] = {
    "type": "object",
    "required": ["action_name", "request_fields", "response_fields", "sql_statement"],
    "properties": {
        "action_name": {"type": "string", "min_len": 3, "max_len": 64},
        "request_fields": {"type": "object"},
        "response_fields": {"type": "object"},
        "sql_statement": {"type": "string", "max_len": 2000},
        "gameplay_hook": {"type": "string", "max_len": 300},
    },
}

PHASE3_SCHEMA: Dict[str, Any] = {
    "type": "object",
    "required": ["bonus_stat", "bonus_value", "description"],
    "properties": {
        "bonus_stat": {"type": "enum", "values": ["attackPower", "defensePower", "moveSpeed", "maxHp"]},
        "bonus_value": {"type": "integer", "min": 0, "max": 500},
        "speed_multiplier": {"type": "number", "min": 1.0, "max": 3.0},
        "yang_cost": {"type": "integer", "min": 0, "max": 1000000},
        "mp_cost": {"type": "integer", "min": 0, "max": 500},
        "cooldown_sec": {"type": "number", "min": 0.0, "max": 600.0},
        "description": {"type": "string", "min_len": 3, "max_len": 300},
    },
}

PHASE4_2D_SCHEMA: Dict[str, Any] = {
    "type": "object",
    "required": ["archetype"],
    "properties": {
        "archetype": {"type": "string", "max_len": 40},
        "primary_rgb": {"type": "array", "min_items": 3, "max_items": 3},
        "secondary_rgb": {"type": "array", "min_items": 3, "max_items": 3},
        "glow_rgb": {"type": "array", "min_items": 3, "max_items": 3},
    },
}

PHASE4_3D_SCHEMA: Dict[str, Any] = {
    "type": "object",
    "required": ["mob_archetype", "item_archetype"],
    "properties": {
        "mob_archetype": {"type": "string", "max_len": 40},
        "mob_color_rgb": {"type": "array", "min_items": 3, "max_items": 3},
        "item_archetype": {"type": "string", "max_len": 40},
        "item_color_rgb": {"type": "array", "min_items": 3, "max_items": 3},
    },
}

ARCHETYPE_BY_ITEM_TYPE = {
    "weapon": "sword",
    "armor": "armor",
    "helmet": "helmet",
    "shield": "shield",
    "shoes": "shoes",
    "consumable": "potion",
    "scroll": "scroll",
    "seal": "seal",
    "gem": "gem",
    "stone": "gem",
    "ring": "ring",
    "chest": "chest",
    "book": "book",
    "herb": "herb",
    "mount": "mount",
    "relic": "relic",
    "material": "shard",
    "misc": "relic",
    "accessory": "ring",
    "broken_shard": "gem",
    "currency": "relic",
    "container": "chest",
    "tool": "scroll",
    "spirit_stone": "gem",
}

ITEM_TYPE_BY_KIND = {
    "mob_pack": "material",
    "loot_item": "consumable",
    "active_skill": "scroll",
    "boss_encounter": "weapon",
    "world_system": "relic",
    "zone_content": "seal",
}

MOB_ARCHETYPE_BY_KIND = {
    "mob_pack": "quadruped_beast",
    "boss_encounter": "humanoid_warrior",
    "active_skill": "humanoid_warrior",
    "loot_item": "relic_crystal",
    "world_system": "relic_crystal",
    "zone_content": "humanoid_warrior",
}


# ---------------------------------------------------------------------------
# Small helpers
# ---------------------------------------------------------------------------
def _js(value: Any) -> str:
    """Returns a safely escaped JavaScript string literal."""
    return json.dumps(str(value), ensure_ascii=False)


def _gd(value: Any) -> str:
    """Returns a safely escaped GDScript string literal."""
    return '"' + str(value).replace("\\", "\\\\").replace('"', '\\"').replace("\n", " ") + '"'


def _sanitize_rgb(value: Any, fallback: Tuple[int, int, int]) -> List[int]:
    if isinstance(value, list) and len(value) >= 3:
        try:
            return [max(0, min(255, int(v))) for v in value[:3]]
        except (TypeError, ValueError):
            pass
    return list(fallback)


def _humanize_short_title(title: str) -> str:
    text = re.sub(
        r"^(Implementazione|Sviluppo|Aggiunta|Definizione|Creazione|Bilanciamento|Integrazione|Rifinitura|Pulizia)\s+"
        r"(del|della|dei|delle|di|dello|degli)?\s*",
        "",
        title.strip(),
        flags=re.IGNORECASE,
    )
    text = re.sub(r"\s*\([^)]*\)", "", text).strip(" .:-")
    return text[:48] or "Aetheria"


def _as_list(value: Any) -> List[Any]:
    return value if isinstance(value, list) else []


# ---------------------------------------------------------------------------
# Engine
# ---------------------------------------------------------------------------
class AutonomousStudioEngine:
    def __init__(
        self,
        config: Optional[OrchestratorConfig] = None,
        interval_seconds: int = 3,
        parallel: Optional[bool] = None,
        offline: Optional[bool] = None,
        dry_run: bool = False,
    ):
        self.config = config or OrchestratorConfig()
        self.interval_seconds = interval_seconds
        self.parallel_agents = self.config.parallel_agents if parallel is None else parallel
        self.offline = self.config.offline if offline is None else offline
        self.dry_run = dry_run

        self.ws = Workspace(self.config.project_root, self.config.state_dir)
        self.client = OllamaClient(
            base_url=self.config.ollama_base_url,
            default_model=self.config.default_model,
            timeout=self.config.timeout_seconds,
            offline=self.offline,
            cache_dir=self.config.cache_dir,
            enable_cache=self.config.llm_cache,
            num_ctx=self.config.num_ctx,
            num_predict=self.config.num_predict,
            keep_alive=self.config.keep_alive,
        )
        self.orchestrator = OrchestratorAgent(self.client)
        self.game_designer = GameDesignerAgent(self.client)
        self.architect = ArchitectAgent(self.client)
        self.server_dev = ServerDevAgent(self.client, model=self.config.coder_model)
        self.client_dev = ClientDevAgent(self.client, model=self.config.coder_model)
        self.asset_artist = AssetArtistAgent(self.client)
        self.artist_2d = Artist2DAgent(self.client)
        self.artist_3d = Artist3DAgent(self.client)
        self.integrator = LeadIntegratorAgent(self.client, model=self.config.coder_model)
        self.ux_designer = UXDesignerAgent(self.client)
        self.bug_hunter = BugHunterAgent(self.client, model=self.config.coder_model)
        self.qa_engineer = QAAgent(self.client)

        self.roadmap = Roadmap(self.ws)
        self.auditor = ProjectAuditor(self.config, self.ws)
        self.comfy = ComfyUIPipeline()
        self.model3d = Model3DPipeline()

        self.stop_requested = False
        self.sprint_count = 0
        self.failure_streak = 0
        self.state_file = ".teamagent/state/studio_state.json"
        self._state = self._load_state()

        os.makedirs(os.path.join(self.config.game_server_dir, "src", "features"), exist_ok=True)
        os.makedirs(os.path.join(self.config.game_client_dir, "scripts", "features"), exist_ok=True)

        signal.signal(signal.SIGINT, self._handle_signal)
        signal.signal(signal.SIGTERM, self._handle_signal)

    # ------------------------------------------------------------------
    # Runtime plumbing
    # ------------------------------------------------------------------
    def _handle_signal(self, signum, frame):
        console.print("\n\n[bold red][SEGNALE DI ARRESTO RICEVUTO (CTRL+C)][/bold red]")
        console.print("[yellow]Completamento sicuro della fase in corso e salvataggio dello stato...[/yellow]")
        self.stop_requested = True

    def _interruptible_sleep(self, seconds: float):
        end_time = time.time() + seconds
        while time.time() < end_time and not self.stop_requested:
            time.sleep(0.2)

    def _load_state(self) -> Dict[str, Any]:
        data = self.ws.read_json_lenient(self.state_file, {})
        return data if isinstance(data, dict) else {}

    def _save_state(self) -> None:
        try:
            self.ws.write_json(self.state_file, self._state)
        except Exception:
            pass

    def _parallel(self, jobs: Dict[str, Callable[[], Any]]) -> Dict[str, Any]:
        """Runs independent agent calls concurrently, isolating failures."""
        if not jobs:
            return {}
        if not self.parallel_agents or len(jobs) == 1:
            results: Dict[str, Any] = {}
            for name, job in jobs.items():
                try:
                    results[name] = job()
                except Exception as exc:
                    console.print(f"        [red]Errore agente '{name}': {exc}[/red]")
                    results[name] = None
            return results
        results = {}
        with ThreadPoolExecutor(max_workers=min(4, len(jobs))) as pool:
            futures = {name: pool.submit(job) for name, job in jobs.items()}
            for name, future in futures.items():
                try:
                    results[name] = future.result()
                except Exception as exc:
                    console.print(f"        [red]Errore agente '{name}': {exc}[/red]")
                    results[name] = None
        return results

    # ------------------------------------------------------------------
    # Backwards-compatible helpers (used by external scripts/tests)
    # ------------------------------------------------------------------
    @staticmethod
    def _extract_json_block(text: str) -> Optional[Dict[str, Any]]:
        return structured.extract_json_object(text)

    @staticmethod
    def _slugify_task_id(task_id: str) -> str:
        return structured.slugify(task_id)

    @staticmethod
    def _safe_int(val: Any, default: int = 25) -> int:
        return structured.to_int(val, default)

    @staticmethod
    def _safe_float(val: Any, default: float = 1.35) -> float:
        return structured.to_float(val, default)

    def _mark_task_in_roadmap(self, task_id: str, status_tag: str, completed: bool = False) -> None:
        self.roadmap.mark(task_id, status_tag, completed)

    def _parse_next_task_from_roadmap(self) -> Optional[Dict[str, str]]:
        task = self.roadmap.next_open()
        return task.as_dict() if task else None

    def _find_highest_epic_number(self) -> int:
        content = self.ws.read_text("docs/FEATURE_ROADMAP.md")
        numbers = [int(m) for m in re.findall(r"###\s+Epic\s+(\d+):", content)]
        return max(numbers, default=10)

    def get_or_create_next_task(self) -> Dict[str, str]:
        return self._select_task().as_dict()

    # ------------------------------------------------------------------
    # Goal selection
    # ------------------------------------------------------------------
    def _task_kind(self, task: RoadmapTask) -> str:
        if task.epic.lower().startswith("epic r") or "remediation" in task.epic.lower():
            return "remediation"
        return "content"

    def _remediation_fingerprint(self, report) -> str:
        codes = sorted({f"{f.code}:{f.message[:60]}" for f in report.errors})
        return hashlib.sha1("|".join(codes).encode("utf-8")).hexdigest()[:16]

    def _select_task(self) -> RoadmapTask:
        # 1. Retry previously blocked sprints first.
        retryable = self.roadmap.retryable()
        if retryable:
            task = retryable[0]
            task.status = "RETRY"
            return task

        # 2. Fix the project before adding anything new.
        quick = self.auditor.audit(runtime=False, include_js_syntax=True)
        if quick.errors:
            fingerprint = self._remediation_fingerprint(quick)
            attempts = self._state.setdefault("remediation_attempts", {})
            count = int(attempts.get(fingerprint, 0))
            if count < 2:
                added = self.roadmap.add_remediation(quick.errors)
                if added:
                    attempts[fingerprint] = count + 1
                    self._save_state()
                    candidates = [
                        t for t in self.roadmap.tasks()
                        if not t.completed and t.epic.lower().startswith("epic r")
                    ]
                    if candidates:
                        return candidates[0]
            else:
                console.print(
                    "[yellow]Remediation gia tentata due volte per gli stessi errori: "
                    "proseguo con il backlog ma il gate finale restera attivo.[/yellow]"
                )
        else:
            self._state["remediation_attempts"] = {}
            self._save_state()

        # 3. Curated roadmap.
        task = self.roadmap.next_open()
        if task:
            return task

        # 4. Definition-of-Done gaps (a met1n2-like game must be playable).
        if quick.gaps:
            added = self.roadmap.add_vertical_slice_gaps(quick.gaps)
            if added:
                candidates = [
                    t for t in self.roadmap.tasks()
                    if not t.completed and "vertical slice" in t.epic.lower()
                ]
                if candidates:
                    return candidates[0]

        # 5. Only now design a new expansion.
        return self._expand_gdd_and_roadmap_dynamically()

    # ------------------------------------------------------------------
    # Backlog expansion
    # ------------------------------------------------------------------
    def _expand_gdd_and_roadmap_dynamically(self) -> RoadmapTask:
        next_epic_num = self._find_highest_epic_number() + 1
        console.print(f"\n  [bold cyan][PRODUCER & GAME DESIGNER] Backlog esaurito: nuova Epic {next_epic_num}.[/bold cyan]")
        console.print("  [yellow]-> La nuova espansione deve colmare un gap di gameplay reale.[/yellow]")

        expansion_themes = [
            ("Alchimia delle Pietre del Drago & Ruota Alchemica", "Sistema di raffinazione di Rubino, Giada, Zaffiro, Granato, Onice e Diamante per bonus elementali passivi."),
            ("Missioni del Biologo Chaegirab & Ricerca Botanica", "Catena di missioni di raccolta campioni dai mostri con ricompense permanenti alle statistiche base."),
            ("Catacombe dell'Aether Oscuro & Boss Azrael", "Dungeon endgame a piani con labirinti, totem e scontro con il Signore della Morte."),
            ("Pesca, Giacimenti Minerari & Raffinazione", "Estrazione di minerali e pesca con miglioramento canna e apertura ostriche per Perle."),
            ("Pet Evolutivi & Cavalcature Eroiche", "Cuccioli di boss che crescono col giocatore fornendo HP, Difesa e abilita passive."),
            ("Guerra dei Tre Regni & Assedio al Castello Imperiale", "Evento PvP massivo tra Solaris, Lunaris e Gaia con conquista dei Santuari di Confine."),
            ("Stole del Maestro, Talismani Elementali & Costumi", "Assorbimento percentuale delle statistiche e resistenze elementali."),
        ]
        theme_idx = (next_epic_num - 11) % len(expansion_themes)
        default_title, default_desc = expansion_themes[theme_idx]

        gdd_excerpt = self.ws.read_text("docs/GDD.md")[-5000:]
        prompt = f"""Siamo allo studio di sviluppo di "Echi di Aetheria" (Action MMORPG ispirato a met1n2 con backend Node.js e client Godot 4).
Abbiamo completato tutte le epiche precedenti fino alla Epic {next_epic_num - 1}.
Progetta ora la **Epic {next_epic_num}: {default_title}** ({default_desc}).
Deve estendere il loop core (mobbing/cleave -> loot -> forgia/pietre -> Monoliti -> progresso), non essere contenuto isolato.
Estratto del GDD corrente:
{gdd_excerpt}

Restituisci un oggetto JSON con questo formato esatto:
{{
  "epic_title": "Epic {next_epic_num}: {default_title}",
  "gdd_summary": "Descrizione tecnica delle regole, formule e bilanciamento...",
  "tasks": [
    {{ "id": "{next_epic_num}.1", "title": "..." }},
    {{ "id": "{next_epic_num}.2", "title": "..." }},
    {{ "id": "{next_epic_num}.3", "title": "..." }}
  ]
}}"""
        parsed = self.game_designer.run_json(
            prompt,
            schema={
                "type": "object",
                "required": ["epic_title", "gdd_summary", "tasks"],
                "properties": {
                    "epic_title": {"type": "string", "min_len": 4, "max_len": 160},
                    "gdd_summary": {"type": "string", "min_len": 20, "max_len": 5000},
                    "tasks": {"type": "array", "min_items": 1, "max_items": 6, "items": {"type": "object", "required": ["id", "title"]}},
                },
            },
            temperature=0.4,
        ) or {}

        epic_title = structured.to_str(parsed.get("epic_title"), f"Epic {next_epic_num}: {default_title}", 160)
        gdd_summary = structured.to_str(parsed.get("gdd_summary"), default_desc, 5000)
        tasks = structured.parse_object_list(parsed.get("tasks"))
        if not tasks:
            tasks = [
                {"id": f"{next_epic_num}.1", "title": f"Motore autoritativo Node.js per {default_title}"},
                {"id": f"{next_epic_num}.2", "title": f"Nuovi mostri, oggetti e loot table per {default_title}"},
                {"id": f"{next_epic_num}.3", "title": f"Interfaccia Godot 4 e pacchetti di rete per {default_title}"},
            ]

        added = self.roadmap.append_epic(epic_title, tasks)
        self.ws.append_text(
            "docs/GDD.md",
            f"\n\n---\n\n## Espansione {epic_title}\n{gdd_summary}\n",
        )
        if not added:
            # Defensive fallback so the loop can never get stuck.
            self.roadmap.append_epic(f"Epic {next_epic_num}: {default_title}", [
                {"id": f"{next_epic_num}.1", "title": f"Fondamenta server per {default_title}"},
            ])
        task = self.roadmap.next_open()
        if task is None:
            raise RuntimeError("Impossibile creare un nuovo task di roadmap")
        return task

    # ------------------------------------------------------------------
    # PHASE 1 - Game Design
    # ------------------------------------------------------------------
    def _infer_feature_kind(self, task: RoadmapTask) -> str:
        text = f"{task.title} {task.epic}".lower()
        if any(k in text for k in ("boss", "dungeon", "catacomb", "azrael", "monolito", "raid")):
            return "boss_encounter"
        if any(k in text for k in ("skill", "abilita", "dottrina", "aura", "buff")):
            return "active_skill"
        if any(k in text for k in ("mob", "mostro", "bestiario", "cavall", "pet", "cucciol", "orda")):
            return "mob_pack"
        if any(k in text for k in ("item", "arma", "armor", "drop", "loot", "forgia", "pietra", "pozione", "equip", "mercato")):
            return "loot_item"
        if any(k in text for k in ("zona", "mappa", "mondo", "village", "piazza")):
            return "zone_content"
        return "world_system"

    def _fallback_phase1(self, task: RoadmapTask, item_id: int, mob_id: int) -> Dict[str, Any]:
        kind = self._infer_feature_kind(task)
        short = _humanize_short_title(task.title)
        digits = [int(n) for n in re.findall(r"\d+", task.id)] or [self.sprint_count]
        level = max(1, min(90, 10 + (digits[0] * 3 + (digits[-1] if len(digits) > 1 else 0)) % 30))
        is_boss = kind == "boss_encounter"

        def stat(base: int, factor: float) -> int:
            return max(1, int(round(base * factor)))

        return {
            "gdd_section_title": f"{task.id} {task.title}",
            "feature_kind": kind,
            "formula_and_rules": (
                f"Feature '{task.title}' ({kind}). Il server applica il bonus in modo autoritativo "
                f"e verifica risorse/cooldown ad ogni richiesta. Bilanciamento tarato sul livello {level}."
            ),
            "new_item": {
                "id": item_id,
                "name": f"Frammento di {short}"[:60],
                "type": ITEM_TYPE_BY_KIND.get(kind, "material"),
                "prompt_visual": f"dark oriental fantasy icon of a relic named {short}, glowing runes, game icon",
                "sell_value": 1200 + level * 180,
            },
            "new_mob": {
                "id": mob_id,
                "name": f"Guardiano di {short}"[:60],
                "type": "boss" if is_boss else "monster",
                "level": level,
                "max_hp": stat(400 + level * 70, 4.0 if is_boss else 1.0),
                "attack_power": stat(18 + level * 4, 2.0 if is_boss else 1.0),
                "defense_power": stat(4 + level * 2, 1.6 if is_boss else 1.0),
                "speed": 3.2 if is_boss else 4.0,
                "attack_range": 2.6 if is_boss else 2.2,
                "aggro_range": 10.0 if is_boss else 7.5,
                "prompt_visual": f"dark oriental fantasy guardian of {short}, game model",
            },
        }

    def _normalize_phase1(self, task: RoadmapTask, parsed: Dict[str, Any], item_id: int, mob_id: int) -> Dict[str, Any]:
        fallback = self._fallback_phase1(task, item_id, mob_id)
        kind = str(parsed.get("feature_kind", "")).strip()
        if kind not in catalog.FEATURE_KINDS:
            kind = fallback["feature_kind"]

        item_raw = parsed.get("new_item") if isinstance(parsed.get("new_item"), dict) else {}
        mob_raw = parsed.get("new_mob") if isinstance(parsed.get("new_mob"), dict) else {}
        existing_items = self.ws.read_json_lenient("docs/items.json", [])
        existing_mobs = self.ws.read_json_lenient("docs/mobs.json", [])
        item_names = {str(i.get("name", "")).casefold() for i in existing_items if isinstance(i, dict)}
        mob_names = {str(m.get("name", "")).casefold() for m in existing_mobs if isinstance(m, dict)}

        item_name = structured.to_str(item_raw.get("name"), fallback["new_item"]["name"], 64)
        if item_name.casefold() in item_names:
            item_name = f"{item_name} [{task.id}]"[:64]
        item_type = str(item_raw.get("type", "")).strip()
        if item_type not in catalog.ITEM_TYPES:
            item_type = ITEM_TYPE_BY_KIND.get(kind, "material")

        mob_name = structured.to_str(mob_raw.get("name"), fallback["new_mob"]["name"], 64)
        if mob_name.casefold() in mob_names:
            mob_name = f"{mob_name} [{task.id}]"[:64]

        level = structured.to_int(mob_raw.get("level"), fallback["new_mob"]["level"], 1, 120)
        return {
            "gdd_section_title": structured.to_str(parsed.get("gdd_section_title"), fallback["gdd_section_title"], 120),
            "formula_and_rules": structured.to_str(parsed.get("formula_and_rules"), fallback["formula_and_rules"], 4000),
            "kind": kind,
            "new_item": {
                "id": item_id,
                "name": item_name,
                "type": item_type,
                "prompt_visual": structured.to_str(item_raw.get("prompt_visual"), fallback["new_item"]["prompt_visual"], 300),
                "icon_file": f"icon_{item_id}.png",
                "model_file": f"prop_{item_id}.glb",
                "sell_value": structured.to_int(item_raw.get("sell_value"), fallback["new_item"]["sell_value"], 1, 5000000),
            },
            "new_mob": {
                "id": mob_id,
                "name": mob_name,
                "type": "boss" if kind == "boss_encounter" else "monster",
                "level": level,
                "max_hp": structured.to_int(mob_raw.get("max_hp"), fallback["new_mob"]["max_hp"], 80, 250000),
                "attack_power": structured.to_int(mob_raw.get("attack_power"), fallback["new_mob"]["attack_power"], 1, 5000),
                "defense_power": structured.to_int(mob_raw.get("defense_power"), fallback["new_mob"]["defense_power"], 0, 2000),
                "speed": structured.to_float(mob_raw.get("speed"), fallback["new_mob"]["speed"], 1.0, 10.0),
                "attack_range": structured.to_float(mob_raw.get("attack_range"), fallback["new_mob"]["attack_range"], 1.0, 8.0),
                "aggro_range": structured.to_float(mob_raw.get("aggro_range"), fallback["new_mob"]["aggro_range"], 2.0, 20.0),
                "prompt_visual": structured.to_str(mob_raw.get("prompt_visual"), fallback["new_mob"]["prompt_visual"], 300),
                "model_file": f"mob_{mob_id}.glb",
            },
        }

    def run_phase_1_vision_and_gdd(self, task: RoadmapTask) -> Dict[str, Any]:
        console.print("  [1/6] [bold yellow][FASE 1 - VISIONE & GDD][/bold yellow] Game Designer progetta regole, dati e aggiorna GDD.md + JSON...")
        self.roadmap.mark(task.id, "[IN_PROGRESS]", completed=False)

        items = self.ws.read_json_lenient("docs/items.json", [])
        mobs = self.ws.read_json_lenient("docs/mobs.json", [])
        next_item_id = next_numeric_id(items, 500)
        next_mob_id = next_numeric_id([m for m in mobs if isinstance(m.get("id"), int) and m["id"] < 8000], 105)

        existing_item_names = ", ".join(str(i.get("name")) for i in items[-8:] if isinstance(i, dict))
        existing_mob_names = ", ".join(str(m.get("name")) for m in mobs if isinstance(m, dict) and m.get("id", 0) < 8000)[-600:]
        gdd_excerpt = self.ws.read_text("docs/GDD.md")[-3500:]

        prompt = f"""Stai progettando la feature **{task.id} - {task.title}** dell'epica **{task.epic}** per "Echi di Aetheria" (Action MMORPG ispirato a met1n2).
Devi produrre contenuto RAGGIUNGIBILE e coerente col loop core. Definisci:
1. La regola di gameplay e la formula matematica precisa, collegata a spawn/combat/loot/progressione.
2. Un oggetto specifico (ID: {next_item_id}) coerente con "{task.title}" (nome epico, non generico) che possa entrare nel loot.
3. Una creatura/guardiano specifico (ID: {next_mob_id}) coerente con "{task.title}" (nome proprio, non generico).
4. Il `feature_kind` corretto tra: {", ".join(catalog.FEATURE_KINDS)}.

Nomi gia esistenti da NON riutilizzare (campione):
- Oggetti: {existing_item_names or "nessuno"}
- Entita: {existing_mob_names or "nessuna"}

Estratto del GDD:
{gdd_excerpt}

Restituisci un oggetto JSON con questa struttura:
{{
  "gdd_section_title": "{task.id} {task.title}",
  "feature_kind": "mob_pack|loot_item|active_skill|boss_encounter|world_system|zone_content",
  "formula_and_rules": "Formula e regole, con numeri concreti...",
  "new_item": {{
    "name": "...",
    "type": "weapon|armor|helmet|shield|shoes|consumable|material|stone|scroll|gem|ring|book|herb|seal|chest|mount|relic|misc",
    "prompt_visual": "dark oriental fantasy icon ...",
    "sell_value": 2500
  }},
  "new_mob": {{
    "name": "...",
    "level": 20,
    "max_hp": 2800,
    "attack_power": 95,
    "defense_power": 30,
    "speed": 4.0,
    "attack_range": 2.5,
    "aggro_range": 8.0,
    "prompt_visual": "dark oriental fantasy creature ..."
  }}
}}"""
        parsed = self.game_designer.run_json(prompt, schema=PHASE1_SCHEMA, temperature=0.35)
        if parsed is None:
            console.print("        [yellow]LLM non disponibile: uso la specifica deterministica di fallback.[/yellow]")
            parsed = self._fallback_phase1(task, next_item_id, next_mob_id)
        data = self._normalize_phase1(task, parsed, next_item_id, next_mob_id)

        # Persist item / mob (replace same id defensively).
        items = [i for i in items if isinstance(i, dict) and i.get("id") != next_item_id]
        items.append(data["new_item"])
        self.ws.write_json("docs/items.json", items)

        mobs = [m for m in mobs if isinstance(m, dict) and m.get("id") != next_mob_id]
        mobs.append(data["new_mob"])
        self.ws.write_json("docs/mobs.json", mobs)

        entry = (
            f"\n\n### Specifica Tecnica GDD [{task.id}] - {task.title}\n"
            f"- **Epica di Riferimento:** {task.epic}\n"
            f"- **Feature Kind:** `{data['kind']}`\n"
            f"- **Oggetto Introdotto:** `{data['new_item']['name']}` (ID: `{next_item_id}`, Valore: `{data['new_item']['sell_value']} Yang`)\n"
            f"- **Entita Bestiario Introdotta:** `{data['new_mob']['name']}` (ID: `{next_mob_id}`, Lv. `{data['new_mob']['level']}`, HP: `{data['new_mob']['max_hp']}`)\n"
            f"- **Regole & Bilanciamento:**\n{data['formula_and_rules']}\n"
        )
        self.ws.append_text("docs/GDD.md", entry)
        console.print(
            f"        -> [green]docs/GDD.md[/green], [green]docs/items.json[/green] "
            f"(+{next_item_id} {data['new_item']['name']}), [green]docs/mobs.json[/green] (+{next_mob_id} {data['new_mob']['name']}), kind={data['kind']}."
        )
        data["rules_text"] = data["formula_and_rules"]
        return data

    # ------------------------------------------------------------------
    # PHASE 2 - Architecture & DB
    # ------------------------------------------------------------------
    def _default_sql(self, slug: str) -> str:
        return (
            f"CREATE TABLE IF NOT EXISTS feature_{slug}_state (\n"
            f"    id INTEGER PRIMARY KEY AUTOINCREMENT,\n"
            f"    character_id INTEGER NOT NULL,\n"
            f"    feature_id VARCHAR(32) NOT NULL,\n"
            f"    power_value INTEGER DEFAULT 100,\n"
            f"    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP\n"
            f");"
        )

    def _sanitize_sql(self, sql: str, slug: str) -> str:
        text = str(sql or "").strip()
        if not text.upper().startswith("CREATE TABLE") or len(text) > 2500:
            return self._default_sql(slug)
        # Keep only the first statement to avoid accidental DROP/DELETE payloads.
        if ";" in text:
            text = text.split(";", 1)[0] + ";"
        if re.search(r"\b(DROP|DELETE|UPDATE|ALTER)\b", text, re.IGNORECASE):
            return self._default_sql(slug)
        return text

    def run_phase_2_specs_and_db(self, task: RoadmapTask, phase1: Dict[str, Any]) -> Dict[str, Any]:
        console.print("  [2/6] [bold yellow][FASE 2 - ARCHITETTURA & DB][/bold yellow] Architect assegna opcode univoci e aggiorna NETWORK_SPEC + DB...")
        slug = structured.slugify(task.id)
        feature_id = f"feature_{slug}"

        prompt = f"""Sei il Lead Software Architect & DBA per "Echi di Aetheria" (server autoritativo Node.js + client Godot 4).
Definisci il contratto di rete per la feature **{task.id} - {task.title}** (kind `{phase1['kind']}`).
Il server deve eseguire un'azione autoritativa e restituire un esito; il client mostra il feedback.
Restituisci un oggetto JSON:
{{
  "action_name": "EXECUTE_{slug.upper()}",
  "request_fields": {{"target_id": "integer", "parameter": "integer"}},
  "response_fields": {{"success": "boolean", "bonus_applied": "integer", "message": "string"}},
  "gameplay_hook": "come la feature entra nel loop di gioco",
  "sql_statement": "CREATE TABLE IF NOT EXISTS feature_{slug}_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, character_id INTEGER NOT NULL, executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP);"
}}"""
        parsed = self.architect.run_json(prompt, schema=PHASE2_SCHEMA, temperature=0.2) or {}

        action_name = re.sub(r"[^A-Z0-9_]", "_", str(parsed.get("action_name", f"EXECUTE_{slug.upper()}")).upper())[:64]
        if action_name.isdigit() or not action_name:
            action_name = f"EXECUTE_{slug.upper()}"
        existing_actions = set()
        net_spec = self.ws.read_json_lenient("docs/NETWORK_SPEC.json", {})
        for protocol in (net_spec.get("feature_protocols") or {}).values():
            if isinstance(protocol, dict) and protocol.get("action"):
                existing_actions.add(str(protocol["action"]).upper())
        base_action = action_name
        suffix = 2
        while action_name in existing_actions:
            action_name = f"{base_action}_{suffix}"
            suffix += 1

        req_fields = parsed.get("request_fields") if isinstance(parsed.get("request_fields"), dict) else {"target_id": "integer", "amount": "integer"}
        res_fields = parsed.get("response_fields") if isinstance(parsed.get("response_fields"), dict) else {"success": "boolean", "message": "string"}
        req_fields = {structured.slugify(k): str(v)[:40] for k, v in list(req_fields.items())[:8]}
        res_fields = {structured.slugify(k): str(v)[:40] for k, v in list(res_fields.items())[:8]}

        opcode_request = catalog.next_free_opcode(self.ws)
        opcode_response = catalog.next_free_opcode(self.ws, start=opcode_request + 1)

        net_spec = self.ws.read_json_lenient("docs/NETWORK_SPEC.json", {})
        protocols = net_spec.setdefault("feature_protocols", {})
        protocols[feature_id] = {
            "task_id": task.id,
            "title": task.title,
            "epic": task.epic,
            "kind": phase1["kind"],
            "opcode_request": opcode_request,
            "opcode_response": opcode_response,
            "action": action_name,
            "gameplay_hook": structured.to_str(parsed.get("gameplay_hook"), "Azione autoritativa collegata al loop core", 300),
            "request_fields": req_fields,
            "response_fields": res_fields,
        }
        self.ws.write_json("docs/NETWORK_SPEC.json", net_spec)

        sql_stmt = self._sanitize_sql(parsed.get("sql_statement", ""), slug)
        current_sql = self.ws.read_text("docs/DB_SCHEMA.sql")
        if f"feature_{slug}" not in current_sql:
            self.ws.append_text(
                "docs/DB_SCHEMA.sql",
                f"\n\n-- Schema migration for [{task.id}] {task.title}\n{sql_stmt}\n",
            )

        console.print(
            f"        -> [green]NETWORK_SPEC.json[/green] {feature_id} opcodes {opcode_request}/{opcode_response} "
            f"action `{action_name}`; [green]DB_SCHEMA.sql[/green] aggiornato."
        )
        return {
            "feature_id": feature_id,
            "slug": slug,
            "action_name": action_name,
            "opcode_request": opcode_request,
            "opcode_response": opcode_response,
            "sql_statement": sql_stmt,
            "gameplay_hook": protocols[feature_id]["gameplay_hook"],
            "request_fields": req_fields,
            "response_fields": res_fields,
        }

    # ------------------------------------------------------------------
    # PHASE 3 - Server + Client code
    # ------------------------------------------------------------------
    def _fallback_phase3(self, task: RoadmapTask, phase1: Dict[str, Any]) -> Dict[str, Any]:
        level = int(phase1["new_mob"].get("level", 20))
        kind = phase1["kind"]
        return {
            "bonus_stat": "defensePower" if kind in ("world_system", "zone_content") else "attackPower",
            "bonus_value": max(5, min(200, level * 2)),
            "speed_multiplier": 1.25 if kind == "zone_content" else 1.0,
            "yang_cost": 0 if kind != "world_system" else max(100, level * 120),
            "mp_cost": max(0, min(120, level * 2)) if kind == "active_skill" else 0,
            "cooldown_sec": 8.0 if kind == "active_skill" else 0.0,
            "description": f"Effetto autoritativo della feature {task.id} ({kind})",
        }

    def _render_server_module(self, task: RoadmapTask, phase1: Dict[str, Any], phase2: Dict[str, Any], params: Dict[str, Any]) -> str:
        config = {
            "actionName": phase2["action_name"],
            "kind": phase1["kind"],
            "bonusStat": params["bonus_stat"],
            "bonusValue": params["bonus_value"],
            "speedMultiplier": params["speed_multiplier"],
            "mpCost": params["mp_cost"],
            "yangCost": params["yang_cost"],
            "cooldownMs": int(float(params.get("cooldown_sec", 0.0)) * 1000),
            "relatedItemId": phase1["new_item"]["id"],
            "relatedMobId": phase1["new_mob"]["id"],
            "description": params["description"][:200],
        }
        config_js = json.dumps(config, ensure_ascii=False, indent=4)
        template = """/**
 * Authoritative feature module generated by the TeamAgent studio.
 * Task: __TASK_ID__ - __TASK_TITLE__
 * Epic: __EPIC__
 * Kind: __KIND__
 *
 * The module is loaded dynamically by game_server/src/features/index.js and
 * invoked on opcode C2S_FEATURE_ACTION. It is intentionally side-effect free
 * until a player triggers it.
 */
import assert from 'node:assert';

export const featureModule = {
  id: __FEATURE_ID__,
  taskId: __TASK_ID_JS__,
  title: __TITLE__,
  epic: __EPIC_JS__,
  kind: __KIND__,
  config: __CONFIG__,

  /**
   * Authoritative execution. Validates cooldown/resources and applies a bounded
   * stat effect to the player. Returns a structured result for S2C_FEATURE_EVENT.
   */
  handleAction(player, action, payload = {}, server = null) {
    const now = Date.now();
    if (!player.featureCooldowns) player.featureCooldowns = {};
    const last = Number(player.featureCooldowns[this.id] || 0);
    if (this.config.cooldownMs > 0 && now - last < this.config.cooldownMs) {
      return {
        success: false,
        status: 'COOLDOWN',
        feature_id: this.id,
        remaining_ms: this.config.cooldownMs - (now - last),
        message: `[${this.taskId}] Abilita in cooldown`
      };
    }

    if (this.config.yangCost > 0 && (player.yang || 0) < this.config.yangCost) {
      return { success: false, status: 'NO_YANG', feature_id: this.id, message: 'Yang insufficiente' };
    }
    if (this.config.mpCost > 0) {
      const mp = Number(player.currentMp ?? player.mp ?? 0);
      if (mp < this.config.mpCost) {
        return { success: false, status: 'NO_MP', feature_id: this.id, message: 'MP insufficienti' };
      }
      player.currentMp = mp - this.config.mpCost;
    }
    if (this.config.yangCost > 0) player.yang = (player.yang || 0) - this.config.yangCost;

    player.featureCooldowns[this.id] = now;
    if (!player.activeFeatures) player.activeFeatures = new Map();

    if (this.config.bonusStat === 'moveSpeed') {
      player.moveSpeed = Math.round(((player.moveSpeed || 5.0) * this.config.speedMultiplier) * 100) / 100;
    } else if (this.config.bonusStat === 'maxHp') {
      player.maxHp = (player.maxHp || 500) + this.config.bonusValue;
      player.hp = Math.min(player.maxHp, (player.hp || player.maxHp) + this.config.bonusValue);
    } else if (typeof player[this.config.bonusStat] === 'number') {
      player[this.config.bonusStat] += this.config.bonusValue;
    } else {
      player.attackPower = (player.attackPower || 30) + this.config.bonusValue;
    }

    player.activeFeatures.set(this.id, {
      featureId: this.id,
      kind: this.config.kind,
      activatedAt: now,
      bonusStat: this.config.bonusStat,
      bonusValue: this.config.bonusValue
    });

    return {
      success: true,
      feature_id: this.id,
      task_id: this.taskId,
      status: 'ACTIVE',
      kind: this.config.kind,
      bonus_stat: this.config.bonusStat,
      bonus_value: this.config.bonusValue,
      related_item_id: this.config.relatedItemId,
      related_mob_id: this.config.relatedMobId,
      message: `[${this.taskId}] ${this.title} attivata con successo!`
    };
  },

  /**
   * Executed by game_server/test_backend.js during the QA gate.
   */
  async runSelfTest(server, bot) {
    const dummyPlayer = {
      entityId: 999,
      name: 'QA_Validator',
      attackPower: 50,
      defensePower: 30,
      moveSpeed: 5.0,
      maxHp: 800,
      hp: 800,
      currentMp: 999,
      yang: 999999,
      activeFeatures: new Map(),
      featureCooldowns: {}
    };
    const res = this.handleAction(dummyPlayer, this.config.actionName, { test: true }, server);
    assert.strictEqual(res.success, true, 'Feature action must succeed');
    assert.strictEqual(res.feature_id, this.id, 'Feature id must match');
    assert.ok(dummyPlayer.activeFeatures.has(this.id), 'Player must record active feature state');
    return {
      success: true,
      details: `${this.config.actionName} -> +${this.config.bonusValue} ${this.config.bonusStat} (item #${this.config.relatedItemId}, mob #${this.config.relatedMobId})`
    };
  }
};

export default featureModule;
"""
        replacements = {
            "__TASK_ID__": str(task.id),
            "__TASK_ID_JS__": _js(task.id),
            "__TASK_TITLE__": task.title,
            "__TITLE__": _js(task.title),
            "__EPIC__": task.epic,
            "__EPIC_JS__": _js(task.epic),
            "__KIND__": _js(phase1["kind"]),
            "__FEATURE_ID__": _js(phase2["feature_id"]),
            "__CONFIG__": config_js,
        }
        for key, value in replacements.items():
            template = template.replace(key, value)
        return template

    def _render_client_module(self, task: RoadmapTask, phase1: Dict[str, Any], phase2: Dict[str, Any], params: Dict[str, Any]) -> str:
        class_name = "Feature_" + structured.slugify(task.id).capitalize()
        template = """# Godot 4 client controller generated by the TeamAgent studio.
# Task: __TASK_ID__ - __TASK_TITLE__
# Epic: __EPIC__
extends Node
class_name __CLASS_NAME__

signal feature_event_received(feature_id: String, status: String, message: String)

const FEATURE_ID: String = __FEATURE_ID__
const TASK_ID: String = __TASK_ID__
const ACTION_NAME: String = __ACTION_NAME__
const OPCODE_REQUEST: int = __OPCODE_REQUEST__
const OPCODE_RESPONSE: int = __OPCODE_RESPONSE__
const RELATED_ITEM_ID: int = __ITEM_ID__
const RELATED_MOB_ID: int = __MOB_ID__
const KIND: String = __KIND__
const MP_COST: int = __MP_COST__
const COOLDOWN_SEC: float = __COOLDOWN__

func request_feature_action(network_manager: Node, payload: Dictionary = {}) -> void:
\tif network_manager and network_manager.has_method("send_packet"):
\t\tnetwork_manager.send_packet({
\t\t\t"opcode": OPCODE_REQUEST,
\t\t\t"feature_id": FEATURE_ID,
\t\t\t"action": ACTION_NAME,
\t\t\t"payload": payload
\t\t})

func on_server_feature_event(packet: Dictionary) -> void:
\tif str(packet.get("feature_id", "")) == FEATURE_ID:
\t\tvar status: String = str(packet.get("status", "ACTIVE"))
\t\tvar msg: String = str(packet.get("message", ""))
\t\temit_signal("feature_event_received", FEATURE_ID, status, msg)

func get_journal_entry() -> Dictionary:
\treturn {
\t\t"feature_id": FEATURE_ID,
\t\t"task_id": TASK_ID,
\t\t"action": ACTION_NAME,
\t\t"kind": KIND,
\t\t"mp_cost": MP_COST,
\t\t"cooldown_sec": COOLDOWN_SEC,
\t\t"related_item_id": RELATED_ITEM_ID,
\t\t"related_mob_id": RELATED_MOB_ID
\t}
"""
        replacements = {
            "__TASK_ID__": task.id,
            "__TASK_TITLE__": task.title,
            "__EPIC__": task.epic,
            "__CLASS_NAME__": class_name,
            "__FEATURE_ID__": _gd(phase2["feature_id"]),
            "__TASK_ID__": _gd(task.id),
            "__ACTION_NAME__": _gd(phase2["action_name"]),
            "__OPCODE_REQUEST__": str(phase2["opcode_request"]),
            "__OPCODE_RESPONSE__": str(phase2["opcode_response"]),
            "__ITEM_ID__": str(phase1["new_item"]["id"]),
            "__MOB_ID__": str(phase1["new_mob"]["id"]),
            "__KIND__": _gd(phase1["kind"]),
            "__MP_COST__": str(int(params.get("mp_cost", 0))),
            "__COOLDOWN__": f"{float(params.get('cooldown_sec', 0.0)):.2f}",
        }
        # Longest keys first to avoid partial replacements (__TASK_ID__ vs __TASK_ID_JS__).
        for key in sorted(replacements, key=len, reverse=True):
            template = template.replace(key, replacements[key])
        return template

    def run_phase_3_core_development(self, task: RoadmapTask, phase1: Dict[str, Any], phase2: Dict[str, Any]) -> Dict[str, Any]:
        console.print("  [3/6] [bold yellow][FASE 3 - SVILUPPO CORE][/bold yellow] Server Dev Node.js e Client Dev Godot 4 in parallelo...")

        srv_prompt = f"""Sei il Server Developer Node.js di "Echi di Aetheria".
Parametri autoritativi per il modulo `{phase2['feature_id']}` ({task.id} - {task.title}, kind `{phase1['kind']}`).
Definisci un effetto misurabile e bilanciato per il livello {phase1['new_mob']['level']}:
- bonus principale (attackPower, defensePower, moveSpeed, maxHp)
- costo MP/Yang e cooldown coerenti con il tipo di feature
- descrizione tecnica.
Restituisci solo JSON."""
        cli_prompt = f"""Sei il Client Developer Godot 4 di "Echi di Aetheria".
Descrivi in 2 righe il feedback UI per la feature `{task.id} - {task.title}` (opcode {phase2['opcode_request']}). Restituisci JSON {{"summary": "..."}}."""

        results = self._parallel({
            "server": lambda: self.server_dev.run_json(srv_prompt, schema=PHASE3_SCHEMA, temperature=0.2),
            "client": lambda: self.client_dev.run_json(
                cli_prompt,
                schema={"type": "object", "properties": {"summary": {"type": "string", "max_len": 400}}},
                temperature=0.2,
            ),
        })
        params = results.get("server") if isinstance(results.get("server"), dict) else {}
        fallback = self._fallback_phase3(task, phase1)
        normalized = {
            "bonus_stat": params.get("bonus_stat") if params.get("bonus_stat") in ("attackPower", "defensePower", "moveSpeed", "maxHp") else fallback["bonus_stat"],
            "bonus_value": structured.to_int(params.get("bonus_value"), fallback["bonus_value"], 0, 500),
            "speed_multiplier": structured.to_float(params.get("speed_multiplier"), fallback["speed_multiplier"], 1.0, 3.0),
            "yang_cost": structured.to_int(params.get("yang_cost"), fallback["yang_cost"], 0, 1000000),
            "mp_cost": structured.to_int(params.get("mp_cost"), fallback["mp_cost"], 0, 500),
            "cooldown_sec": structured.to_float(params.get("cooldown_sec"), fallback["cooldown_sec"], 0.0, 600.0),
            "description": structured.to_str(params.get("description"), fallback["description"], 200),
        }
        client_notes = structured.to_str((results.get("client") or {}).get("summary"), "", 300)

        js_rel = f"game_server/src/features/{phase2['feature_id']}.js"
        gd_rel = f"game_client/scripts/features/{phase2['feature_id']}.gd"
        if not self.dry_run:
            self.ws.write_text(js_rel, self._render_server_module(task, phase1, phase2, normalized))
            self.ws.write_text(gd_rel, self._render_client_module(task, phase1, phase2, normalized))

            check = subprocess.run(
                ["node", "--check", str(self.ws.path(js_rel))],
                cwd=self.config.project_root,
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
            )
            if check.returncode != 0:
                console.print("        [yellow]Modulo Node non valido: applico il template deterministico.[/yellow]")
                self.ws.write_text(js_rel, self._render_server_module(task, phase1, phase2, fallback))

        # Active skills become real castable skills for the client skill bar.
        if phase1["kind"] == "active_skill":
            self._register_skill(task, phase1, normalized)

        console.print(
            f"        -> [green]{js_rel}[/green] e [green]{gd_rel}[/green] scritti e validati."
            + (f" Feedback client: {client_notes}" if client_notes else "")
        )
        return {
            "js_file": js_rel,
            "gd_file": gd_rel,
            "params": normalized,
            "server_notes": client_notes,
            "client_notes": client_notes,
        }

    def _register_skill(self, task: RoadmapTask, phase1: Dict[str, Any], params: Dict[str, Any]) -> None:
        skills = self.ws.read_json_lenient("docs/skills.json", [])
        skill_name = phase1["new_mob"]["name"] and f"Arte di {phase1['new_item']['name']}"
        skill_name = skill_name[:60] if skill_name else f"Arte {task.id}"
        if any(str(s.get("name", "")).casefold() == skill_name.casefold() for s in skills if isinstance(s, dict)):
            return
        next_id = next_numeric_id(skills, 1)
        skills.append({
            "id": next_id,
            "name": skill_name,
            "class": "WARRIOR_BODY",
            "type": "feature_skill",
            "mp_cost": max(1, int(params.get("mp_cost", 20))),
            "cooldown_sec": max(1.0, float(params.get("cooldown_sec", 8.0))),
            "hits": 1,
            "damage_multiplier": 1.4,
            "aoe_radius": 5.0 if phase1["kind"] == "boss_encounter" else 3.0,
            "description": f"Abilita della feature {task.id}: {params.get('description', '')[:120]}",
            "icon_file": phase1["new_item"]["icon_file"],
        })
        self.ws.write_json("docs/skills.json", skills)

    # ------------------------------------------------------------------
    # PHASE 4 - 2D + 3D art
    # ------------------------------------------------------------------
    def _fallback_2d(self, item: Dict[str, Any]) -> Dict[str, Any]:
        archetype = ARCHETYPE_BY_ITEM_TYPE.get(str(item.get("type", "misc")), "relic")
        return {"archetype": archetype, "primary_rgb": [190, 60, 45], "secondary_rgb": [240, 195, 80], "glow_rgb": [255, 120, 90]}

    def _fallback_3d(self, phase1: Dict[str, Any]) -> Dict[str, Any]:
        kind = phase1["kind"]
        return {
            "mob_archetype": MOB_ARCHETYPE_BY_KIND.get(kind, "humanoid_warrior"),
            "mob_color_rgb": [170, 55, 65] if phase1["new_mob"]["type"] == "boss" else [120, 90, 70],
            "item_archetype": "weapon_blade" if phase1["new_item"]["type"] == "weapon" else "relic_crystal",
            "item_color_rgb": [220, 175, 55],
        }

    def run_phase_4_artists_2d_and_3d(self, task: RoadmapTask, phase1: Dict[str, Any]) -> Dict[str, Any]:
        console.print("  [4/6] [bold yellow][FASE 4 - GRAFICO 2D & 3D][/bold yellow] Icona .png unica e mesh .glb in parallelo...")
        item = phase1["new_item"]
        mob = phase1["new_mob"]

        p2d = f"""Sei il Grafico 2D di "Echi di Aetheria".
Definisci la specifica grafica per l'icona di `{item['name']}` (tipo {item['type']}).
Scegli `archetype` tra: sword, bow, armor, helmet, shield, shoes, potion, scroll, seal, gem, ring, chest, book, herb, mount, relic, shard.
Restituisci JSON con archetype e palette RGB."""
        p3d = f"""Sei il Grafico 3D di "Echi di Aetheria".
Definisci le specifiche 3D glTF per `{item['name']}` e `{mob['name']}` (Lv.{mob['level']}).
Scegli `mob_archetype` tra humanoid_warrior, quadruped_beast, crystal_monolith; `item_archetype` tra weapon_blade, treasure_chest, relic_crystal.
Restituisci JSON con archetipi e colori RGB."""

        results = self._parallel({
            "2d": lambda: self.artist_2d.run_json(p2d, schema=PHASE4_2D_SCHEMA, temperature=0.4),
            "3d": lambda: self.artist_3d.run_json(p3d, schema=PHASE4_3D_SCHEMA, temperature=0.4),
        })
        spec_2d = results.get("2d") if isinstance(results.get("2d"), dict) else self._fallback_2d(item)
        spec_3d = results.get("3d") if isinstance(results.get("3d"), dict) else self._fallback_3d(phase1)

        spec_2d = {
            "archetype": structured.to_str(spec_2d.get("archetype"), self._fallback_2d(item)["archetype"], 40),
            "primary_rgb": _sanitize_rgb(spec_2d.get("primary_rgb"), (190, 60, 45)),
            "secondary_rgb": _sanitize_rgb(spec_2d.get("secondary_rgb"), (240, 195, 80)),
            "glow_rgb": _sanitize_rgb(spec_2d.get("glow_rgb"), (255, 120, 90)),
        }
        spec_3d = {
            "mob_archetype": structured.to_str(spec_3d.get("mob_archetype"), self._fallback_3d(phase1)["mob_archetype"], 40),
            "mob_color_rgb": _sanitize_rgb(spec_3d.get("mob_color_rgb"), tuple(self._fallback_3d(phase1)["mob_color_rgb"])),
            "item_archetype": structured.to_str(spec_3d.get("item_archetype"), self._fallback_3d(phase1)["item_archetype"], 40),
            "item_color_rgb": _sanitize_rgb(spec_3d.get("item_color_rgb"), (220, 175, 55)),
        }

        if not self.dry_run:
            icons_dir = os.path.join(self.config.game_client_dir, "assets", "icons")
            os.makedirs(icons_dir, exist_ok=True)
            self.comfy.generate_icon(
                item["id"],
                item["name"],
                item.get("prompt_visual", item["name"]),
                os.path.join(icons_dir, item["icon_file"]),
                item_type=item.get("type", "consumable"),
                visual_spec=spec_2d,
            )
            self.model3d.generate_3d_model(
                item["id"],
                item["name"],
                item.get("prompt_visual", item["name"]),
                item["model_file"],
                category=item.get("type", "item"),
                spec_3d={"archetype": spec_3d.get("item_archetype", ""), "base_color_rgb": spec_3d.get("item_color_rgb")},
            )
            self.model3d.generate_3d_model(
                mob["id"],
                mob["name"],
                mob.get("prompt_visual", mob["name"]),
                mob["model_file"],
                category=mob.get("type", "monster"),
                spec_3d={"archetype": spec_3d.get("mob_archetype", ""), "base_color_rgb": spec_3d.get("mob_color_rgb")},
            )

        console.print(
            f"        -> Icona [green]game_client/assets/icons/{item['icon_file']}[/green] e modelli "
            f"[green]{item['model_file']}[/green] / [green]{mob['model_file']}[/green]."
        )
        return {
            "icon_file": f"game_client/assets/icons/{item['icon_file']}",
            "item_glb": f"game_client/assets/models/{item['model_file']}",
            "mob_glb": f"game_client/assets/models/{mob['model_file']}",
            "spec_2d": spec_2d,
            "spec_3d": spec_3d,
        }

    # ------------------------------------------------------------------
    # PHASE 5 - Integration
    # ------------------------------------------------------------------
    def _assign_mob_to_zone(self, mob: Dict[str, Any]) -> str:
        level = int(mob.get("level", 1))
        zone_id = catalog.zone_for_level(level)
        zones = self.ws.read_json_lenient("docs/world_zones.json", {"zones": []})
        for zone in zones.get("zones", []) if isinstance(zones.get("zones"), list) else []:
            if not isinstance(zone, dict) or zone.get("is_safe_zone"):
                continue
            if zone.get("id") == zone_id:
                assigned = zone.setdefault("assigned_mobs", [])
                if mob["id"] not in assigned:
                    assigned.append(mob["id"])
                break
        self.ws.write_json("docs/world_zones.json", zones)
        return zone_id

    def run_phase_5_system_integrator(
        self,
        task: RoadmapTask,
        phase1: Dict[str, Any],
        phase2: Dict[str, Any],
        phase3: Dict[str, Any],
        phase4: Dict[str, Any],
    ) -> Dict[str, Any]:
        console.print("  [5/6] [bold yellow][FASE 5 - INTEGRAZIONE][/bold yellow] UX zoning + loot table + catalogo FEATURES...")
        item = phase1["new_item"]
        mob = phase1["new_mob"]
        feature_id = phase2["feature_id"]

        zone_id = self._assign_mob_to_zone(mob)

        # Data-driven loot: every mob is farmable, the new item is a real drop.
        mobs = self.ws.read_json_lenient("docs/mobs.json", [])
        items = self.ws.read_json_lenient("docs/items.json", [])
        entries = catalog.default_drop_entries_for_mob(mob, items)
        entries.append({"item_id": item["id"], "chance": 0.30 if mob.get("type") == "boss" else 0.18, "min": 1, "max": 1})
        catalog.ensure_mob_drop_table(self.ws, mob["id"], entries)
        catalog.ensure_catalog_defaults(self.ws, items)

        # UX / integrator notes are best-effort: never block the pipeline.
        ux_prompt = f"""Sei il Lead UX/UI di "Echi di Aetheria".
Assegna `{mob['name']}` (Lv.{mob['level']}) alla zona `{zone_id}` e descrivi in 2 righe la voce nel Diario Sistemi ([J])."""
        int_prompt = f"""Sei il Lead System Integrator di "Echi di Aetheria".
Verifica l'end-to-end di `{feature_id}`: server `{phase3['js_file']}`, client `{phase3['gd_file']}`, zona `{zone_id}`, drop item #{item['id']}, modelli 3D. Rispondi in 2 righe."""
        notes = self._parallel({
            "ux": lambda: self.ux_designer.run(ux_prompt, temperature=0.2),
            "integrator": lambda: self.integrator.run(int_prompt, temperature=0.2),
        })
        ux_notes = structured.truncate(str(notes.get("ux") or ""), 220)
        int_notes = structured.truncate(str(notes.get("integrator") or ""), 220)

        # Asset manifest append.
        manifest = self.ws.read_json_lenient("docs/ASSET_MANIFEST.json", {})
        if not isinstance(manifest, dict):
            manifest = {}
        manifest.setdefault("assets", [])
        if isinstance(manifest["assets"], list):
            manifest["assets"].append({
                "task_id": task.id,
                "feature_id": feature_id,
                "kind": phase1["kind"],
                "assigned_zone": zone_id,
                "item_id": item["id"],
                "item_name": item["name"],
                "icon_file": item["icon_file"],
                "item_model": item["model_file"],
                "mob_id": mob["id"],
                "mob_name": mob["name"],
                "mob_model": mob["model_file"],
                "spec_2d": phase4["spec_2d"],
                "spec_3d": phase4["spec_3d"],
                "integrated_at": datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            })
        self.ws.write_json("docs/ASSET_MANIFEST.json", manifest)

        # Machine-readable feature record used by the QA audit.
        catalog_entry = catalog.upsert_feature(self.ws, {
            "feature_id": feature_id,
            "task_id": task.id,
            "title": task.title,
            "epic": task.epic,
            "kind": phase1["kind"],
            "status": "INTEGRATED",
            "sprint": self.sprint_count,
            "zone": zone_id,
            "item_id": item["id"],
            "mob_id": mob["id"],
            "action": phase2["action_name"],
            "opcode_request": phase2["opcode_request"],
            "opcode_response": phase2["opcode_response"],
            "gameplay_hook": phase2.get("gameplay_hook", ""),
            "server_module": phase3["js_file"],
            "client_module": phase3["gd_file"],
            "icon_file": item["icon_file"],
            "item_model": item["model_file"],
            "mob_model": mob["model_file"],
            "ux_notes": ux_notes,
            "integrator_notes": int_notes,
        })

        if not self.dry_run:
            sync_all_items()

        console.print(
            f"        -> Zona [green]{zone_id}[/green], loot table [green]mob_{mob['id']}[/green], "
            f"[green]docs/FEATURES.json[/green], GameData.gd/FeatureRegistryClient.gd sincronizzati."
        )
        return {
            "assigned_zone": zone_id,
            "ux_notes": ux_notes,
            "integrator_notes": int_notes,
            "catalog_entry": catalog_entry,
        }

    # ------------------------------------------------------------------
    # Self-healing / remediation
    # ------------------------------------------------------------------
    def _repair_network_spec(self) -> List[str]:
        actions: List[str] = []
        spec = self.ws.read_json_lenient("docs/NETWORK_SPEC.json", {})
        if not isinstance(spec, dict):
            spec = {}
        opcodes = spec.setdefault("opcodes", {})
        server_js = self.ws.read_text("game_server/server.js")
        block = re.search(r"export const OPCODES\s*=\s*\{(.*?)\};", server_js, re.DOTALL)
        server_ops = {}
        if block:
            for name, value in re.findall(r"([A-Z][A-Z0-9_]+)\s*:\s*(\d+)", block.group(1)):
                server_ops[name] = int(value)
        for name, value in server_ops.items():
            if opcodes.get(name) != value:
                opcodes[name] = value
                actions.append(f"allineato opcode {name}={value}")
        # Ensure feature protocols have unique opcodes above the core range.
        protocols = spec.get("feature_protocols", {})
        if isinstance(protocols, dict):
            used = set(v for v in opcodes.values() if isinstance(v, int))
            next_code = max(used, default=40) + 1
            for feature_id, protocol in protocols.items():
                if not isinstance(protocol, dict):
                    continue
                for key in ("opcode_request", "opcode_response"):
                    value = protocol.get(key)
                    if not isinstance(value, int) or (value in used and value not in (32, 33)):
                        while next_code in used:
                            next_code += 1
                        protocol[key] = next_code
                        used.add(next_code)
                        actions.append(f"{feature_id}: {key} -> {next_code}")
        if actions:
            self.ws.write_json("docs/NETWORK_SPEC.json", spec)
        return actions

    def _repair_zones(self) -> List[str]:
        actions: List[str] = []
        zones = self.ws.read_json_lenient("docs/world_zones.json", {"zones": []})
        mobs = self.ws.read_json_lenient("docs/mobs.json", [])
        if not isinstance(zones, dict):
            return actions
        entries = [z for z in zones.get("zones", []) if isinstance(z, dict)]
        assigned = set()
        for zone in entries:
            if zone.get("is_safe_zone"):
                if zone.get("assigned_mobs"):
                    zone["assigned_mobs"] = []
                    actions.append(f"svuotata zona sicura {zone.get('id')}")
                continue
            for mob_id in zone.get("assigned_mobs", []) if isinstance(zone.get("assigned_mobs"), list) else []:
                assigned.add(mob_id)
        for mob in mobs:
            if not isinstance(mob, dict) or mob.get("type") not in ("monster", "boss"):
                continue
            if mob.get("id") in assigned:
                continue
            zone_id = catalog.zone_for_level(int(mob.get("level", 1)))
            for zone in entries:
                if zone.get("id") == zone_id and not zone.get("is_safe_zone"):
                    zone.setdefault("assigned_mobs", []).append(mob["id"])
                    assigned.add(mob["id"])
                    actions.append(f"assegnato mob #{mob['id']} a {zone_id}")
                    break
        if actions:
            self.ws.write_json("docs/world_zones.json", zones)
        return actions

    def _repair_data(self) -> List[str]:
        actions: List[str] = []
        icons_dir = self.ws.path("game_client/assets/icons")
        models_dir = self.ws.path("game_client/assets/models")
        if not icons_dir.exists() or not models_dir.exists():
            sync_all_items()
            actions.append("rigenerati asset 2D/3D mancanti")
        items = self.ws.read_json_lenient("docs/items.json", [])
        if isinstance(items, list):
            before = len(items)
            items = _dedupe(items)
            if len(items) != before:
                self.ws.write_json("docs/items.json", items)
                actions.append(f"rimossi {before - len(items)} oggetti duplicati")
        mobs = self.ws.read_json_lenient("docs/mobs.json", [])
        if isinstance(mobs, list):
            before = len(mobs)
            mobs = _dedupe(mobs)
            if len(mobs) != before:
                self.ws.write_json("docs/mobs.json", mobs)
                actions.append(f"rimosse {before - len(mobs)} entita duplicate")
        catalog.ensure_catalog_defaults(self.ws, items if isinstance(items, list) else [])
        actions.extend(self._repair_network_spec())
        actions.extend(self._repair_zones())
        return actions

    def _auto_repair_all(self) -> List[str]:
        actions: List[str] = []
        actions.extend(self._repair_data())
        if not self.dry_run:
            try:
                sync_all_items()
                actions.append("sincronizzati GameData.gd e FeatureRegistryClient.gd")
            except Exception as exc:
                actions.append(f"sync asset fallito: {exc}")
        return actions

    # ------------------------------------------------------------------
    # PHASE 6 - QA gate & commit
    # ------------------------------------------------------------------
    def run_phase_6_qa_and_commit(
        self,
        task: RoadmapTask,
        phase1: Dict[str, Any],
        phase2: Dict[str, Any],
        phase3: Dict[str, Any],
        phase4: Dict[str, Any],
        phase5: Dict[str, Any],
        snapshot: WorkspaceSnapshot,
        start_time: float,
    ) -> Dict[str, Any]:
        console.print("  [6/6] [bold yellow][FASE 6 - QUALITY GATE][/bold yellow] Audit raggiungibilita + Node.js + PyTest...")

        ctx = {
            "new_item": phase1["new_item"],
            "new_mob": phase1["new_mob"],
            "feature": {
                "feature_id": phase2["feature_id"],
                "server_module": phase3["js_file"],
                "client_module": phase3["gd_file"],
            },
            "feature_id": phase2["feature_id"],
            "js_file": phase3["js_file"],
            "gd_file": phase3["gd_file"],
            "zone": phase5["assigned_zone"],
            "catalog_entry": phase5["catalog_entry"],
        }
        findings = validate_sprint_artifacts(self.config, self.ws, ctx)
        report = self.auditor.audit(runtime=True)
        passed = not findings and report.runtime_ok is not False and not report.errors and report.score >= self.config.min_audit_score

        if not passed:
            console.print("        [yellow]Gate fallito: tentativo di self-healing automatico...[/yellow]")
            repaired = self._auto_repair_all()
            for action in repaired:
                console.print(f"          [dim]- {action}[/dim]")
            findings = validate_sprint_artifacts(self.config, self.ws, ctx)
            report = self.auditor.audit(runtime=True)
            passed = not findings and report.runtime_ok is not False and not report.errors and report.score >= self.config.min_audit_score

        now_str = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        elapsed = round(time.time() - start_time, 2)
        result: Dict[str, Any] = {
            "sprint": self.sprint_count,
            "task_id": task.id,
            "feature": f"[{task.id}] {task.title}",
            "epic": task.epic,
            "kind": phase1["kind"],
            "assigned_zone": phase5["assigned_zone"],
            "new_item": phase1["new_item"]["name"],
            "new_mob": phase1["new_mob"]["name"],
            "js_module": phase3["js_file"],
            "gd_module": phase3["gd_file"],
            "icon_2d": phase4["icon_file"],
            "models_3d": f"{os.path.basename(phase4['item_glb'])}, {os.path.basename(phase4['mob_glb'])}",
            "test_success": passed,
            "audit_score": report.score,
            "audit_errors": len(report.errors),
            "duration": elapsed,
            "timestamp": now_str,
            "status": "VERIFIED" if passed else "BLOCKED",
        }

        if passed:
            self.roadmap.mark(task.id, f"[VERIFIED - Sprint #{self.sprint_count} | score {report.score}]", completed=True)
            self.failure_streak = 0
            catalog.upsert_feature(self.ws, {
                **phase5["catalog_entry"],
                "status": "VERIFIED",
                "audit_score": report.score,
                "verified_at": now_str,
            })
            console.print(f"        -> [bold green]SPRINT VERIFICATO[/bold green] (playability {report.score}/100).")
        else:
            self.failure_streak += 1
            restored = 0
            if not self.dry_run:
                restored = snapshot.restore()
            self.roadmap.mark(task.id, f"[BLOCKED - audit {report.score}/100]", completed=False)
            reasons = [f"[{f.code}] {f.message}" for f in (findings + report.errors)[:6]]
            console.print(f"        -> [bold red]SPRINT BLOCCATO[/bold red] (rollback di {restored} file).")
            for reason in reasons:
                console.print(f"          [red]- {reason}[/red]")
            result["blocked_reasons"] = reasons

        self._append_sprint_log(task, phase1, phase2, phase3, phase4, phase5, report, elapsed, now_str, passed)
        return result

    def _append_sprint_log(
        self,
        task: RoadmapTask,
        phase1: Dict[str, Any],
        phase2: Dict[str, Any],
        phase3: Dict[str, Any],
        phase4: Dict[str, Any],
        phase5: Dict[str, Any],
        report,
        elapsed: float,
        now_str: str,
        passed: bool,
    ) -> None:
        log_entry = f"""
### Studio Sprint #{self.sprint_count} - [{task.id}] {task.title} ({now_str})
- **Epica:** {task.epic}
- **Feature kind:** `{phase1['kind']}`
- **Zona Mappa:** `{phase5['assigned_zone']}`
- **Stato:** `{'VERIFIED' if passed else 'BLOCKED'}` (Durata: `{elapsed}s`, Playability: `{report.score}/100`)
- **Oggetto:** `{phase1['new_item']['name']}` (#{phase1['new_item']['id']})
- **Entita:** `{phase1['new_mob']['name']}` (#{phase1['new_mob']['id']}, Lv.{phase1['new_mob']['level']})
- **Server/Client:** `{phase3['js_file']}` + `{phase3['gd_file']}`
- **Network:** opcode {phase2['opcode_request']}/{phase2['opcode_response']} action `{phase2['action_name']}`
- **Audit:** {len(report.errors)} errori, {len(report.warnings)} warning, runtime={'OK' if report.runtime_ok else 'FALLITO'}
- **File:** `docs/GDD.md`, `docs/items.json`, `docs/mobs.json`, `docs/skills.json`, `docs/NETWORK_SPEC.json`, `docs/DB_SCHEMA.sql`, `docs/drops.json`, `docs/FEATURES.json`, `docs/ASSET_MANIFEST.json`, `docs/world_zones.json`, `{phase4['icon_file']}`, `{phase4['item_glb']}`, `{phase4['mob_glb']}`

---
"""
        self.ws.append_text("docs/AUTONOMOUS_ITERATIONS.md", log_entry)

    # ------------------------------------------------------------------
    # Remediation sprints
    # ------------------------------------------------------------------
    def _execute_remediation_sprint(self, task: RoadmapTask, snapshot: WorkspaceSnapshot, start_time: float) -> Dict[str, Any]:
        console.print(f"\n[bold cyan]REMEDIATION: [{task.id}] {task.title}[/bold cyan]")
        before = self.auditor.audit(runtime=False)
        actions = self._auto_repair_all()
        for action in actions:
            console.print(f"        [dim]- {action}[/dim]")
        after = self.auditor.audit(runtime=True)
        improved = len(after.errors) < len(before.errors)
        success = not after.errors and after.runtime_ok is not False and after.score >= self.config.min_audit_score
        if success:
            status = f"[VERIFIED - Remediation | score {after.score}]"
            self.failure_streak = 0
            self.roadmap.mark(task.id, status, completed=True)
        elif improved:
            status = f"[PARTIAL - Remediation | score {after.score}]"
            self.failure_streak = 0
            self.roadmap.mark(task.id, status, completed=True)
        else:
            self.failure_streak += 1
            self.roadmap.mark(task.id, f"[BLOCKED - audit {after.score}/100]", completed=False)

        elapsed = round(time.time() - start_time, 2)
        now_str = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        self.ws.append_text("docs/AUTONOMOUS_ITERATIONS.md", f"""
### Studio Sprint #{self.sprint_count} - REMEDIATION [{task.id}] {task.title} ({now_str})
- **Azioni automatiche:** {len(actions)}
- **Errori prima/dopo:** {len(before.errors)} -> {len(after.errors)}
- **Playability:** {before.score} -> {after.score}
- **Stato:** `{'VERIFIED' if success else ('PARTIAL' if improved else 'BLOCKED')}`
- **Dettaglio azioni:** {"; ".join(actions[:12]) or "nessuna"}

---
""")
        return {
            "sprint": self.sprint_count,
            "task_id": task.id,
            "feature": f"[{task.id}] {task.title}",
            "epic": task.epic,
            "kind": "remediation",
            "assigned_zone": "-",
            "new_item": "-",
            "new_mob": "-",
            "js_module": "-",
            "gd_module": "-",
            "icon_2d": "-",
            "models_3d": "-",
            "test_success": success,
            "audit_score": after.score,
            "audit_errors": len(after.errors),
            "duration": elapsed,
            "timestamp": now_str,
            "status": "VERIFIED" if success else ("PARTIAL" if improved else "BLOCKED"),
            "actions": actions,
        }

    # ------------------------------------------------------------------
    # Sprint driver
    # ------------------------------------------------------------------
    def execute_single_sprint(self) -> Dict[str, Any]:
        self.sprint_count += 1
        start_time = time.time()
        task = self._select_task()
        kind = self._task_kind(task)

        console.print("\n[bold magenta]" + "=" * 79 + "[/bold magenta]")
        console.print(f"[bold green]▶ PIPELINE SPRINT #{self.sprint_count}: [{task.id}] {task.title}[/bold green]")
        console.print(f"[cyan]  Epica:[/] {task.epic}  |  [cyan]tipo:[/] {kind}\n")

        snapshot = self.ws.snapshot(WATCHED_PATHS, label=f"sprint_{self.sprint_count}")
        try:
            if kind == "remediation":
                result = self._execute_remediation_sprint(task, snapshot, start_time)
            else:
                phase1 = self.run_phase_1_vision_and_gdd(task)
                phase2 = self.run_phase_2_specs_and_db(task, phase1)
                phase3 = self.run_phase_3_core_development(task, phase1, phase2)
                phase4 = self.run_phase_4_artists_2d_and_3d(task, phase1)
                phase5 = self.run_phase_5_system_integrator(task, phase1, phase2, phase3, phase4)
                result = self.run_phase_6_qa_and_commit(
                    task, phase1, phase2, phase3, phase4, phase5, snapshot, start_time
                )
        except Exception as exc:
            if not self.dry_run:
                snapshot.restore_if_unapplied()
            self.failure_streak += 1
            self.roadmap.mark(task.id, f"[BLOCKED - exception]", completed=False)
            console.print(f"[bold red]Errore durante lo sprint: {exc}[/bold red]")
            result = {
                "sprint": self.sprint_count,
                "task_id": task.id,
                "feature": f"[{task.id}] {task.title}",
                "epic": task.epic,
                "kind": kind,
                "assigned_zone": "-",
                "new_item": "-",
                "new_mob": "-",
                "js_module": "-",
                "gd_module": "-",
                "icon_2d": "-",
                "models_3d": "-",
                "test_success": False,
                "audit_score": 0,
                "audit_errors": 1,
                "duration": round(time.time() - start_time, 2),
                "timestamp": datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
                "status": "BLOCKED",
                "blocked_reasons": [str(exc)],
            }

        self._print_summary(result)
        return result

    def _print_summary(self, result: Dict[str, Any]) -> None:
        table = Table(title=f"Riepilogo Sprint #{result['sprint']} - {result['status']}")
        table.add_column("Proprieta", style="cyan")
        table.add_column("Dettaglio", style="white")
        table.add_row("Epica GDD", result["epic"])
        table.add_row("Task", result["feature"])
        table.add_row("Tipo", result["kind"])
        table.add_row("Nuovo Oggetto & Mob", f"{result['new_item']} | {result['new_mob']}")
        table.add_row("Grafico 2D (Icona .png)", result["icon_2d"])
        table.add_row("Grafico 3D (Mesh .glb)", result["models_3d"])
        table.add_row("Server / Client", f"{result['js_module']} + {result['gd_module']}")
        table.add_row(
            "Quality Gate",
            f"[bold green]VERIFICATO[/bold green] (score {result['audit_score']}/100)"
            if result["test_success"] else
            f"[bold red]BLOCCATO[/bold red] (score {result['audit_score']}/100, {result['audit_errors']} errori)",
        )
        table.add_row("Durata", f"{result['duration']}s")
        console.print(table)

    # ------------------------------------------------------------------
    # Public loop
    # ------------------------------------------------------------------
    def start_studio_loop(self, max_sprints: Optional[int] = None):
        console.print(Panel.fit(
            "[bold green]TEAMAGENT - AUTONOMOUS met1n2-STYLE GAME STUDIO[/bold green]\n"
            "[italic cyan]Obiettivo: un Action MMORPG giocabile (mobbing/cleave -> loot -> forgia/pietre -> Monoliti -> progresso).\n"
            "Ogni sprint passa da un quality gate su raggiungibilita, asset, protocolli e test runtime; gli sprint rotti vengono annullati.[/italic cyan]\n"
            f"Modello LLM: [bold]{self.config.default_model}[/bold] | Backend: Node.js | Client: Godot 4\n"
            f"Audit minimo: {self.config.min_audit_score}/100 | Parallelo: {self.parallel_agents} | Offline: {self.offline}"
        ))

        if not self.offline:
            if not self.client.model_available(self.config.default_model):
                console.print(f"[bold yellow]{self.client.model_diagnostic(self.config.default_model)}[/bold yellow]")
                if self.config.auto_pull_model:
                    self.client.ensure_model(self.config.default_model, auto_pull=True)

        try:
            while not self.stop_requested:
                self.execute_single_sprint()

                if self.failure_streak >= self.config.max_sprint_failures:
                    console.print(
                        f"\n[bold red]Interruzione di sicurezza: {self.failure_streak} sprint consecutivi falliti.[/bold red]"
                    )
                    break
                if max_sprints and self.sprint_count >= max_sprints:
                    console.print(f"\n[bold yellow]Raggiunto il numero di sprint richiesti ({max_sprints}).[/bold yellow]")
                    break
                if not self.stop_requested:
                    console.print(f"\n[dim]Prossimo sprint tra {self.interval_seconds}s (CTRL+C per fermare)...[/dim]")
                    self._interruptible_sleep(self.interval_seconds)
        except KeyboardInterrupt:
            self.stop_requested = True

        report = self.auditor.audit(runtime=False)
        stats = self.roadmap.stats()
        console.print("\n======================================================================")
        console.print(" [STUDIO ARRESTATO IN SICUREZZA]")
        console.print(f" Sprint completati: [bold green]{self.sprint_count}[/bold green]")
        console.print(f" Roadmap: {stats.completed}/{stats.total} task completati, {stats.blocked} bloccati, {stats.epics} epiche")
        console.print(f" Playability score: [bold yellow]{report.score}/100[/bold yellow] | Errori: {len(report.errors)} | Warning: {len(report.warnings)}")
        console.print(f" LLM: {self.client.describe()}")
        console.print(f" Storico: [bold yellow]docs/AUTONOMOUS_ITERATIONS.md[/bold yellow]")
        console.print("======================================================================\n")

    # ------------------------------------------------------------------
    # Utility used by CLI/CI
    # ------------------------------------------------------------------
    def run_node_tests(self) -> Dict[str, Any]:
        ok, output = self.auditor._run(["node", "game_server/test_backend.js"], timeout=90)
        return {"success": ok, "output": output}

    def run_pytest_suite(self) -> Dict[str, Any]:
        ok, output = self.auditor._run(
            [sys.executable, "-m", "pytest", "tests/test_combat_math.py", "tests/test_network_spec.py", "-q"],
            timeout=90,
        )
        return {"success": ok, "output": output}


def _dedupe(entries: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    seen = set()
    cleaned = []
    for entry in entries:
        if not isinstance(entry, dict):
            continue
        key = entry.get("id")
        if key in seen:
            continue
        seen.add(key)
        cleaned.append(entry)
    return cleaned
