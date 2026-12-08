"""S1-Q04 — Gate di verifica Sprint 1 (Solaris hunt camps).

Contratti: docs/CONTRACTS.md S1.1–S1.3. Il gate:
  1. valida il tool di staging (destinazioni, collisioni, baseline intatta);
  2. assembla una copia temporanea e la importa senza errori GDScript;
  3. apre headless le due scene di ingresso (VerticalSlice + Login);
  4. verifica gerarchia, ancore, grounding e riferimenti GLB della scena
     dei campi contro i dati server (zone_spawns.json);
  5. verifica l'assenza di spawn locali introdotti dalla scena dei campi.

Se gli artefatti di Antigravity (scena campi, GLB, scena di ingresso) non
sono ancora committati il gate FALLISCE con l'elenco puntuale delle risorse
mancanti: uno skip non è accettazione (ROADMAP_SPRINT §Gate).
"""

from __future__ import annotations

import json
import subprocess
from pathlib import Path

import pytest

from stage_sprint1_client import REPO_ROOT, stage_project
from test_godot_runtime import _assert_no_engine_errors, GODOT_BIN

ZONE_SPAWNS_FILE = REPO_ROOT / "server" / "packages" / "shared" / "data" / "zone_spawns.json"

# Ancore da contratto S1.1 (id pack -> nodo marker atteso + Label3D col nome del campo)
HUNT_CAMP_MARKERS = {
    "sp_sol_north_boars": ("NorthBoars", "Cinghiali del Nord"),
    "sp_sol_east_bandits": ("EastBandits", "Banditi dell'Est"),
    "sp_sol_south_wolves": ("SouthWolves", "Lupi del Sud"),
}

ENTRY_SCENES = [
    "res://scenes/VerticalSlice.tscn",
    "res://scenes/Login.tscn",
]

CAMP_SCENE_GIT = REPO_ROOT / "client" / "scenes" / "solaris" / "SolarisHuntCamps.tscn"
ENTRY_SCENE_GIT = REPO_ROOT / "client" / "scenes" / "VerticalSlice.tscn"
GLB_GIT = REPO_ROOT / "assets" / "solaris" / "hunt_camp.glb"


def _load_solaris_anchors() -> dict[str, tuple[float, float]]:
    data = json.loads(ZONE_SPAWNS_FILE.read_text(encoding="utf-8"))
    anchors: dict[str, tuple[float, float]] = {}
    for entry in data["spawns"]:
        if entry.get("zoneId") != "village_solaris_1":
            continue
        if entry["id"] in HUNT_CAMP_MARKERS:
            anchors[entry["id"]] = (float(entry["x"]), float(entry["z"]))
    return anchors


def _load_zone_spawns() -> list[dict]:
    data = json.loads(ZONE_SPAWNS_FILE.read_text(encoding="utf-8"))
    return [s for s in data["spawns"] if s.get("zoneId") == "village_solaris_1"]


def _stage_to(tmp_path: Path) -> Path:
    out_dir = tmp_path / "sprint1_client"
    stage_project(out_dir)
    return out_dir


def _run_godot_staged(staged_dir: Path, args: list[str], timeout: int = 240) -> subprocess.CompletedProcess[str]:
    assert GODOT_BIN is not None
    return subprocess.run(
        [GODOT_BIN, "--headless", "--path", str(staged_dir), *args],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=timeout,
    )


# ---------------------------------------------------------------------------
# 1. Validazione del tool di staging
# ---------------------------------------------------------------------------

def test_stage_rejects_invalid_destinations(tmp_path: Path) -> None:
    with pytest.raises(ValueError):
        stage_project(REPO_ROOT / "inside_repo_stage")  # dentro la repo
    non_empty = tmp_path / "nonempty"
    non_empty.mkdir()
    (non_empty / "file.txt").write_text("x", encoding="utf-8")
    with pytest.raises(ValueError):
        stage_project(non_empty)


def test_stage_copies_baseline_and_scripts(tmp_path: Path) -> None:
    staged = _stage_to(tmp_path)
    # Baseline intatta e copiate
    assert (staged / "project.godot").is_file()
    assert not (staged / ".godot").exists()
    assert (staged / "src" / "world" / "VillagePrototypeWorld.gd").is_file()
    # Overlay script di Qwen3
    assert (staged / "scripts" / "sprint1" / "SolarisWorld.gd").is_file()
    # La baseline Git non è stata toccata
    assert (REPO_ROOT / "game_client" / "project.godot").is_file()


def test_stage_reports_missing_antigravity_artifacts(tmp_path: Path) -> None:
    missing, collisions = stage_project(tmp_path / "out")
    missing_text = "\n".join(missing)
    # Fino alla consegna di Antigravity, scene/assets possono mancare:
    # il tool deve segnalarlo esplicitamente (nessuna collisione inattesa).
    if not CAMP_SCENE_GIT.exists():
        assert "scenes/" in missing_text
    assert collisions == [] or all("VerticalSlice.tscn" not in c for c in collisions)


# ---------------------------------------------------------------------------
# 2-3. Import + boot headless della copia assemblata
# ---------------------------------------------------------------------------

@pytest.mark.skipif(GODOT_BIN is None, reason="Godot 4 non disponibile")
def test_staged_project_imports_and_boots_entry_scenes(tmp_path: Path) -> None:
    staged = _stage_to(tmp_path)
    result = _run_godot_staged(staged, ["--import"])
    _assert_no_engine_errors(result.stdout + "\n" + result.stderr, "Staged import")
    assert result.returncode == 0

    for scene in ENTRY_SCENES:
        result = _run_godot_staged(staged, ["--scene", scene, "--quit-after", "30"])
        _assert_no_engine_errors(result.stdout + "\n" + result.stderr, f"Staged scene {scene}")
        assert result.returncode == 0


# ---------------------------------------------------------------------------
# 4-5. Gerarchia, ancore, grounding, GLB e assenza spawn locali
# ---------------------------------------------------------------------------

def _require_antigravity_artifacts() -> None:
    missing = [str(p.relative_to(REPO_ROOT)) for p in (CAMP_SCENE_GIT, ENTRY_SCENE_GIT, GLB_GIT) if not p.exists()]
    if missing:
        pytest.fail(
            "[DA CORREGGERE] Artefatti Antigravity mancanti (gate non verificabile): "
            + ", ".join(missing)
            + " — consegnare S1-A01..S1-A03 secondo CONTRACTS S1.3."
        )


def test_hunt_camp_scene_hierarchy_matches_contracts() -> None:
    _require_antigravity_artifacts()
    anchors = _load_solaris_anchors()
    assert set(anchors) == set(HUNT_CAMP_MARKERS), " Ancore S1.1 diverse dal contratto"

    camp_tscn = CAMP_SCENE_GIT.read_text(encoding="utf-8")
    entry_tscn = ENTRY_SCENE_GIT.read_text(encoding="utf-8")

    # Root della scena campi: SolarisHuntCamps: Node3D
    assert 'name="SolarisHuntCamps" type="Node3D"' in camp_tscn

    import math

    for pack_id, (marker_name, label_name) in HUNT_CAMP_MARKERS.items():
        ax, az = anchors[pack_id]
        # Marker3D dichiarato col nome del contratto
        assert f'name="{marker_name}" type="Marker3D"' in camp_tscn, f"marker {marker_name} assente"
        # Label3D col nome del campo da contratto S1.1
        assert f'text = "{label_name}"' in camp_tscn, f"Label3D '{label_name}' assente"
        # Riferimento al GLB condiviso
        assert "res://assets/solaris/hunt_camp.glb" in camp_tscn, "GLB kit non referenziato"
        # Assenza di spawn/gameplay nella scena dei campi (S1.3)
        lowered = camp_tscn.lower()
        for forbidden in ("enemyai", "metinstone", "lootdrop", "spawn"):
            assert forbidden not in lowered, f"scena campi contiene gameplay: {forbidden}"
        # Ancora del marker alla posizione S1.1 (la transform segue la riga del nodo)
        camp_lines = camp_tscn.splitlines()
        marker_idx = next(
            (i for i, line in enumerate(camp_lines) if f'name="{marker_name}"' in line), -1
        )
        assert marker_idx >= 0, f"marker {marker_name} non trovato"
        transform_line = next(
            (line for line in camp_lines[marker_idx + 1 :] if "Transform3D(" in line), ""
        )
        assert f"{ax:g}" in transform_line and f"{az:g}" in transform_line, (
            f"ancore {pack_id} ({ax},{az}) non trovate in {transform_line!r}"
        )
        # CampVisual: offset orizzontale >= spreadMeters + 2 (contratto S1.3)
        camp_lines_local = camp_tscn.splitlines()
        visual_idx = next(
            (
                i
                for i, line in enumerate(camp_lines_local)
                if f'name="CampVisual"' in line and f'parent="{marker_name}"' in line
            ),
            -1,
        )
        assert visual_idx >= 0, f"CampVisual figlio di {marker_name} assente"
        visual_transform = next(
            (
                line
                for line in camp_lines_local[visual_idx + 1 :]
                if "Transform3D(" in line
            ),
            "",
        )
        assert visual_transform, f"trasform CampVisual di {marker_name} assente"
        transform_values = visual_transform.split("Transform3D(")[1].split(")")[0].split(",")
        ox, oz = float(transform_values[-3]), float(transform_values[-1])
        spread = next(s["spreadMeters"] for s in _load_zone_spawns() if s["id"] == pack_id)
        assert math.hypot(ox, oz) >= spread + 2 - 0.01, (
            f"offset CampVisual {math.hypot(ox, oz):.2f}m < spread+2 ({spread + 2}m) per {pack_id}"
        )

    # Scena di ingresso: root VerticalSliceWorld: Node3D con script SolarisWorld.gd
    assert 'name="VerticalSliceWorld" type="Node3D"' in entry_tscn
    assert "res://scripts/sprint1/SolarisWorld.gd" in entry_tscn
    # Nessuna seconda istanza dei campi dentro la .tscn (il mount è delegato allo script)
    assert "SolarisHuntCamps.tscn" not in entry_tscn


def test_marker_grounding_runtime(tmp_path: Path) -> None:
    """Boot headless con probe: marker e CampVisual a quota terreno (±0.05 m)."""
    _require_antigravity_artifacts()
    if GODOT_BIN is None:
        pytest.skip("Godot non disponibile: run saltato non vale come accettazione")

    staged = _stage_to(tmp_path)
    probe_dir = staged / "probe"
    probe_dir.mkdir()
    (probe_dir / "probe.gd").write_text(
        """
extends Node

const SCENE_PATH := "res://scenes/VerticalSlice.tscn"
const TERRAIN_SCRIPT := "res://src/world/ProceduralTerrain.gd"

func _ready() -> void:
\tvar packed := load(SCENE_PATH) as PackedScene
\tvar world := packed.instantiate() as Node3D
\tget_tree().root.add_child.call_deferred(world)
\tawait get_tree().process_frame
\tawait get_tree().process_frame
\tawait get_tree().process_frame
\tvar camps := world.get_node_or_null("SolarisHuntCamps") as Node3D
\tif camps == null:
\t\tprint("PROBE_FAIL: SolarisHuntCamps assente")
\t\tget_tree().quit(1)
\t\treturn
\tvar failures := 0
\tfor marker in camps.get_children():
\t\tif not (marker is Node3D):
\t\t\tcontinue
\t\tvar m3 := marker as Node3D
\t\tvar expected_y := ProceduralTerrain.get_height_at(m3.global_position.x, m3.global_position.z)
\t\tif absf(m3.global_position.y - expected_y) > 0.05:
\t\t\tprint("PROBE_FAIL: marker ", m3.name, " y=", m3.global_position.y, " atteso=", expected_y)
\t\t\tfailures += 1
\t\tfor visual in m3.get_children():
\t\t\tif visual is Node3D and (visual as Node3D).name == "CampVisual":
\t\t\t\tvar v3 := visual as Node3D
\t\t\t\tvar v_expected := ProceduralTerrain.get_height_at(v3.global_position.x, v3.global_position.z)
\t\t\t\tif absf(v3.global_position.y - v_expected) > 0.05:
\t\t\t\t\tprint("PROBE_FAIL: CampVisual ", m3.name, " y=", v3.global_position.y, " atteso=", v_expected)
\t\t\t\t\tfailures += 1
\tif failures == 0:
\t\tprint("PROBE_OK")
\tworld.queue_free()
\tawait get_tree().process_frame
\tget_tree().quit(0 if failures == 0 else 1)
""",
        encoding="utf-8",
    )
    (probe_dir / "probe.tscn").write_text(
        """[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://probe/probe.gd" id="1"]

[node name="Probe" type="Node"]
script = ExtResource("1")
""",
        encoding="utf-8",
    )
    # Import preliminare: risolve i class_name globali (ProceduralTerrain, autoload…)
    import_result = _run_godot_staged(staged, ["--import"])
    _assert_no_engine_errors(import_result.stdout + "\n" + import_result.stderr, "Grounding staging import")

    result = _run_godot_staged(staged, ["--scene", "res://probe/probe.tscn", "--quit-after", "60"])
    output = result.stdout + "\n" + result.stderr
    _assert_no_engine_errors(output, "Grounding probe")
    assert "PROBE_OK" in output, f"Probe grounding fallito:\n{output[-2000:]}"
    assert result.returncode == 0
