/**
 * Combat mathematics implementing the met1n2-inspired mechanics for Aetheria.
 */
export class CombatSystem {
  static calculateAttackPower(baseAtk, weaponAtk, statStr, statDex) {
    return Math.floor(baseAtk + weaponAtk + (statStr * 2.2) + (statDex * 0.8));
  }

  static calculateDefensePower(baseDef, armorDef, statCon) {
    return Math.floor(baseDef + armorDef + (statCon * 1.5));
  }

  static resolveCombatHit(attackerAtk, defenderDef, critRatePercent = 15.0, pierceRatePercent = 5.0) {
    const netDamage = Math.max(1, attackerAtk - defenderDef);
    const isCritical = (Math.random() * 100.0) <= critRatePercent;
    const isPierce = (Math.random() * 100.0) <= pierceRatePercent;

    let finalDamage = netDamage;

    // Piercing strike ignores defender defense
    if (isPierce) {
      finalDamage = netDamage + defenderDef;
    }

    // Critical strike doubles damage
    if (isCritical) {
      finalDamage = Math.floor(finalDamage * 2.0);
    }

    // +-5% variance
    const variance = 0.95 + (Math.random() * 0.10);
    finalDamage = Math.max(1, Math.floor(finalDamage * variance));

    return {
      damage: finalDamage,
      isCritical,
      isPierce
    };
  }

  static calculateExpRequired(level) {
    return Math.floor(50 * Math.pow(level, 2.5) + (100 * level));
  }

  static calculateExpReward(playerLevel, mobLevel, baseExp) {
    const levelDiff = Math.abs(playerLevel - mobLevel);
    const scale = Math.max(0.1, 1.0 - (levelDiff / 10.0));
    return Math.max(1, Math.floor(baseExp * scale));
  }
}
