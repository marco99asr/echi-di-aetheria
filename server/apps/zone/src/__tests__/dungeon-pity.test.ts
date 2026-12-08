import { describe, expect, it } from "vitest";
import { loadAndValidateAllGameData } from "@aetheria/shared";
import { BossPhaseTracker, DungeonInstanceManager, PityLootRoller } from "../dungeon-sim.js";

describe("@aetheria/zone Dungeons, Boss Phases & Pity Loot (S11)", () => {
  it("guarantees rare drops via hard pity and resets pity counter after drop", () => {
    const data = loadAndValidateAllGameData();
    // Always returns 1.0 so natural/soft-pity roll never wins -> tests explicit hardPityKills cap!
    const roller = new PityLootRoller(data, () => 1.0);
    const charId = "char_pity_test";

    // In loot_tables.json, lt_monolith_sorrow has scroll_blessed with hardPityKills: 25
    let hardPityHitAt = -1;
    for (let kill = 1; kill <= 25; kill++) {
      const res = roller.rollTable("lt_monolith_sorrow", charId)!;
      const pityDrop = res.items.find((i) => i.itemDefId === "scroll_blessed" && i.wasHardPity);
      if (pityDrop) {
        hardPityHitAt = kill;
      }
    }

    expect(hardPityHitAt).toBe(25);
    expect(roller.getPityCount(charId, "monolith_sorrow_scroll")).toBe(0);
  });

  it("transitions Boss phases at 70% and 35% HP with enrage multipliers", () => {
    const tracker = new BossPhaseTracker("Drago Cremisi");
    expect(tracker.getPhase()).toBe("PHASE_1");
    expect(tracker.evaluateHpRatio(0.85)).toBeNull();

    const p2 = tracker.evaluateHpRatio(0.68);
    expect(p2?.to).toBe("PHASE_2");
    expect(p2?.atkMultiplier).toBe(1.15);

    const p3 = tracker.evaluateHpRatio(0.3);
    expect(p3?.to).toBe("PHASE_3_ENRAGE");
    expect(p3?.atkMultiplier).toBe(1.35);
    expect(p3?.speedMultiplier).toBe(1.25);
  });

  it("progresses through 3-floor dungeon instance and prevents double chest claim", () => {
    const data = loadAndValidateAllGameData();
    const roller = new PityLootRoller(data, () => 0.1);
    const mgr = new DungeonInstanceManager();
    const inst = mgr.createInstance({ memberCharIds: ["char_1", "char_2"] });

    // Floor 1: 4 guardians
    for (let i = 0; i < 3; i++) {
      expect(mgr.recordObjectiveKill(inst.instanceId).floorAdvanced).toBe(false);
    }
    expect(mgr.recordObjectiveKill(inst.instanceId)).toEqual({
      ok: true,
      floorAdvanced: true,
      completed: false,
      currentFloor: 2,
    });

    // Floor 2: Monolith -> advances to Floor 3
    expect(mgr.recordObjectiveKill(inst.instanceId).currentFloor).toBe(3);

    // Floor 3: Boss -> completes dungeon
    const finalKill = mgr.recordObjectiveKill(inst.instanceId);
    expect(finalKill.completed).toBe(true);
    expect(inst.status).toBe("COMPLETED");

    // Claim final chest once per member
    const claim1 = mgr.claimFinalChest(inst.instanceId, "char_1", roller);
    expect(claim1.ok).toBe(true);
    expect(claim1.loot?.items.length).toBeGreaterThanOrEqual(1);

    const dupClaim = mgr.claimFinalChest(inst.instanceId, "char_1", roller);
    expect(dupClaim.ok).toBe(false);
    expect(dupClaim.reason).toBe("CHEST_ALREADY_CLAIMED");
  });
});
