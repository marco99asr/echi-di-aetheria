"""
Combat mathematical system implementing the exact formulas from docs/GDD.md.
"""
import random
from typing import Tuple, Dict, Any

class CombatSystem:
    @staticmethod
    def calculate_attack_power(base_atk: int, weapon_atk: int, stat_str: int, stat_dex: int) -> int:
        """Formula: BaseATK + WeaponATK + (STR * 2.2) + (DEX * 0.8)"""
        return int(base_atk + weapon_atk + (stat_str * 2.2) + (stat_dex * 0.8))

    @staticmethod
    def calculate_defense_power(base_def: int, armor_def: int, stat_con: int) -> int:
        """Formula: BaseDEF + ArmorDEF + (CON * 1.5)"""
        return int(base_def + armor_def + (stat_con * 1.5))

    @staticmethod
    def resolve_combat_hit(
        attacker_atk: int,
        defender_def: int,
        crit_rate_percent: float = 10.0,
        pierce_rate_percent: float = 5.0
    ) -> Tuple[int, bool, bool]:
        """
        Calculates damage, critical hit status, and piercing hit status.
        Returns: (damage, is_critical, is_piercing)
        """
        # Net damage after defense mitigation
        net_damage = attacker_atk - defender_def
        if net_damage < 1:
            net_damage = 1

        is_piercing = random.random() * 100.0 <= pierce_rate_percent
        is_critical = random.random() * 100.0 <= crit_rate_percent

        final_damage = net_damage

        # Piercing hit ignores defender defense entirely
        if is_piercing:
            final_damage = net_damage + defender_def

        # Critical hit doubles damage
        if is_critical:
            final_damage = int(final_damage * 2.0)

        # Variance factor (+- 5%)
        variance = random.uniform(0.95, 1.05)
        final_damage = max(1, int(final_damage * variance))

        return final_damage, is_critical, is_piercing

    @staticmethod
    def calculate_exp_required(level: int) -> int:
        """Formula: 50 * (L ^ 2.5) + (100 * L)"""
        return int(50 * (level ** 2.5) + (100 * level))

    @staticmethod
    def calculate_exp_reward(player_level: int, mob_level: int, mob_base_exp: int) -> int:
        """Scales EXP earned based on level difference."""
        level_diff = abs(player_level - mob_level)
        scale = max(0.1, 1.0 - (level_diff / 10.0))
        return max(1, int(mob_base_exp * scale))
