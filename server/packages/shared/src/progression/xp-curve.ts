import type { BalanceConfig, ClassDef, XpTableFile } from "../schemas/index.js";

export interface XpLevelRequirement {
  level: number;
  xpRequired: number;
  expectedMobXp: number;
  ttlMinutes: number;
  kpm: number;
}

export interface DerivedCombatStats {
  maxHp: number;
  maxMp: number;
  physAtk: number;
  magAtk: number;
  physDef: number;
  magDef: number;
  critChance: number;
  pierceChance: number;
}

export interface XpGainResult {
  newLevel: number;
  newXp: number;
  levelsGained: number;
  statPointsEarned: number;
  xpRequiredForNext: number;
}

/**
 * Generates the complete deterministic 1..149 XP requirement table from xp_table.json anchors.
 * Levels 1-50 are fast & fluid; levels 51-150 scale progressively deeper.
 */
export function buildXpTable(file: XpTableFile): XpLevelRequirement[] {
  const anchors = [...file.anchors].sort((a, b) => a.level - b.level);
  const maxRequiredLevel = file.maxLevel - 1;
  const rows: XpLevelRequirement[] = [];

  for (let lvl = 1; lvl <= maxRequiredLevel; lvl++) {
    let left = anchors[0]!;
    let right = anchors[anchors.length - 1]!;

    for (let i = 0; i < anchors.length - 1; i++) {
      const a = anchors[i]!;
      const b = anchors[i + 1]!;
      if (lvl >= a.level && lvl <= b.level) {
        left = a;
        right = b;
        break;
      }
    }

    const span = Math.max(1, right.level - left.level);
    const t = Math.max(0, Math.min(1, (lvl - left.level) / span));
    const ttlMinutes = left.ttlMinutes + (right.ttlMinutes - left.ttlMinutes) * t;
    const kpm = left.kpm + (right.kpm - left.kpm) * t;

    // Smoothly scaling mob XP baseline per level
    const expectedMobXp = Math.round(45 * Math.pow(lvl, 1.32));
    const xpRequired = Math.max(100, Math.round(ttlMinutes * kpm * expectedMobXp));

    rows.push({
      level: lvl,
      xpRequired,
      expectedMobXp,
      ttlMinutes: Math.round(ttlMinutes * 100) / 100,
      kpm: Math.round(kpm * 100) / 100,
    });
  }

  return rows;
}

export function getXpRequiredForLevel(table: XpLevelRequirement[], level: number): number {
  if (level < 1) return table[0]?.xpRequired ?? 500;
  const row = table[level - 1];
  return row ? row.xpRequired : 0;
}

export function getStatPointsForLevel(level: number, balance: BalanceConfig): number {
  const tiers = balance.progression.statPointsByTier;
  if (level <= 50) return tiers.lvl1to50;
  if (level <= 100) return tiers.lvl51to100;
  return tiers.lvl101to150;
}

export function applyXpGain(
  currentLevel: number,
  currentXp: number,
  xpGain: number,
  table: XpLevelRequirement[],
  balance: BalanceConfig
): XpGainResult {
  const maxLevel = balance.progression.maxLevel;
  let lvl = Math.max(1, Math.min(maxLevel, currentLevel));
  let xp = Math.max(0, currentXp) + Math.max(0, Math.floor(xpGain));
  let levelsGained = 0;
  let statPointsEarned = 0;

  while (lvl < maxLevel) {
    const req = getXpRequiredForLevel(table, lvl);
    if (req <= 0 || xp < req) {
      break;
    }
    xp -= req;
    lvl += 1;
    levelsGained += 1;
    statPointsEarned += getStatPointsForLevel(lvl, balance);
  }

  if (lvl >= maxLevel) {
    xp = 0;
  }

  return {
    newLevel: lvl,
    newXp: xp,
    levelsGained,
    statPointsEarned,
    xpRequiredForNext: lvl >= maxLevel ? 0 : getXpRequiredForLevel(table, lvl),
  };
}

export function computeDerivedCombatStats(
  classDef: ClassDef,
  level: number,
  vit: number,
  intel: number,
  str: number,
  dex: number
): DerivedCombatStats {
  const base = classDef.baseStats;
  const lvlBonus = Math.max(0, level - 1);

  return {
    maxHp: Math.round(base.baseHp + vit * 40 + lvlBonus * 35),
    maxMp: Math.round(base.baseMp + intel * 22 + lvlBonus * 14),
    physAtk: Math.round(24 + str * 2.4 + dex * 0.6 + lvlBonus * 2.2),
    magAtk: Math.round(20 + intel * 2.6 + lvlBonus * 2.0),
    physDef: Math.round(12 + vit * 1.4 + lvlBonus * 1.3),
    magDef: Math.round(10 + intel * 1.1 + vit * 0.5 + lvlBonus * 1.0),
    critChance: Math.min(0.65, 0.08 + dex * 0.0025),
    pierceChance: Math.min(0.5, 0.04 + str * 0.0015),
  };
}
