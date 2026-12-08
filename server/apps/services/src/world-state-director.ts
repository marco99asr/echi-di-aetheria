import {
  loadAndValidateAllGameData,
  type AppLogger,
  type CacheAndBus,
  type ValidatedGameData,
  type WorldEventDef,
} from "@aetheria/shared";
import { RiftRushWarEngine, type KingdomId } from "./rift-rush-war.js";

export interface WorldStateHeartbeat {
  type: "WSD_HEARTBEAT";
  cycle: number;
  activeEventIds: string[];
  timestamp: string;
}

export interface ActiveWorldEvent {
  id: string;
  name: string;
  zones: string[];
  modifiers: Record<string, number>;
  startedAtMs: number;
  endsAtMs: number;
}

export class WorldStateDirector {
  private cycle = 0;
  private timer: NodeJS.Timeout | null = null;
  readonly eventDefs = new Map<string, WorldEventDef>();
  readonly activeEvents = new Map<string, ActiveWorldEvent>();
  readonly riftWar: RiftRushWarEngine;

  constructor(
    private readonly bus: CacheAndBus,
    private readonly logger: AppLogger,
    private readonly intervalMs: number = 60_000,
    gameData?: ValidatedGameData
  ) {
    const data = gameData ?? loadAndValidateAllGameData();
    for (const ev of data.events.events) {
      this.eventDefs.set(ev.id, ev);
    }
    this.riftWar = new RiftRushWarEngine(bus);
  }

  async startEvent(
    eventId: string,
    nowMs: number = Date.now()
  ): Promise<{ ok: boolean; reason?: string; event?: ActiveWorldEvent }> {
    const def = this.eventDefs.get(eventId);
    if (!def || !def.enabled) {
      return { ok: false, reason: "EVENT_NOT_FOUND_OR_DISABLED" };
    }
    if (this.activeEvents.has(eventId)) {
      return { ok: false, reason: "EVENT_ALREADY_ACTIVE" };
    }

    const active: ActiveWorldEvent = {
      id: def.id,
      name: def.name,
      zones: [...def.zones],
      modifiers: { ...def.modifiers },
      startedAtMs: nowMs,
      endsAtMs: nowMs + def.durationMinutes * 60_000,
    };
    this.activeEvents.set(eventId, active);

    await this.bus.publish(
      "wsd:events",
      JSON.stringify({
        type: "WORLD_EVENT_STARTED",
        event: active,
      })
    );
    return { ok: true, event: active };
  }

  async stopEvent(eventId: string): Promise<boolean> {
    const existing = this.activeEvents.get(eventId);
    if (!existing) return false;
    this.activeEvents.delete(eventId);

    await this.bus.publish(
      "wsd:events",
      JSON.stringify({
        type: "WORLD_EVENT_ENDED",
        eventId: existing.id,
        name: existing.name,
      })
    );
    return true;
  }

  getEffectiveZoneModifiers(
    zoneId: string,
    kingdom?: KingdomId,
    nowMs: number = Date.now()
  ): Record<string, number> {
    const merged: Record<string, number> = {};

    for (const ev of this.activeEvents.values()) {
      if (nowMs >= ev.endsAtMs) continue;
      if (!ev.zones.includes(zoneId)) continue;
      for (const [k, v] of Object.entries(ev.modifiers)) {
        merged[k] = (merged[k] ?? 1.0) * v;
      }
    }

    const winBuff = this.riftWar.getActiveKingdomBuff(nowMs);
    if (winBuff && kingdom && winBuff.kingdom === kingdom) {
      merged["xp_mult"] = (merged["xp_mult"] ?? 1.0) * winBuff.xpMult;
      merged["drop_rate_mult"] = (merged["drop_rate_mult"] ?? 1.0) * winBuff.dropMult;
      merged["yang_drop_mult"] = (merged["yang_drop_mult"] ?? 1.0) * winBuff.yangMult;
    }

    return merged;
  }

  async evaluateOnce(nowMs: number = Date.now()): Promise<WorldStateHeartbeat> {
    // Auto-expire completed world events
    for (const ev of Array.from(this.activeEvents.values())) {
      if (nowMs >= ev.endsAtMs) {
        await this.stopEvent(ev.id);
      }
    }

    this.cycle += 1;
    const event: WorldStateHeartbeat = {
      type: "WSD_HEARTBEAT",
      cycle: this.cycle,
      activeEventIds: Array.from(this.activeEvents.keys()),
      timestamp: new Date(nowMs).toISOString(),
    };
    await this.bus.publish("wsd:events", JSON.stringify(event));
    this.logger.debug(
      { cycle: this.cycle, activeEvents: event.activeEventIds.length },
      "WSD evaluation cycle published"
    );
    return event;
  }

  start(): void {
    if (this.timer) return;
    this.timer = setInterval(() => {
      void this.evaluateOnce();
    }, this.intervalMs);
  }

  stop(): void {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
  }
}
