"""
Unit tests for the Metin Clone combat calculation system.
Validates math formulas against docs/GDD.md.
"""
import pytest
from game_server.combat import CombatSystem

def test_attack_calculation():
    # Base: 20, Weapon: 85 (Full Moon), STR: 15, DEX: 10
    # Expected: 20 + 85 + (15 * 2.2) + (10 * 0.8) = 105 + 33 + 8 = 146
    atk = CombatSystem.calculate_attack_power(base_atk=20, weapon_atk=85, stat_str=15, stat_dex=10)
    assert atk == 146

def test_defense_calculation():
    # Base: 10, Armor: 10, CON: 15
    # Expected: 10 + 10 + (15 * 1.5) = 20 + 22.5 = 42
    defense = CombatSystem.calculate_defense_power(base_def=10, armor_def=10, stat_con=15)
    assert defense == 42

def test_normal_hit_resolution():
    atk = 100
    defender_def = 40
    # Expected net damage: 60 (+- variance)
    dmg, is_crit, is_pierce = CombatSystem.resolve_combat_hit(atk, defender_def, crit_rate_percent=0.0, pierce_rate_percent=0.0)
    assert 55 <= dmg <= 65
    assert not is_crit
    assert not is_pierce

def test_critical_hit_doubles_damage():
    atk = 100
    defender_def = 40
    # 100% crit chance -> 60 * 2 = 120 (+- variance)
    dmg, is_crit, is_pierce = CombatSystem.resolve_combat_hit(atk, defender_def, crit_rate_percent=100.0, pierce_rate_percent=0.0)
    assert 110 <= dmg <= 130
    assert is_crit
    assert not is_pierce

def test_piercing_hit_ignores_defense():
    atk = 100
    defender_def = 40
    # 100% pierce chance -> ignores 40 defense -> damage ~ 100 (+- variance)
    dmg, is_crit, is_pierce = CombatSystem.resolve_combat_hit(atk, defender_def, crit_rate_percent=0.0, pierce_rate_percent=100.0)
    assert 90 <= dmg <= 110
    assert not is_crit
    assert is_pierce

def test_exp_scaling():
    # Same level: 100% reward
    reward_same = CombatSystem.calculate_exp_reward(player_level=5, mob_level=5, mob_base_exp=100)
    assert reward_same == 100

    # Mob 5 levels lower: 50% reward
    reward_lower = CombatSystem.calculate_exp_reward(player_level=6, mob_level=1, mob_base_exp=100)
    assert reward_lower == 50
