import { PROTOCOL_VERSION, type GateDefinition, type S2CZoneBreachStarted } from "@aetheria/shared";

// ============================================================================
// Red Gate (alone leveling): fenditure a stabilità countdown.
// Finché stabilityTimer > 0 il Gate è un portale inerte; a timer <= 0 scatta
// il ZONE_BREACH_STARTED (Dungeon Break) e il boss della Fenditura emerge.
// Alla morte del boss è garantita la prima Estrazione Ombra ("Sorge").
// ============================================================================

export const BREACH_RADIUS_M = 28;
export const BREACH_DURATION_SEC = 600;

export type RedGatePhase = "STABLE" | "BREACHED" | "BOSS_DEFEATED";

export interface RedGateState {
  def: GateDefinition;
  stabilityRemaining: number;
  phase: RedGatePhase;
  bossEntityId: string | null;
  breachEmittedAtMs: number;
}

export class RedGateManager {
  private readonly states = new Map<string, RedGateState>();

  constructor(gateDefs: readonly GateDefinition[]) {
    for (const def of gateDefs) {
      this.states.set(def.id, {
        def,
        stabilityRemaining: def.stabilityTimer,
        phase: "STABLE",
        bossEntityId: null,
        breachEmittedAtMs: 0,
      });
    }
  }

  statesForZone(zoneId: string): RedGateState[] {
    const result: RedGateState[] = [];
    for (const state of this.states.values()) {
      if (state.def.biomeTag === zoneId) result.push(state);
    }
    return result;
  }

  get(gateId: string): RedGateState | undefined {
    return this.states.get(gateId);
  }

  /**
   * Scalare la stabilità. Ritorna gli eventi di breach da emettere UNA volta
   * per Gate quando il timer scende a <= 0.
   */
  tick(dtSeconds: number): S2CZoneBreachStarted[] {
    const breaches: S2CZoneBreachStarted[] = [];
    for (const state of this.states.values()) {
      if (state.phase !== "STABLE") continue;
      state.stabilityRemaining = Math.max(0, state.stabilityRemaining - dtSeconds);
      if (state.stabilityRemaining <= 0) {
        state.phase = "BREACHED";
        state.breachEmittedAtMs = Date.now();
        breaches.push({
          v: PROTOCOL_VERSION,
          t: "ZONE_BREACH_STARTED",
          gateId: state.def.id,
          variant: state.def.variant,
          origin: [state.def.position[0], state.def.position[1], state.def.position[2]],
          radius: BREACH_RADIUS_M,
          durationSec: BREACH_DURATION_SEC,
        });
      }
    }
    return breaches;
  }

  markBossSpawned(gateId: string, bossEntityId: string): void {
    const state = this.states.get(gateId);
    if (state) state.bossEntityId = bossEntityId;
  }

  /** Chiamato alla morte del boss: consolida la fase e ritorna true la prima volta. */
  markBossDefeated(bossEntityId: string): { gateId: string; firstDefeat: boolean } | null {
    for (const state of this.states.values()) {
      if (state.bossEntityId !== bossEntityId) continue;
      const firstDefeat = state.phase === "BREACHED";
      if (firstDefeat) state.phase = "BOSS_DEFEATED";
      return { gateId: state.def.id, firstDefeat };
    }
    return null;
  }

  snapshotFor(zoneId: string): Array<Record<string, unknown>> {
    return this.statesForZone(zoneId).map((s) => ({
      id: s.def.id,
      rank: s.def.rank,
      variant: s.def.variant,
      seed: s.def.seed,
      stabilityTimer: Math.round(s.stabilityRemaining),
      biomeTag: s.def.biomeTag,
      position: s.def.position,
      phase: s.phase,
    }));
  }
}
