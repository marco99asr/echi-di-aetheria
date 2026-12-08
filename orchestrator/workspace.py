"""
Workspace primitives: safe reads/writes, atomic JSON persistence and
per-sprint snapshots with rollback.

The autonomous studio mutates documentation, data catalogs and generated code
on every sprint. If a sprint produces broken artifacts we must be able to put
the repository back exactly as it was before the sprint started.
"""
from __future__ import annotations

import json
import os
import shutil
import tempfile
import time
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional


class WorkspaceError(RuntimeError):
    pass


def _is_probably_text(path: Path) -> bool:
    return path.suffix.lower() in {
        ".json", ".md", ".sql", ".js", ".gd", ".tscn", ".godot", ".txt", ".yml", ".yaml", ".html", ".css"
    }


def iter_files(target: Path) -> Iterable[Path]:
    """Yields files under target (or target itself), skipping caches."""
    if not target.exists():
        return
    if target.is_file():
        yield target
        return
    for root, dirs, files in os.walk(target):
        dirs[:] = [d for d in dirs if d not in {"__pycache__", ".git", ".godot", "node_modules"}]
        for name in files:
            if name.endswith((".pyc", ".pyo")):
                continue
            yield Path(root) / name


class Workspace:
    def __init__(self, root: str, state_dir: Optional[str] = None):
        self.root = Path(root).resolve()
        self.state_dir = Path(state_dir).resolve() if state_dir else self.root / ".teamagent"
        self.state_dir.mkdir(parents=True, exist_ok=True)

    def path(self, relative: str) -> Path:
        candidate = (self.root / relative).resolve()
        if self.root not in candidate.parents and candidate != self.root:
            raise WorkspaceError(f"Percorso fuori dal progetto: {relative}")
        return candidate

    def rel(self, path: Path) -> str:
        return path.resolve().relative_to(self.root).as_posix()

    # ------------------------------------------------------------------
    # Text / JSON persistence
    # ------------------------------------------------------------------
    def read_text(self, relative: str, default: str = "") -> str:
        target = self.path(relative)
        if not target.exists():
            return default
        return target.read_text(encoding="utf-8", errors="replace")

    def write_text(self, relative: str, content: str) -> Path:
        target = self.path(relative)
        target.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp_name = tempfile.mkstemp(prefix=".tmp_", dir=str(target.parent))
        try:
            with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as handle:
                handle.write(content)
            os.replace(tmp_name, target)
        finally:
            if os.path.exists(tmp_name):
                os.unlink(tmp_name)
        return target

    def append_text(self, relative: str, content: str) -> Path:
        target = self.path(relative)
        target.parent.mkdir(parents=True, exist_ok=True)
        with open(target, "a", encoding="utf-8", newline="\n") as handle:
            handle.write(content)
        return target

    def read_json(self, relative: str, default: Any = None) -> Any:
        target = self.path(relative)
        if not target.exists():
            return default
        try:
            with open(target, "r", encoding="utf-8") as handle:
                return json.load(handle)
        except Exception as exc:
            raise WorkspaceError(f"JSON non valido in {relative}: {exc}") from exc

    def read_json_lenient(self, relative: str, default: Any = None) -> Any:
        try:
            return self.read_json(relative, default)
        except WorkspaceError:
            return default

    def write_json(self, relative: str, data: Any) -> Path:
        payload = json.dumps(data, indent=2, ensure_ascii=False)
        if not payload.endswith("\n"):
            payload += "\n"
        return self.write_text(relative, payload)

    def exists(self, relative: str) -> bool:
        return self.path(relative).exists()

    def delete(self, relative: str) -> None:
        target = self.path(relative)
        if target.is_dir():
            shutil.rmtree(target, ignore_errors=True)
        elif target.exists():
            target.unlink()

    # ------------------------------------------------------------------
    # Snapshots
    # ------------------------------------------------------------------
    def snapshot(self, watched: Iterable[str], label: str = "sprint") -> "WorkspaceSnapshot":
        return WorkspaceSnapshot(self, list(watched), label)


@dataclass
class WorkspaceSnapshot:
    """In-memory snapshot of a set of files/directories.

    Restoring rewrites every captured file byte-for-byte and removes files that
    were created after the snapshot inside captured directories.
    """

    workspace: Workspace
    watched: List[str]
    label: str = "sprint"
    _files: Dict[str, bytes] = field(default_factory=dict)
    _dirs: List[str] = field(default_factory=list)
    _missing: List[str] = field(default_factory=list)
    _created_at: float = field(default_factory=time.time)
    _applied: bool = False

    def __post_init__(self) -> None:
        for relative in self.watched:
            target = self.workspace.path(relative)
            if target.is_dir():
                self._dirs.append(relative)
                for file_path in iter_files(target):
                    self._files[self.workspace.rel(file_path)] = file_path.read_bytes()
            elif target.is_file():
                self._files[self.workspace.rel(target)] = target.read_bytes()
            else:
                # File did not exist: if the sprint creates it, rollback removes it.
                self._missing.append(relative)

    @property
    def file_count(self) -> int:
        return len(self._files)

    def describe(self) -> str:
        return (
            f"snapshot '{self.label}': {len(self._files)} file, "
            f"{len(self._dirs)} cartelle, {len(self._missing)} file assenti"
        )

    def restore(self) -> int:
        """Restores the snapshot; returns the number of file operations performed."""
        if self._applied:
            return 0
        operations = 0
        # Remove files that did not exist when the snapshot was taken.
        for relative in self._missing:
            target = self.workspace.path(relative)
            if target.is_file():
                try:
                    target.unlink()
                    operations += 1
                except OSError:
                    pass
        # Remove files created after the snapshot inside watched directories.
        for relative_dir in self._dirs:
            directory = self.workspace.path(relative_dir)
            for file_path in iter_files(directory):
                rel = self.workspace.rel(file_path)
                if rel not in self._files:
                    try:
                        file_path.unlink()
                        operations += 1
                    except OSError:
                        pass
        # Restore captured bytes.
        for rel, payload in self._files.items():
            target = self.workspace.path(rel)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(payload)
            operations += 1
        self._applied = True
        return operations

    def restore_if_unapplied(self) -> int:
        return 0 if self._applied else self.restore()


def dedupe_by_id(entries: List[Dict[str, Any]], fallback: str = "id") -> List[Dict[str, Any]]:
    """Keeps the first occurrence of every id, preserving order."""
    seen = set()
    cleaned: List[Dict[str, Any]] = []
    for entry in entries:
        if not isinstance(entry, dict):
            continue
        key = entry.get("id")
        if key is None:
            key = entry.get(fallback)
        if key in seen:
            continue
        seen.add(key)
        cleaned.append(entry)
    return cleaned


def next_numeric_id(entries: List[Dict[str, Any]], minimum: int = 1) -> int:
    values = [entry.get("id") for entry in entries if isinstance(entry.get("id"), int)]
    return max(values, default=minimum - 1) + 1


def ensure_list_of_dicts(value: Any) -> List[Dict[str, Any]]:
    if isinstance(value, list):
        return [v for v in value if isinstance(v, dict)]
    if isinstance(value, dict):
        for key in ("items", "entries", "data", "assets", "features", "zones"):
            if isinstance(value.get(key), list):
                return [v for v in value[key] if isinstance(v, dict)]
    return []
