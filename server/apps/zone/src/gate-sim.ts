import type { GateInstanceSnapshot, HunterRank } from "@aetheria/shared";

// ============================================================================
// Gate System (alone leveling): Fenditure istantanee di grado E→S.
// Il cacciatore entra in una Fenditura a tempo e deve abbattere un numero
// di nemici per chiudere il rango. Ricompense XP/Yang al completamento.
// ============================================================================

export interface GateDef {
  id: string;
  name: string;
  rank: HunterRank;
  minLevel: number;
  killTarget: number;
  durationSec: number;
  rewardXp: number;
  rewardYang: number;
}

export const GATE_DEFS: readonly GateDef[] = [
  {
    id: "gate_e_shattered_cave",
    name: "Fenditura di Grado E — Grotta Frantumata",
    rank: "E",
    minLevel: 5,
    killTarget: 8,
    durationSec: 600,
    rewardXp: 500,
    rewardYang: 700,
  },
  {
    id: "gate_d_ember_temple",
    name: "Fenditura di Grado D — Tempio di Brace",
    rank: "D",
    minLevel: 15,
    killTarget: 12,
    durationSec: 720,
    rewardXp: 1400,
    rewardYang: 1900,
  },
  {
    id: "gate_c_frost_keep",
    name: "Fenditura di Grado C — Bastione Glaciale",
    rank: "C",
    minLevel: 35,
    killTarget: 16,
    durationSec: 840,
    rewardXp: 3600,
    rewardYang: 4800,
  },
  {
    id: "gate_b_flame_citadel",
    name: "Fenditura di Grado B — Cittadella di Fiamme",
    rank: "B",
    minLevel: 60,
    killTarget: 20,
    durationSec: 960,
    rewardXp: 9000,
    rewardYang: 12000,
  },
  {
    id: "gate_a_shadow_city",
    name: "Fenditura di Grado A — Città delle Ombre",
    rank: "A",
    minLevel: 95,
    killTarget: 25,
    durationSec: 1080,
    rewardXp: 22000,
    rewardYang: 30000,
  },
  {
    id: "gate_s_jeju_island",
    name: "Fenditura di Grado S — Isola della Felicità",
    rank: "S",
    minLevel: 125,
    killTarget: 30,
    durationSec: 1200,
    rewardXp: 55000,
    rewardYang: 75000,
  },
] as const;

export type GateRunStatus = "ACTIVE" | "COMPLETED" | "FAILED" | "REWARDED";

export interface GateRun {
  gateId: string;
  charId: string;
  rank: HunterRank;
  killsDone: number;
  killTarget: number;
  remainingSeconds: number;
  status: GateRunStatus;
}

export class GateManager {
  private readonly defs = new Map<string, GateDef>();
  /** charId -> run attiva (una sola Fenditura per cacciatore) */
  private readonly activeByChar = new Map<string, GateRun>();
  private nextRunSeq = 1;

  constructor(defs: readonly GateDef[] = GATE_DEFS) {
    for (const def of defs) this.defs.set(def.id, def);
  }

  listDefs(): readonly GateDef[] {
    return Array.from(this.defs.values());
  }

  enterGate(charId: string, gateId: string, playerLevel: number): { ok: boolean; reason?: string; run?: GateRun } {
    const def = this.defs.get(gateId);
    if (!def) return { ok: false, reason: "GATE_NOT_FOUND" };
    if (this.activeByChar.has(charId)) return { ok: false, reason: "GATE_ALREADY_ACTIVE" };
    if (playerLevel < def.minLevel) return { ok: false, reason: "LEVEL_TOO_LOW" };

    const run: GateRun = {
      gateId: def.id,
      charId,
      rank: def.rank,
      killsDone: 0,
      killTarget: def.killTarget,
      remainingSeconds: def.durationSec,
      status: "ACTIVE",
    };
    this.activeByChar.set(charId, run);
    return { ok: true, run };
  }

  /** Ogni abbattimento del cacciatore progredisce la Fenditura attiva. */
  recordKill(charId: string): { ok: boolean; completed: boolean } {
    const run = this.activeByChar.get(charId);
    if (!run || run.status !== "ACTIVE") return { ok: false, completed: false };
    run.killsDone += 1;
    if (run.killsDone >= run.killTarget) {
      run.status = "COMPLETED";
      return { ok: true, completed: true };
    }
    return { ok: true, completed: false };
  }

  tick(dtSeconds: number): void {
    for (const run of this.activeByChar.values()) {
      if (run.status !== "ACTIVE") continue;
      run.remainingSeconds = Math.max(0, run.remainingSeconds - dtSeconds);
      if (run.remainingSeconds <= 0) {
        run.status = "FAILED";
      }
    }
  }

  claim(charId: string): { ok: boolean; reason?: string; rewards?: { xp: number; yang: number; rank: HunterRank } } {
    const run = this.activeByChar.get(charId);
    if (!run) return { ok: false, reason: "NO_ACTIVE_GATE" };
    if (run.status === "FAILED") {
      this.activeByChar.delete(charId);
      return { ok: false, reason: "GATE_FAILED_TIMEOUT" };
    }
    if (run.status !== "COMPLETED") return { ok: false, reason: "GATE_NOT_COMPLETED" };
    const def = this.defs.get(run.gateId);
    if (!def) return { ok: false, reason: "GATE_NOT_FOUND" };
    this.activeByChar.delete(charId);
    return {
      ok: true,
      rewards: { xp: def.rewardXp, yang: def.rewardYang, rank: def.rank },
    };
  }

  snapshotFor(charId: string): GateInstanceSnapshot | null {
    const run = this.activeByChar.get(charId);
    if (!run) return null;
    const def = this.defs.get(run.gateId);
    return {
      gateId: run.gateId,
      rank: run.rank,
      name: def?.name ?? run.gateId,
      status: run.status,
      killsRemaining: Math.max(0, run.killTarget - run.killsDone),
      remainingSeconds: Math.round(run.remainingSeconds),
    };
  }
}
