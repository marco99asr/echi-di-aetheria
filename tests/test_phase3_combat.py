"""Contract, CombatManager interface, input priority, and FSM checks for Phase 3."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "game_client" / "src"


def test_phase3_files_exist():
    expected = [
        SRC_DIR / "player" / "PlayerAvatarBuilder.gd",
        SRC_DIR / "player" / "PlayerController3D.gd",
        SRC_DIR / "combat" / "FloatingDamageText.gd",
        SRC_DIR / "combat" / "LootDrop.gd",
        SRC_DIR / "combat" / "EnemyAI.gd",
        SRC_DIR / "combat" / "MetinStone.gd",
    ]
    for path in expected:
        assert path.exists(), f"Missing Phase 3 file: {path}"
        assert path.stat().st_size > 200, f"Phase 3 file unexpectedly empty: {path}"


def test_combat_manager_and_target_interface_synchronized():
    combat_src = (SRC_DIR / "autoload" / "CombatManager.gd").read_text(encoding="utf-8")
    assert "func resolve_melee_combo_hit(" in combat_src
    assert "3.4" in combat_src and "0.35" in combat_src

    for rel in (
        "player/PlayerController3D.gd",
        "combat/EnemyAI.gd",
        "combat/MetinStone.gd",
    ):
        src = (SRC_DIR / rel).read_text(encoding="utf-8")
        for symbol in (
            "var is_dead: bool",
            "func get_defense_stats() -> Dictionary",
            "func take_damage(",
            "func get_target_info() -> Dictionary",
        ):
            assert symbol in src, f"{rel} missing shared combat contract `{symbol}`"


def test_player_wasd_overrides_click_to_move_and_wires_4_skills():
    pc_src = (SRC_DIR / "player" / "PlayerController3D.gd").read_text(encoding="utf-8")
    assert "enum MoveMode { MANUAL_WASD, CLICK_TO_POINT, CHASE_TARGET }" in pc_src
    assert "func _cancel_auto_move()" in pc_src
    # Ensure manual WASD check executes before CLICK_TO_POINT and calls _cancel_auto_move()
    assert re.search(
        r"if\s+manual_dir\.length_squared\(\)\s*>\s*0\.01:[\s\S]{0,120}_cancel_auto_move\(\)",
        pc_src,
    ), "WASD input must immediately cancel Click-to-Move / Chase"

    for key in ("KEY_1", "KEY_2", "KEY_3", "KEY_4", "KEY_F1", "KEY_F2", "KEY_F3", "KEY_F4"):
        assert key in pc_src, f"PlayerController3D.gd missing keybinding {key}"
    assert "CombatManager.resolve_melee_combo_hit" in pc_src
    assert "CombatManager.try_cast_skill" in pc_src


def test_enemy_fsm_and_metin_wave_mechanics():
    enemy_src = (SRC_DIR / "combat" / "EnemyAI.gd").read_text(encoding="utf-8")
    for st in ("IDLE", "PATROL", "CHASE", "ATTACK", "KNOCKBACK", "RETURN", "DEAD"):
        assert st in enemy_src, f"EnemyAI.gd missing FSM state {st}"
    assert "func setup(" in enemy_src
    assert "CombatManager.roll_mob_loot" in enemy_src

    metin_src = (SRC_DIR / "combat" / "MetinStone.gd").read_text(encoding="utf-8")
    assert "func _check_wave_thresholds(" in metin_src
    assert "func _spawn_defender_wave(" in metin_src
    assert "func _respawn(" in metin_src
    assert "triggered_thresholds" in metin_src
