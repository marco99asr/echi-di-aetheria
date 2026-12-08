// ============================================================================
// 1. Ground Mounts (ADR-006: Strictly ground-only, zero flying) & Pet QoL
// ============================================================================
export interface MountDef {
  id: string;
  name: string;
  speedBonusPct: number; // e.g., 0.35 = +35%
  canFly: false;
}

export const LAUNCH_MOUNTS: readonly MountDef[] = [
  { id: "mount_warhorse", name: "Destriero da Guerra", speedBonusPct: 0.35, canFly: false },
  { id: "mount_snow_wolf", name: "Lupo delle Nevi", speedBonusPct: 0.45, canFly: false },
  { id: "mount_amber_tiger", name: "Tigre d'Ambra", speedBonusPct: 0.55, canFly: false },
] as const;

export interface CompanionState {
  activeMountId: string | null;
  activePetId: string | null;
}

export class MountAndPetManager {
  private readonly mountMap = new Map(LAUNCH_MOUNTS.map((m) => [m.id, m]));
  private readonly states = new Map<string, CompanionState>();

  getState(charId: string): CompanionState {
    let st = this.states.get(charId);
    if (!st) {
      st = { activeMountId: null, activePetId: null };
      this.states.set(charId, st);
    }
    return st;
  }

  summonMount(
    charId: string,
    mountId: string,
    inCombat: boolean
  ): { ok: boolean; reason?: string; speedMultiplier?: number } {
    if (inCombat) return { ok: false, reason: "CANNOT_MOUNT_IN_COMBAT" };
    const def = this.mountMap.get(mountId);
    if (!def) return { ok: false, reason: "UNKNOWN_MOUNT" };
    const st = this.getState(charId);
    st.activeMountId = def.id;
    return { ok: true, speedMultiplier: 1 + def.speedBonusPct };
  }

  dismount(charId: string): void {
    this.getState(charId).activeMountId = null;
  }

  getMoveSpeedMultiplier(charId: string): number {
    const mid = this.getState(charId).activeMountId;
    if (!mid) return 1.0;
    const def = this.mountMap.get(mid);
    return def ? 1 + def.speedBonusPct : 1.0;
  }

  summonLootPet(charId: string, petId: string): { ok: boolean; autoLootRadiusM: number } {
    this.getState(charId).activePetId = petId;
    return { ok: true, autoLootRadiusM: 12.0 };
  }

  getAutoLootRadiusM(charId: string): number {
    return this.getState(charId).activePetId ? 12.0 : 4.5;
  }
}

// ============================================================================
// 2. Quest Engine (KILL_MOB / DESTROY_MONOLITH / COLLECT_ITEM)
// ============================================================================
export interface QuestDef {
  id: string;
  title: string;
  minLevel: number;
  objectiveType: "KILL_MOB" | "DESTROY_MONOLITH" | "COLLECT_ITEM";
  targetId: string;
  requiredCount: number;
  rewardXp: number;
  rewardYang: number;
  rewardItemDefId?: string;
}

export interface PlayerQuestProgress {
  questId: string;
  progress: number;
  status: "ACTIVE" | "READY_TO_TURN_IN" | "COMPLETED";
}

export const STARTER_QUESTS: readonly QuestDef[] = [
  {
    id: "q_village_beasts",
    title: "Difesa del Villaggio dell'Alba",
    minLevel: 1,
    objectiveType: "KILL_MOB",
    targetId: "wild_dog",
    requiredCount: 5,
    rewardXp: 320,
    rewardYang: 450,
    rewardItemDefId: "potion_red_l",
  },
  {
    id: "q_shatter_monolith",
    title: "Distruggi il Monolito del Dolore",
    minLevel: 5,
    objectiveType: "DESTROY_MONOLITH",
    targetId: "metin_sorrow",
    requiredCount: 1,
    rewardXp: 900,
    rewardYang: 1200,
    rewardItemDefId: "scroll_blessed",
  },
] as const;

export class QuestEngine {
  private readonly defs = new Map<string, QuestDef>();
  private readonly progressByChar = new Map<string, Map<string, PlayerQuestProgress>>();

  constructor(defs: readonly QuestDef[] = STARTER_QUESTS) {
    for (const q of defs) this.defs.set(q.id, q);
  }

  private getCharMap(charId: string): Map<string, PlayerQuestProgress> {
    let m = this.progressByChar.get(charId);
    if (!m) {
      m = new Map();
      this.progressByChar.set(charId, m);
    }
    return m;
  }

  acceptQuest(charId: string, questId: string, playerLevel: number): { ok: boolean; reason?: string } {
    const def = this.defs.get(questId);
    if (!def) return { ok: false, reason: "QUEST_NOT_FOUND" };
    if (playerLevel < def.minLevel) return { ok: false, reason: "LEVEL_TOO_LOW" };
    const map = this.getCharMap(charId);
    if (map.has(questId)) return { ok: false, reason: "QUEST_ALREADY_ACCEPTED_OR_DONE" };

    map.set(questId, { questId, progress: 0, status: "ACTIVE" });
    return { ok: true };
  }

  getDefinitions(): readonly QuestDef[] {
    return Array.from(this.defs.values());
  }

  getProgressForChar(charId: string): PlayerQuestProgress[] {
    return Array.from(this.getCharMap(charId).values()).map((pq) => ({ ...pq }));
  }

  recordEvent(
    charId: string,
    objectiveType: QuestDef["objectiveType"],
    targetId: string,
    delta: number = 1
  ): PlayerQuestProgress[] {
    const map = this.getCharMap(charId);
    const updated: PlayerQuestProgress[] = [];

    for (const pq of map.values()) {
      if (pq.status !== "ACTIVE") continue;
      const def = this.defs.get(pq.questId);
      if (!def || def.objectiveType !== objectiveType || def.targetId !== targetId) continue;

      pq.progress = Math.min(def.requiredCount, pq.progress + delta);
      if (pq.progress >= def.requiredCount) {
        pq.status = "READY_TO_TURN_IN";
      }
      updated.push({ ...pq });
    }
    return updated;
  }

  turnInQuest(charId: string, questId: string): {
    ok: boolean;
    reason?: string;
    rewards?: { xp: number; yang: number; itemDefId?: string };
  } {
    const def = this.defs.get(questId);
    if (!def) return { ok: false, reason: "QUEST_NOT_FOUND" };
    const pq = this.getCharMap(charId).get(questId);
    if (!pq) return { ok: false, reason: "QUEST_NOT_ACTIVE" };
    if (pq.status === "COMPLETED") return { ok: false, reason: "QUEST_ALREADY_COMPLETED" };
    if (pq.status !== "READY_TO_TURN_IN") return { ok: false, reason: "QUEST_OBJECTIVES_INCOMPLETE" };

    pq.status = "COMPLETED";
    return {
      ok: true,
      rewards: {
        xp: def.rewardXp,
        yang: def.rewardYang,
        itemDefId: def.rewardItemDefId,
      },
    };
  }
}
