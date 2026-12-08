"""Integrity tests for the met1n2 Remastered AAA visual, shader, and UI/UX overhaul."""

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
CLIENT_DIR = ROOT / "game_client"
SRC_DIR = CLIENT_DIR / "src"
TEX_DIR = CLIENT_DIR / "assets" / "textures"
ICON_DIR = CLIENT_DIR / "assets" / "ui" / "metin_icons"
SHADERS_DIR = CLIENT_DIR / "assets" / "shaders"


EXPECTED_ICONS = [
    "skill_warrior_triple_cut.png",
    "skill_warrior_sword_spin.png",
    "skill_warrior_sword_aura.png",
    "skill_warrior_strong_body.png",
    "item_potion_red_s.png",
    "item_potion_red_l.png",
    "item_potion_blue_s.png",
    "item_sword_recruit.png",
    "item_sword_broad.png",
    "item_greatsword_crescent.png",
    "item_armor_monk.png",
    "item_armor_black_steel.png",
    "item_helmet_iron.png",
    "item_shield_pentagon.png",
    "item_boots_leather.png",
    "item_scroll_blessed.png",
    "item_mat_iron_shard.png",
    "item_mat_wolf_fur_plus.png",
    "item_mat_white_pearl.png",
    "item_mat_blue_pearl.png",
    "item_mat_red_pearl.png",
    "item_book_sword_aura.png",
    "item_stone_deathblow_3.png",
    "item_blade_runic_sura.png",
    "item_daggers_shadow.png",
    "item_fan_jade.png",
    "ui_btn_character.png",
    "ui_btn_inventory.png",
    "ui_btn_blacksmith.png",
    "ui_btn_map.png",
    "ui_yang_coin.png",
    "ui_metin_crest.png",
]


def test_all_32_painted_icons_and_paperdoll_valid():
    for fname in EXPECTED_ICONS:
        p = ICON_DIR / fname
        assert p.exists(), f"Missing painted icon: {p}"
        assert p.stat().st_size > 1024, f"Icon unexpectedly small: {p}"
        with Image.open(p) as im:
            assert im.mode == "RGBA", f"Icon {fname} must have RGBA alpha transparency"
            assert im.size == (192, 192)

    paperdoll = CLIENT_DIR / "assets" / "ui" / "paperdoll_warrior.png"
    assert paperdoll.exists(), f"Missing paperdoll silhouette: {paperdoll}"
    assert paperdoll.stat().st_size > 10_000
    with Image.open(paperdoll) as pd:
        assert pd.size == (512, 768)


def test_pbr_texture_maps_complete():
    for prefix in ("tex_grass", "tex_cobble", "tex_roof", "tex_cliff", "tex_dirt", "tex_wood_bark", "tex_plaster"):
        for suffix in ("albedo", "normal", "roughness"):
            p = TEX_DIR / f"{prefix}_{suffix}.png"
            assert p.exists(), f"Missing PBR map: {p}"
            assert p.stat().st_size > 5_000, f"PBR map unexpectedly empty: {p}"


def test_aaa_shader_suite_present():
    spatial_shaders = [
        "terrain_pbr_splat.gdshader",
        "water_stream.gdshader",
        "grass_wind.gdshader",
        "foliage_wind.gdshader",
        "weapon_upgrade_aura.gdshader",
        "metin_magma_rock.gdshader",
        "slash_ribbon.gdshader",
    ]
    for sname in spatial_shaders:
        src = (SHADERS_DIR / sname).read_text(encoding="utf-8")
        assert "shader_type spatial;" in src, f"{sname} must declare shader_type spatial"

    orb_src = (SHADERS_DIR / "liquid_orb.gdshader").read_text(encoding="utf-8")
    assert "shader_type canvas_item;" in orb_src
    assert "uniform float fill_ratio" in orb_src


def test_aaa_modular_scripts_and_main_scene_configured():
    expected_scripts = [
        SRC_DIR / "world" / "ProceduralTerrain.gd",
        SRC_DIR / "world" / "OrientalArchitectureBuilder.gd",
        SRC_DIR / "world" / "OrientalFoliageBuilder.gd",
        SRC_DIR / "world" / "VillagePrototypeWorld.gd",
        SRC_DIR / "combat" / "CombatVFXBuilder.gd",
        SRC_DIR / "combat" / "MobModelBuilder.gd",
        SRC_DIR / "ui" / "MetinUITheme.gd",
        SRC_DIR / "ui" / "LiquidOrbWidget.gd",
        SRC_DIR / "ui" / "ItemTooltipUI.gd",
        SRC_DIR / "ui" / "MinimapWidgetUI.gd",
        SRC_DIR / "ui" / "CharacterStatusModalUI.gd",
        SRC_DIR / "ui" / "TargetFrameUI.gd",
        SRC_DIR / "ui" / "InventoryPanelUI.gd",
        SRC_DIR / "ui" / "BlacksmithModalUI.gd",
        SRC_DIR / "ui" / "MetinHUD.gd",
    ]
    for path in expected_scripts:
        assert path.exists(), f"Missing AAA script: {path}"
        assert path.stat().st_size > 500, f"Script unexpectedly small: {path}"

    project_cfg = (CLIENT_DIR / "project.godot").read_text(encoding="utf-8")
    assert 'run/main_scene="res://scenes/VerticalSlice.tscn"' in project_cfg
