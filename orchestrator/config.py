"""
Configuration for the multi-agent orchestrator.

Default model: ``gemma4:12b`` (as required by the project brief).
Everything is overridable through environment variables so CI, offline runs and
experiments do not require code changes.
"""
from __future__ import annotations

import os
from dataclasses import dataclass, field


def _env_bool(name: str, default: bool) -> bool:
    value = os.getenv(name)
    if value is None:
        return default
    return value.strip().lower() in {"1", "true", "yes", "on", "si", "sì"}


def _env_int(name: str, default: int) -> int:
    try:
        return int(os.getenv(name, str(default)))
    except (TypeError, ValueError):
        return default


def _env_float(name: str, default: float) -> float:
    try:
        return float(os.getenv(name, str(default)))
    except (TypeError, ValueError):
        return default


@dataclass
class OrchestratorConfig:
    ollama_base_url: str = os.getenv("OLLAMA_BASE_URL", "http://localhost:11434")
    default_model: str = os.getenv("OLLAMA_MODEL", "gemma4:12b")
    coder_model: str = os.getenv("CODER_MODEL", os.getenv("OLLAMA_MODEL", "gemma4:12b"))
    timeout_seconds: int = _env_int("OLLAMA_TIMEOUT", 240)
    temperature: float = _env_float("LLM_TEMPERATURE", 0.25)
    num_ctx: int = _env_int("LLM_NUM_CTX", 8192)
    num_predict: int = _env_int("LLM_NUM_PREDICT", 1600)
    keep_alive: str = os.getenv("LLM_KEEP_ALIVE", "30m")

    # Orchestration / quality gates
    min_audit_score: int = _env_int("MIN_AUDIT_SCORE", 80)
    max_sprint_failures: int = _env_int("MAX_SPRINT_FAILURES", 3)
    parallel_agents: bool = _env_bool("PARALLEL_AGENTS", True)
    offline: bool = _env_bool("TEAMAGENT_OFFLINE", False)
    llm_cache: bool = _env_bool("TEAMAGENT_LLM_CACHE", False)
    auto_pull_model: bool = _env_bool("OLLAMA_AUTO_PULL", False)

    project_root: str = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    docs_dir: str = os.path.join(project_root, "docs")
    game_client_dir: str = os.path.join(project_root, "game_client")
    game_server_dir: str = os.path.join(project_root, "game_server")
    pipeline_dir: str = os.path.join(project_root, "scripts_pipeline")
    state_dir: str = os.path.join(project_root, ".teamagent")
    cache_dir: str = os.path.join(project_root, ".teamagent", "cache")
