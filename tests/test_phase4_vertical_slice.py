"""Integrity checks for Phase 4 shaders, live shader wiring, UI input isolation, world, and scene."""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CLIENT_DIR = ROOT / "game_client"
SRC_DIR = CLIENT_DIR / "src"
SHADERS_DIR = CLIENT_DIR / "assets" / "shaders"


def test_phase4_files_exist():
    expected = [
        SHADERS_DIR / "weapon_upgrade_aura.gdshader",
        SHADERS_DIR / "metin_magma_rock.gdshader",
        SRC_DIR / "world" / "ProceduralTerrain.gd",
        SRC_DIR / "world" / "VillagePrototypeWorld.gd",
        SRC_DIR / "ui" / "TargetFrameUI.gd",
        SRC_DIR / "ui" / "InventoryPanelUI.gd",
        SRC_DIR / "ui" / "BlacksmithModalUI.gd",
        SRC_DIR / "ui" / "MetinHUD.gd",
        CLIENT_DIR / "scenes" / "VerticalSlice.tscn",
    ]
    for path in expected:
        assert path.exists(), f"Missing Phase 4 file: {path}"
        assert path.stat().st_size > 100, f"Phase 4 file empty: {path}"


def test_shaders_and_live_data_wiring():
    weapon_shader = (SHADERS_DIR / "weapon_upgrade_aura.gdshader").read_text(encoding="utf-8")
    assert "shader_type spatial;" in weapon_shader
    assert "uniform int upgrade_level" in weapon_shader
    for tier in ("upgrade_level == 7", "upgrade_level == 8", "upgrade_level >= 9"):
        assert tier in weapon_shader

    metin_shader = (SHADERS_DIR / "metin_magma_rock.gdshader").read_text(encoding="utf-8")
    assert "shader_type spatial;" in metin_shader
    assert "uniform float hp_ratio" in metin_shader

    pc_src = (SRC_DIR / "player" / "PlayerController3D.gd").read_text(encoding="utf-8")
    assert 'res://assets/shaders/weapon_upgrade_aura.gdshader' in pc_src
    assert 'set_shader_parameter("upgrade_level"' in pc_src
    assert "InventoryManager.upgrade_resolved.connect" in pc_src

    metin_src = (SRC_DIR / "combat" / "MetinStone.gd").read_text(encoding="utf-8")
    assert 'res://assets/shaders/metin_magma_rock.gdshader' in metin_src
    assert 'set_shader_parameter("hp_ratio"' in metin_src
    assert "_sync_shader_hp()" in metin_src


def test_ui_input_isolation_blocks_3d_pass_through():
    pc_src = (SRC_DIR / "player" / "PlayerController3D.gd").read_text(encoding="utf-8")
    assert "func _is_pointer_over_ui() -> bool" in pc_src
    assert "func _is_modal_ui_open() -> bool" in pc_src
    assert "gui_get_hovered_control()" in pc_src

    for rel in (
        "ui/TargetFrameUI.gd",
        "ui/InventoryPanelUI.gd",
        "ui/BlacksmithModalUI.gd",
        "ui/MetinHUD.gd",
    ):
        ui_src = (SRC_DIR / rel).read_text(encoding="utf-8")
        assert "Control.MOUSE_FILTER_STOP" in ui_src, f"{rel} must enforce MOUSE_FILTER_STOP on interactive UI"

    bs_src = (SRC_DIR / "ui" / "BlacksmithModalUI.gd").read_text(encoding="utf-8")
    assert 'add_to_group("blocking_modals")' in bs_src


def test_vertical_slice_scene_points_to_prototype_world():
    tscn = (CLIENT_DIR / "scenes" / "VerticalSlice.tscn").read_text(encoding="utf-8")
    assert 'res://src/world/VillagePrototypeWorld.gd' in tscn
