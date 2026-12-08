#!/usr/bin/env python3
"""S1-Q04 — Staging del progetto client per lo Sprint 1 (contratto S1.3).

Assembla una copia temporanea del progetto Godot:
  1. baseline ``game_client/`` (senza ``.godot/``);
  2. overlay ``client/scripts/`` -> ``scripts/``;
  3. overlay ``client/scenes/`` -> ``scenes/``;
  4. overlay ``assets/`` (root repo) -> ``assets/``.

Unica sovrascrittura ammessa: ``scenes/VerticalSlice.tscn``. Ogni altra
collisione fra baseline e overlay è un errore di staging. La baseline
originaria non viene mai modificata.

Uso:
    python tests/stage_sprint1_client.py --output <cartella-nuova-o-vuota>

Exit code: 0 = ok, 1 = collisioni, 2 = destinazione non valida.
"""

from __future__ import annotations

import argparse
import shutil
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
BASELINE_DIR = REPO_ROOT / "game_client"

# (sorgente overlay, prefisso destinazione relativo alla copia)
OVERLAY_PAIRS: list[tuple[Path, str]] = [
    (REPO_ROOT / "client" / "scripts", "scripts"),
    (REPO_ROOT / "client" / "scenes", "scenes"),
    (REPO_ROOT / "assets", "assets"),
]

# Percorso destinazione (slash-normalized) unico sovrascrivibile per contratto.
ALLOWED_OVERWRITES: set[str] = {"scenes/VerticalSlice.tscn"}


def _is_inside_repo(path: Path) -> bool:
    try:
        path.resolve().relative_to(REPO_ROOT)
        return True
    except ValueError:
        return False


def stage_project(output: Path) -> tuple[list[str], list[str]]:
    """Esegue lo staging. Ritorna (missing, collisions).

    Solleva ValueError se la destinazione non è una cartella nuova/vuota
    esterna alla repository.
    """
    output = output.resolve()
    if _is_inside_repo(output):
        raise ValueError(f"La destinazione deve essere fuori dalla repo: {output}")
    if output.exists():
        if not output.is_dir():
            raise ValueError(f"La destinazione non è una cartella: {output}")
        if any(output.iterdir()):
            raise ValueError(f"La destinazione deve essere vuota o nuova: {output}")

    if not BASELINE_DIR.is_dir():
        raise ValueError(f"Baseline mancante: {BASELINE_DIR}")

    # 1. Copia della baseline (esclusa la cache .godot)
    shutil.copytree(BASELINE_DIR, output, ignore=shutil.ignore_patterns(".godot"))

    missing: list[str] = []
    collisions: list[str] = []

    # 2-4. Overlay degli artefatti per agente
    for src_dir, dest_prefix in OVERLAY_PAIRS:
        if not src_dir.is_dir():
            missing.append(f"{dest_prefix}/ (sorgente {src_dir} assente)")
            continue
        for file_path in src_dir.rglob("*"):
            if file_path.is_dir():
                continue
            rel = file_path.relative_to(src_dir).as_posix()
            dest_rel = f"{dest_prefix}/{rel}"
            dest_path = output / dest_prefix / rel
            if dest_path.exists():
                # File identici (es. artefatti già integrati nella baseline):
                # sovrascrittura noop, non collisione. Collisione solo se i
                # contenuti divergono e il path non è in allowlist.
                if _files_equal(file_path, dest_path):
                    continue
                if dest_rel not in ALLOWED_OVERWRITES:
                    collisions.append(dest_rel)
                    continue
            dest_path.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(file_path, dest_path)

    return missing, collisions


def _files_equal(left: Path, right: Path) -> bool:
    if left.stat().st_size != right.stat().st_size:
        return False
    return left.read_bytes() == right.read_bytes()


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Staging client Sprint 1 (S1.3)")
    parser.add_argument("--output", required=True, type=Path, help="cartella nuova/vuota fuori dalla repo")
    args = parser.parse_args(argv)

    try:
        missing, collisions = stage_project(args.output)
    except ValueError as exc:
        print(f"[stage] ERRORE: {exc}", file=sys.stderr)
        return 2

    print(f"[stage] Progetto assemblato in: {args.output}")
    for item in missing:
        print(f"[stage] RISORSA MANCANTE: {item}")
    for item in collisions:
        print(f"[stage] COLLISIONE INATTESA: {item}", file=sys.stderr)
    if not missing and not collisions:
        print("[stage] Overlay completi, nessuna collisione.")
    return 1 if collisions else 0


if __name__ == "__main__":
    raise SystemExit(main())
