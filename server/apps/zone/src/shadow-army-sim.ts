import type { HunterRank, ShadowSoldierSnapshot } from "@aetheria/shared";

// ============================================================================
// Shadow Army (alone leveling): "ARISE" — estrazione di soldati d'ombra da
// élite, boss e Monoliti. Prima estrazione di ogni sorgente garantita (pity),
// le successive seguono la chance per archetype. Bonus di combattimento per
// fino a MAX_ACTIVE_SHADOWS unità attive.
// ============================================================================

export const RANK_THRESHOLDS: ReadonlyArray<{ maxLevel: number; rank: HunterRank }> = [
  { maxLevel: 10, rank: "E" },
  { maxLevel: 25, rank: "D" },
  { maxLevel: 50, rank: "C" },
  { maxLevel: 85, rank: "B" },
  { maxLevel: 120, rank: "A" },
  { maxLevel: 150, rank: "S" },
];

/** Chance di estrazione per archetype (la prima volta è sempre garantita). */
export const SHADOW_EXTRACT_CHANCE: Readonly<Record<string, number>> = {
  elite: 0.35,
  boss: 0.6,
  world_boss: 1.0,
  metin_stone: 1.0,
};

export const MAX_ACTIVE_SHADOWS = 3;

const RANK_ATK_BONUS: Readonly<Record<HunterRank, number>> = {
  E: 8,
  D: 16,
  C: 30,
  B: 55,
  A: 95,
  S: 160,
};

const RANK_DEF_BONUS: Readonly<Record<HunterRank, number>> = {
  E: 4,
  D: 8,
  C: 15,
  B: 28,
  A: 48,
  S: 80,
};

export interface ShadowSoldier {
  shadowId: string;
  name: string;
  rank: HunterRank;
  sourceMobId: string;
  active: boolean;
  extractedAtMs: number;
}

export function rankForLevel(level: number): HunterRank {
  for (const threshold of RANK_THRESHOLDS) {
    if (level <= threshold.maxLevel) return threshold.rank;
  }
  return "S";
}

export class ShadowArmyManager {
  private readonly rosterByChar = new Map<string, ShadowSoldier[]>();
  /** charId -> sorgenti già estratte (primo drop garantito) */
  private readonly seenSources = new Map<string, Set<string>>();
  private nextSeq = 1;

  rankForLevel(level: number): HunterRank {
    return rankForLevel(level);
  }

  private roster(charId: string): ShadowSoldier[] {
    let list = this.rosterByChar.get(charId);
    if (!list) {
      list = [];
      this.rosterByChar.set(charId, list);
    }
    return list;
  }

  /** Tenta l'estrazione ("Sorge!") dopo la morte di un'entità estraibile. */  tryExtract(
    charId: string,
    sourceMobId: string,
    sourceName: string,
    archetype: string,
    sourceLevel: number,
    rng: () => number = Math.random
  ): { ok: boolean; reason?: string; shadow?: ShadowSoldier } {
    const chance = SHADOW_EXTRACT_CHANCE[archetype];
    if (chance === undefined) {
      return { ok: false, reason: "NOT_EXTRACTABLE" };
    }
    let seen = this.seenSources.get(charId);
    if (!seen) {
      seen = new Set();
      this.seenSources.set(charId, seen);
    }
    const firstTime = !seen.has(sourceMobId);
    if (!firstTime && rng() > chance) {
      return { ok: false, reason: "EXTRACT_FAILED" };
    }
    seen.add(sourceMobId);

    const shadow: ShadowSoldier = {
      shadowId: `shadow_${this.nextSeq++}`,
      name: `Ombra di ${sourceName}`,
      rank: rankForLevel(sourceLevel),
      sourceMobId,
      active: this.roster(charId).filter((s) => s.active).length < MAX_ACTIVE_SHADOWS,
      extractedAtMs: Date.now(),
    };
    this.roster(charId).push(shadow);
    return { ok: true, shadow };
  }

  toggleActive(charId: string, shadowId: string): { ok: boolean; reason?: string } {
    const list = this.roster(charId);
    const shadow = list.find((s) => s.shadowId === shadowId);
    if (!shadow) return { ok: false, reason: "SHADOW_NOT_FOUND" };
    if (!shadow.active && list.filter((s) => s.active).length >= MAX_ACTIVE_SHADOWS) {
      return { ok: false, reason: "MAX_ACTIVE_SHADOWS_REACHED" };
    }
    shadow.active = !shadow.active;
    return { ok: true };
  }

  /** Bonus di combattimento aggregato (applicato in getEffectivePhysAtk/Def). */
  getCombatBonuses(charId: string): { physAtkFlat: number; physDefFlat: number } {
    let physAtkFlat = 0;
    let physDefFlat = 0;
    for (const shadow of this.roster(charId)) {
      if (!shadow.active) continue;
      physAtkFlat += RANK_ATK_BONUS[shadow.rank];
      physDefFlat += RANK_DEF_BONUS[shadow.rank];
    }
    return { physAtkFlat, physDefFlat };
  }

  listFor(charId: string): ShadowSoldierSnapshot[] {
    return this.roster(charId).map((s) => ({
      shadowId: s.shadowId,
      name: s.name,
      rank: s.rank,
      sourceMobId: s.sourceMobId,
      active: s.active,
      physAtkBonus: RANK_ATK_BONUS[s.rank],
      physDefBonus: RANK_DEF_BONUS[s.rank],
    }));
  }
}
