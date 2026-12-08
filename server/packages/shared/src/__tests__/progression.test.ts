import { describe, expect, it } from "vitest";
import {
  applyXpGain,
  buildXpTable,
  computeDerivedCombatStats,
  getStatPointsForLevel,
  loadAndValidateAllGameData,
} from "../index.js";

describe("@aetheria/shared 1-150 progression curve & derived stats (S07)", () => {
  it("builds a strictly increasing 1..149 XP curve with fast 1-50 and deeper 51-150 pacing", () => {
    const data = loadAndValidateAllGameData();
    const table = buildXpTable(data.xpTable);

    expect(table).toHaveLength(149);
    expect(table[0]?.level).toBe(1);
    expect(table[148]?.level).toBe(149);

    for (let i = 1; i < table.length; i++) {
      expect(table[i]!.xpRequired).toBeGreaterThan(table[i - 1]!.xpRequired);
    }

    // Fast phase (lvl 1-50) TTL <= 22 min, deep endgame (lvl 149) TTL = 180 min
    expect(table[0]!.ttlMinutes).toBeCloseTo(2.0, 2);
    expect(table[49]!.ttlMinutes).toBeCloseTo(22.0, 2);
    expect(table[148]!.ttlMinutes).toBeCloseTo(180.0, 2);
  });

  it("awards 3/2/1 stat points by level tier and caps cleanly at level 150", () => {
    const data = loadAndValidateAllGameData();
    const table = buildXpTable(data.xpTable);

    expect(getStatPointsForLevel(2, data.balance)).toBe(3);
    expect(getStatPointsForLevel(50, data.balance)).toBe(3);
    expect(getStatPointsForLevel(51, data.balance)).toBe(2);
    expect(getStatPointsForLevel(100, data.balance)).toBe(2);
    expect(getStatPointsForLevel(101, data.balance)).toBe(1);
    expect(getStatPointsForLevel(150, data.balance)).toBe(1);

    // Level 1 -> Level 3 multi-level-up
    const req1 = table[0]!.xpRequired;
    const req2 = table[1]!.xpRequired;
    const res = applyXpGain(1, 0, req1 + req2 + 50, table, data.balance);
    expect(res.newLevel).toBe(3);
    expect(res.levelsGained).toBe(2);
    expect(res.statPointsEarned).toBe(6);
    expect(res.newXp).toBe(50);

    // Cap at 150
    const capRes = applyXpGain(149, 0, 999_999_999, table, data.balance);
    expect(capRes.newLevel).toBe(150);
    expect(capRes.newXp).toBe(0);
    expect(capRes.xpRequiredForNext).toBe(0);
  });

  it("recomputes derived combat stats when level or VIT/INT/STR/DEX increase", () => {
    const data = loadAndValidateAllGameData();
    const warrior = data.classes.classes.find((c) => c.id === "warrior")!;

    const baseStats = computeDerivedCombatStats(warrior, 1, 12, 5, 14, 7);
    const upgraded = computeDerivedCombatStats(warrior, 2, 15, 5, 19, 7);

    expect(upgraded.maxHp).toBeGreaterThan(baseStats.maxHp);
    expect(upgraded.physAtk).toBeGreaterThan(baseStats.physAtk);
    expect(upgraded.physDef).toBeGreaterThan(baseStats.physDef);
  });
});
