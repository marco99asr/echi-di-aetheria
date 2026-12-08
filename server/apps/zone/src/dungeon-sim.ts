import type { LootTableDef, ValidatedGameData } from "@aetheria/shared";

// ============================================================================
// 1. Pity Loot Roller (data-driven from loot_tables.json)
// ============================================================================
export interface PityRollOutput {
  yang: number;
  items: Array<{ itemDefId: string; qty: number; wasHardPity?: boolean }>;
}

export class PityLootRoller {
  private readonly tables = new Map<string, LootTableDef>();
  /** key: `${charId}:${pityKey}` -> consecutive misses */
  private readonly pityCounters = new Map<string, number>();

  constructor(
    gameData: ValidatedGameData,
    private readonly rng: () => number = Math.random
  ) {
    for (const tbl of gameData.lootTables.tables) {
      this.tables.set(tbl.id, tbl);
    }
  }

  getPityCount(charId: string, pityKey: string): number {
    return this.pityCounters.get(`${charId}:${pityKey}`) ?? 0;
  }

  rollTable(tableId: string, charId: string): PityRollOutput | null {
    const tbl = this.tables.get(tableId);
    if (!tbl) return null;

    const yangSpan = Math.max(0, tbl.yang.max - tbl.yang.min);
    const yang = tbl.yang.min + Math.floor(this.rng() * (yangSpan + 1));
    const items: Array<{ itemDefId: string; qty: number; wasHardPity?: boolean }> = [];

    // Guaranteed items
    for (const itemDefId of tbl.guaranteed) {
      items.push({ itemDefId, qty: 1 });
    }

    // Weighted loot groups
    for (const group of tbl.groups) {
      const totalWeight = group.entries.reduce((acc, e) => acc + e.weight, 0);
      for (let r = 0; r < group.rolls; r++) {
        if (this.rng() > group.chance || totalWeight <= 0) continue;
        let pick = this.rng() * totalWeight;
        for (const entry of group.entries) {
          pick -= entry.weight;
          if (pick <= 0) {
            const [minQ, maxQ] = entry.qty;
            const qty = minQ + Math.floor(this.rng() * (Math.max(0, maxQ - minQ) + 1));
            items.push({ itemDefId: entry.item, qty });
            break;
          }
        }
      }
    }

    // Rare entries with progressive pity & hard pity cap
    for (const rare of tbl.rare) {
      const key = `${charId}:${rare.pityKey}`;
      const misses = this.pityCounters.get(key) ?? 0;
      const effectiveChance = Math.min(1.0, rare.chance + misses * rare.pityStep);
      const hitHardPity =
        rare.hardPityKills !== undefined && misses + 1 >= rare.hardPityKills;

      if (hitHardPity || this.rng() < effectiveChance) {
        items.push({ itemDefId: rare.item, qty: 1, wasHardPity: hitHardPity });
        this.pityCounters.set(key, 0);
      } else {
        this.pityCounters.set(key, misses + 1);
      }
    }

    return { yang, items };
  }
}

// ============================================================================
// 2. Boss Phase Tracker (70% Phase 2, 35% Phase 3 Enrage)
// ============================================================================
export type BossPhase = "PHASE_1" | "PHASE_2" | "PHASE_3_ENRAGE";

export interface BossPhaseTransition {
  from: BossPhase;
  to: BossPhase;
  atkMultiplier: number;
  speedMultiplier: number;
  announcement: string;
}

export class BossPhaseTracker {
  private phase: BossPhase = "PHASE_1";

  constructor(readonly bossName: string) {}

  getPhase(): BossPhase {
    return this.phase;
  }

  getMultipliers(): { atkMultiplier: number; speedMultiplier: number } {
    if (this.phase === "PHASE_3_ENRAGE") {
      return { atkMultiplier: 1.35, speedMultiplier: 1.25 };
    }
    if (this.phase === "PHASE_2") {
      return { atkMultiplier: 1.15, speedMultiplier: 1.1 };
    }
    return { atkMultiplier: 1.0, speedMultiplier: 1.0 };
  }

  evaluateHpRatio(hpRatio: number): BossPhaseTransition | null {
    const prev = this.phase;
    let next: BossPhase = prev;

    if (hpRatio <= 0.35 && prev !== "PHASE_3_ENRAGE") {
      next = "PHASE_3_ENRAGE";
    } else if (hpRatio <= 0.7 && prev === "PHASE_1") {
      next = "PHASE_2";
    }

    if (next === prev) return null;
    this.phase = next;
    const mults = this.getMultipliers();
    return {
      from: prev,
      to: next,
      ...mults,
      announcement:
        next === "PHASE_3_ENRAGE"
          ? `${this.bossName} entra in FURIA D'ECLISSI (+35% ATK)!`
          : `${this.bossName} scatena la Fase 2!`,
    };
  }
}

// ============================================================================
// 3. Instanced Multi-Floor Dungeon Manager
// ============================================================================
export interface DungeonFloorState {
  floorNumber: number;
  title: string;
  objectivesRemaining: number;
  cleared: boolean;
}

export interface DungeonInstance {
  instanceId: string;
  dungeonDefId: string;
  name: string;
  memberCharIds: string[];
  currentFloor: number;
  status: "ACTIVE" | "COMPLETED" | "FAILED_TIMEOUT";
  remainingSeconds: number;
  floors: DungeonFloorState[];
  bossTracker: BossPhaseTracker;
  rewardChestClaimedBy: Set<string>;
}

export class DungeonInstanceManager {
  readonly instances = new Map<string, DungeonInstance>();
  private nextInstSeq = 1;

  createInstance(params: {
    dungeonDefId?: string;
    name?: string;
    memberCharIds: string[];
    timeLimitSec?: number;
  }): DungeonInstance {
    if (params.memberCharIds.length === 0) {
      throw new Error("EMPTY_DUNGEON_PARTY");
    }
    const instanceId = `dng_${this.nextInstSeq++}`;
    const name = params.name ?? "Torre delle Anime";
    const inst: DungeonInstance = {
      instanceId,
      dungeonDefId: params.dungeonDefId ?? "tower_of_souls",
      name,
      memberCharIds: [...params.memberCharIds],
      currentFloor: 1,
      status: "ACTIVE",
      remainingSeconds: params.timeLimitSec ?? 20 * 60,
      floors: [
        { floorNumber: 1, title: "Atrio dei Guardiani", objectivesRemaining: 4, cleared: false },
        { floorNumber: 2, title: "Santuario del Monolito", objectivesRemaining: 1, cleared: false },
        { floorNumber: 3, title: "Trono del Sovrano d'Eclissi", objectivesRemaining: 1, cleared: false },
      ],
      bossTracker: new BossPhaseTracker("Sovrano d'Eclissi"),
      rewardChestClaimedBy: new Set<string>(),
    };
    this.instances.set(instanceId, inst);
    return inst;
  }

  recordObjectiveKill(instanceId: string): {
    ok: boolean;
    floorAdvanced: boolean;
    completed: boolean;
    currentFloor: number;
  } {
    const inst = this.instances.get(instanceId);
    if (!inst || inst.status !== "ACTIVE") {
      return { ok: false, floorAdvanced: false, completed: false, currentFloor: inst?.currentFloor ?? 0 };
    }

    const floor = inst.floors[inst.currentFloor - 1];
    if (!floor || floor.cleared) {
      return { ok: false, floorAdvanced: false, completed: false, currentFloor: inst.currentFloor };
    }

    floor.objectivesRemaining = Math.max(0, floor.objectivesRemaining - 1);
    if (floor.objectivesRemaining > 0) {
      return { ok: true, floorAdvanced: false, completed: false, currentFloor: inst.currentFloor };
    }

    floor.cleared = true;
    if (inst.currentFloor >= inst.floors.length) {
      inst.status = "COMPLETED";
      return { ok: true, floorAdvanced: true, completed: true, currentFloor: inst.currentFloor };
    }

    inst.currentFloor += 1;
    return { ok: true, floorAdvanced: true, completed: false, currentFloor: inst.currentFloor };
  }

  claimFinalChest(
    instanceId: string,
    charId: string,
    roller: PityLootRoller,
    lootTableId: string = "lt_monolith_battle"
  ): { ok: boolean; reason?: string; loot?: PityRollOutput } {
    const inst = this.instances.get(instanceId);
    if (!inst) return { ok: false, reason: "INSTANCE_NOT_FOUND" };
    if (inst.status !== "COMPLETED") return { ok: false, reason: "DUNGEON_NOT_COMPLETED" };
    if (!inst.memberCharIds.includes(charId)) return { ok: false, reason: "NOT_A_MEMBER" };
    if (inst.rewardChestClaimedBy.has(charId)) return { ok: false, reason: "CHEST_ALREADY_CLAIMED" };

    const loot = roller.rollTable(lootTableId, charId);
    if (!loot) return { ok: false, reason: "LOOT_TABLE_NOT_FOUND" };
    inst.rewardChestClaimedBy.add(charId);
    return { ok: true, loot };
  }

  tick(dtSeconds: number): void {
    for (const inst of this.instances.values()) {
      if (inst.status !== "ACTIVE") continue;
      inst.remainingSeconds = Math.max(0, inst.remainingSeconds - dtSeconds);
      if (inst.remainingSeconds === 0) {
        inst.status = "FAILED_TIMEOUT";
      }
    }
  }
}
