import { describe, expect, it } from "vitest";
import { createCacheAndBus, createLogger } from "@aetheria/shared";
import { WorldStateDirector } from "../world-state-director.js";

describe("@aetheria/services (World State Director & Rift Rush War S10)", () => {
  it("publishes World State Director evaluation heartbeats on the bus", async () => {
    const bus = createCacheAndBus();
    const logger = createLogger("services-test", "silent");
    const wsd = new WorldStateDirector(bus, logger, 60_000);

    const events: string[] = [];
    const unsubscribe = await bus.subscribe("wsd:events", (_ch, payload) => {
      events.push(payload);
    });

    const hb = await wsd.evaluateOnce();
    expect(hb.type).toBe("WSD_HEARTBEAT");
    expect(hb.cycle).toBe(1);
    expect(events).toHaveLength(1);

    await unsubscribe();
    await bus.close();
  });

  it("activates, stacks, and auto-expires dynamic world events from events.json", async () => {
    const bus = createCacheAndBus();
    const logger = createLogger("services-test", "silent");
    const wsd = new WorldStateDirector(bus, logger, 60_000);

    const publishedTypes: string[] = [];
    const unsubscribe = await bus.subscribe("wsd:events", (_ch, payload) => {
      const parsed = JSON.parse(payload) as { type: string };
      publishedTypes.push(parsed.type);
    });

    const t0 = 1_700_000_000_000;
    const r1 = await wsd.startEvent("evt_monolith_rain", t0); // 25 min, valley_serpents
    const r2 = await wsd.startEvent("evt_treasure_hour", t0); // 60 min, valley_serpents
    expect(r1.ok).toBe(true);
    expect(r2.ok).toBe(true);

    const mods = wsd.getEffectiveZoneModifiers("valley_serpents", "solaris", t0 + 1000);
    expect(mods["monolith_spawn_rate_mult"]).toBeCloseTo(2.0, 2);
    expect(mods["drop_rate_mult"]).toBeCloseTo(1.25, 2);
    expect(mods["yang_drop_mult"]).toBeCloseTo(1.5, 2);
    expect(mods["xp_mult"]).toBeCloseTo(1.25, 2);

    // Advance 30 minutes -> evt_monolith_rain expires, evt_treasure_hour stays active
    const hb = await wsd.evaluateOnce(t0 + 30 * 60_000);
    expect(hb.activeEventIds).toEqual(["evt_treasure_hour"]);
    expect(publishedTypes).toContain("WORLD_EVENT_STARTED");
    expect(publishedTypes).toContain("WORLD_EVENT_ENDED");

    await unsubscribe();
    await bus.close();
  });

  it("runs Rift Rush War (Corsa ai Bastioni) A->B->C breakthrough and grants winning kingdom buff", async () => {
    const bus = createCacheAndBus();
    const logger = createLogger("services-test", "silent");
    const wsd = new WorldStateDirector(bus, logger, 60_000);

    const t0 = 1_700_000_000_000;
    const camp = await wsd.riftWar.startCampaign({
      attackerKingdom: "solaris",
      defenderKingdom: "kharun",
      initialTickets: 150,
    });
    expect(camp.activeSectorIndex).toBe(0);

    // Out-of-order capture of Sector B must be blocked
    const lockedTry = await wsd.riftWar.progressObjective("solaris", "B1_RELAY", 100, t0);
    expect(lockedTry.ok).toBe(false);
    expect(lockedTry.reason).toBe("SECTOR_LOCKED");

    // Capture Sector A (A1_GATE + A2_BEACON) -> advances to Sector B & adds +50 tickets
    expect((await wsd.riftWar.progressObjective("solaris", "A1_GATE", 100, t0)).sectorAdvanced).toBe(false);
    const secA = await wsd.riftWar.progressObjective("solaris", "A2_BEACON", 100, t0);
    expect(secA.sectorAdvanced).toBe(true);
    expect(wsd.riftWar.getCampaign()?.activeSectorIndex).toBe(1);
    expect(wsd.riftWar.getCampaign()?.attackerTickets).toBe(200);

    // Capture Sector B -> advances to Sector C
    await wsd.riftWar.progressObjective("solaris", "B1_RELAY", 100, t0);
    await wsd.riftWar.progressObjective("solaris", "B2_ALTAR", 100, t0);
    expect(wsd.riftWar.getCampaign()?.activeSectorIndex).toBe(2);

    // Capture Sector C Core Crystal -> Attacker Victory + Solaris 6h realm buff
    const finalRes = await wsd.riftWar.progressObjective("solaris", "C1_CORE_CRYSTAL", 100, t0);
    expect(finalRes.ended).toBe(true);
    expect(wsd.riftWar.getCampaign()?.status).toBe("ATTACKER_VICTORY");
    expect(wsd.riftWar.getCampaign()?.winnerKingdom).toBe("solaris");

    // Solaris receives +15% XP / +10% Drop / +10% Yang; Kharun does not
    const solarisMods = wsd.getEffectiveZoneModifiers("village_solaris_1", "solaris", t0 + 1000);
    const kharunMods = wsd.getEffectiveZoneModifiers("village_kharun_1", "kharun", t0 + 1000);
    expect(solarisMods["xp_mult"]).toBeCloseTo(1.15, 2);
    expect(solarisMods["drop_rate_mult"]).toBeCloseTo(1.1, 2);
    expect(kharunMods["xp_mult"]).toBeUndefined();

    await bus.close();
  });

  it("awards Defender Victory when attacker tickets reach 0", async () => {
    const bus = createCacheAndBus();
    const logger = createLogger("services-test", "silent");
    const wsd = new WorldStateDirector(bus, logger, 60_000);

    await wsd.riftWar.startCampaign({
      attackerKingdom: "lunaris",
      defenderKingdom: "kharun",
      initialTickets: 10,
    });

    const res = await wsd.riftWar.consumeAttackerTickets(10);
    expect(res.ended).toBe(true);
    expect(wsd.riftWar.getCampaign()?.status).toBe("DEFENDER_VICTORY");
    expect(wsd.riftWar.getCampaign()?.winnerKingdom).toBe("kharun");

    await bus.close();
  });
});
