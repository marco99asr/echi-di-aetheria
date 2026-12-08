"""Headless Godot runtime smoke tests.

These tests only run when a Godot 4 editor binary is available. The binary is
resolved in this order:

1. the ``GODOT_BIN`` environment variable;
2. a ``godot.env`` file in the repository root (``GODOT_BIN=<path>``);
3. ``godot`` on ``PATH``;
4. a ``Godot_v*_stable_win64.exe`` folder on the current user's Desktop.

When no binary is found the whole module is skipped, so CI without Godot and
plain ``pytest`` runs keep working. The tests parse every script through a real
editor import and then boot the main scenes headless for a few frames, failing
on any engine ``ERROR`` or GDScript parse error.
"""

from __future__ import annotations

import glob
import os
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
CLIENT_DIR = ROOT / "game_client"


def _read_godot_env() -> str | None:
    env_file = ROOT / "godot.env"
    if not env_file.exists():
        return None
    for raw_line in env_file.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        if key.strip() == "GODOT_BIN":
            return value.strip().strip('"').strip("'")
    return None


def _desktop_candidate() -> str | None:
    if sys.platform != "win32":
        return None
    desktop = Path.home() / "Desktop"
    matches = sorted(glob.glob(str(desktop / "Godot_v*_stable_win64.exe" / "Godot_v*_stable_win64.exe")))
    return matches[-1] if matches else None


def _resolve_godot() -> str | None:
    candidates = [
        os.environ.get("GODOT_BIN"),
        _read_godot_env(),
        shutil.which("godot"),
        _desktop_candidate(),
    ]
    for candidate in candidates:
        if candidate and Path(candidate).is_file():
            return str(Path(candidate))
    return None


GODOT_BIN = _resolve_godot()

pytestmark = pytest.mark.skipif(
    GODOT_BIN is None,
    reason="Godot 4 binary not found (set GODOT_BIN or create godot.env)",
)

ERROR_MARKERS = ("SCRIPT ERROR", "Parse Error", "ERROR:")


def _run_godot(args: list[str], timeout: int = 240) -> subprocess.CompletedProcess[str]:
    assert GODOT_BIN is not None
    return subprocess.run(
        [GODOT_BIN, "--headless", "--path", str(CLIENT_DIR), *args],
        cwd=ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=timeout,
    )


def _assert_no_engine_errors(output: str, label: str) -> None:
    bad_lines = [line for line in output.splitlines() if any(marker in line for marker in ERROR_MARKERS)]
    assert not bad_lines, f"{label} reported engine errors:\n" + "\n".join(bad_lines[:40])


def test_project_imports_without_script_errors() -> None:
    """The editor import compiles every GDScript and every resource dependency."""
    result = _run_godot(["--import"])
    _assert_no_engine_errors(result.stdout + "\n" + result.stderr, "Godot import")
    assert result.returncode == 0, f"Godot import exited with {result.returncode}"


@pytest.mark.parametrize(
    "scene",
    [
        "res://scenes/VerticalSlice.tscn",
        "res://scenes/Login.tscn",
        "res://scenes/World.tscn",
    ],
)
def test_scene_boots_headless_without_errors(scene: str, tmp_path: Path) -> None:
    """Boot each scene for a few frames and assert the runtime log is clean."""
    log_file = tmp_path / (Path(scene).stem + ".log")
    result = _run_godot(["--scene", scene, "--quit-after", "30", "--log-file", str(log_file)])
    log = log_file.read_text(encoding="utf-8", errors="replace") if log_file.exists() else ""
    _assert_no_engine_errors(log + "\n" + result.stdout + "\n" + result.stderr, f"Godot scene {scene}")
    assert result.returncode == 0, f"Godot scene {scene} exited with {result.returncode}"
