import type { DailyOrderSnapshot } from "@aetheria/shared";
import type { MobDef } from "@aetheria/shared";
import type { ItemDef } from "@aetheria/shared";

// ============================================================================
// Ordini del Sistema (alone leveling): 3 missioni giornaliere deterministiche
// per data (stesso seed per tutti i giocatori), con streak consecutiva che
// aumenta la ricompensa Yang. Reset automatico al cambio giorno (UTC).
// ============================================================================

export const DAILY_ORDERS_PER_DAY = 3;
export const STREAK_YANG_BONUS_PER_DAY = 250;
export const MAX_TRACKED_STREAK = 30;

export type DailyObjectiveType = "KILL_MOB" | "DESTROY_MONOLITH" | "COLLECT_ITEM";

export interface DailyOrderDef {
  orderId: string;
  title: string;
  objectiveType: DailyObjectiveType;
  targetId: string;
  requiredCount: number;
  rewardXp: number;
  rewardYang: number;
}

export interface DailyCharState {
  dateKey: string;
  progress: Map<string, number>;
  claimed: Set<string>;
}

/** PRNG deterministico (mulberry32) seeded da una stringa. */
function seededRng(seedText: string): () => number {
  let h = 1779033703 ^ seedText.length;
  for (let i = 0; i < seedText.length; i++) {
    h = Math.imul(h ^ seedText.charCodeAt(i), 3432918353);
    h = (h << 13) | (h >>> 19);
  }
  let a = h >>> 0;
  return () => {
    a |= 0;
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function dateKeyUtc(nowMs: number = Date.now()): string {
  return new Date(nowMs).toISOString().slice(0, 10);
}

export class DailyOrderManager {
  private readonly defsByDay = new Map<string, DailyOrderDef[]>();
  private readonly stateByChar = new Map<string, DailyCharState>();
  /** charId -> { lastDay, streak } */
  private readonly streakByChar = new Map<string, { lastDay: string; streak: number }>();

  constructor(
    private readonly mobs: readonly MobDef[],
    private readonly items: readonly ItemDef[]
  ) { }

  private pickDistinct<T>(pool: readonly T[], count: number, rng: () => number): T[] {
    const copy = [...pool];
    const picked: T[] = [];
    while (copy.length > 0 && picked.length < count) {
      const idx = Math.floor(rng() * copy.length);
      picked.push(copy[idx]!);
      copy.splice(idx, 1);
    }
    return picked;
  }

  /** Genera (e memoizza) gli ordini deterministici di una data. */
  getOrdersForDay(dateKey: string): DailyOrderDef[] {
    let defs = this.defsByDay.get(dateKey);
    if (defs) return defs;

    const rng = seededRng(`aetheria-daily-${dateKey}`);
    const grindMobs = this.mobs.filter((m) => m.archetype === "mob" && m.level <= 20);
    const materials = this.items.filter((i) => i.type === "material");
    const monoliths = this.mobs.filter((m) => m.archetype === "metin_stone");

    defs = [];
    const mobPicks = this.pickDistinct(grindMobs, 2, rng);
    for (const mob of mobPicks) {
      const count = 3 + Math.floor(rng() * 6); // 3..8
      defs.push({
        orderId: `daily_${dateKey}_kill_${mob.id}`,
        title: `Ordine del Sistema: EPURGE ${mob.name}`,
        objectiveType: "KILL_MOB",
        targetId: mob.id,
        requiredCount: count,
        rewardXp: 200 + mob.level * 40,
        rewardYang: 300 + mob.level * 60,
      });
    }
    if (materials.length > 0) {
      const mat = materials[Math.floor(rng() * materials.length)]!;
      const count = 3 + Math.floor(rng() * 5); // 3..7
      defs.push({
        orderId: `daily_${dateKey}_collect_${mat.id}`,
        title: `Ordine del Sistema: RADUNA ${mat.name}`,
        objectiveType: "COLLECT_ITEM",
        targetId: mat.id,
        requiredCount: count,
        rewardXp: 250,
        rewardYang: 500,
      });
    }
    if (monoliths.length > 0 && defs.length < DAILY_ORDERS_PER_DAY) {
      const mono = monoliths[Math.floor(rng() * monoliths.length)]!;
      defs.push({
        orderId: `daily_${dateKey}_monolith_${mono.id}`,
        title: `Ordine del Sistema: SFORZA ${mono.name}`,
        objectiveType: "DESTROY_MONOLITH",
        targetId: mono.id,
        requiredCount: 1,
        rewardXp: 800,
        rewardYang: 1000,
      });
    }
    // Riempi fino a 3 se il pool era limitato
    while (defs.length < DAILY_ORDERS_PER_DAY && mobPicks.length > 0) {
      const mob = mobPicks[defs.length % mobPicks.length]!;
      defs.push({
        orderId: `daily_${dateKey}_fill_${defs.length}_${mob.id}`,
        title: `Ordine del Sistema: Caccia a ${mob.name}`,
        objectiveType: "KILL_MOB",
        targetId: mob.id,
        requiredCount: 4,
        rewardXp: 220,
        rewardYang: 320,
      });
    }

    this.defsByDay.set(dateKey, defs);
    return defs;
  }

  private charState(charId: string, dateKey: string): DailyCharState {
    let state = this.stateByChar.get(charId);
    if (!state || state.dateKey !== dateKey) {
      state = { dateKey, progress: new Map(), claimed: new Set() };
      this.stateByChar.set(charId, state);
    }
    return state;
  }

  /** Registra progresso (kill, raccolte, monoliti) sugli ordini attivi del giorno. */
  recordEvent(
    charId: string,
    objectiveType: DailyObjectiveType,
    targetId: string,
    delta: number = 1,
    nowMs: number = Date.now()
  ): void {
    const dateKey = dateKeyUtc(nowMs);
    const state = this.charState(charId, dateKey);
    for (const def of this.getOrdersForDay(dateKey)) {
      if (def.objectiveType !== objectiveType || def.targetId !== targetId) continue;
      if (state.claimed.has(def.orderId)) continue;
      const cur = state.progress.get(def.orderId) ?? 0;
      state.progress.set(def.orderId, Math.min(def.requiredCount, cur + delta));
    }
  }

  claim(charId: string, orderId: string, nowMs: number = Date.now()): {
    ok: boolean;
    reason?: string;
    rewards?: { xp: number; yang: number; streak: number };
  } {
    const dateKey = dateKeyUtc(nowMs);
    const state = this.charState(charId, dateKey);
    const def = this.getOrdersForDay(dateKey).find((d) => d.orderId === orderId);
    if (!def) return { ok: false, reason: "ORDER_NOT_FOUND" };
    if (state.claimed.has(orderId)) return { ok: false, reason: "ORDER_ALREADY_CLAIMED" };
    const progress = state.progress.get(orderId) ?? 0;
    if (progress < def.requiredCount) return { ok: false, reason: "ORDER_INCOMPLETE" };

    state.claimed.add(orderId);

    // Streak: consecutive claimed days
    const prev = this.streakByChar.get(charId);
    let streak = 1;
    if (prev) {
      const prevDate = new Date(`${prev.lastDay}T00:00:00Z`).getTime();
      const today = new Date(`${dateKey}T00:00:00Z`).getTime();
      const dayGap = Math.round((today - prevDate) / 86400000);
      if (dayGap === 1) {
        streak = Math.min(MAX_TRACKED_STREAK, prev.streak + 1);
      } else if (dayGap > 1) {
        streak = 1;
      } else {
        streak = prev.streak;
      }
    }
    this.streakByChar.set(charId, { lastDay: dateKey, streak });

    const streakBonus = Math.min(MAX_TRACKED_STREAK, streak - 1) * STREAK_YANG_BONUS_PER_DAY;
    return {
      ok: true,
      rewards: { xp: def.rewardXp, yang: def.rewardYang + streakBonus, streak },
    };
  }

  getStreak(charId: string): number {
    return this.streakByChar.get(charId)?.streak ?? 0;
  }

  snapshotFor(charId: string, nowMs: number = Date.now()): DailyOrderSnapshot[] {
    const dateKey = dateKeyUtc(nowMs);
    const state = this.charState(charId, dateKey);
    return this.getOrdersForDay(dateKey).map((def) => {
      const progress = state.progress.get(def.orderId) ?? 0;
      let status: DailyOrderSnapshot["status"] = "ACTIVE";
      if (state.claimed.has(def.orderId)) status = "CLAIMED";
      else if (progress >= def.requiredCount) status = "READY_TO_CLAIM";
      return {
        orderId: def.orderId,
        title: def.title,
        objectiveType: def.objectiveType,
        targetId: def.targetId,
        progress,
        requiredCount: def.requiredCount,
        status,
        rewardXp: def.rewardXp,
        rewardYang: def.rewardYang,
      };
    });
  }
}
