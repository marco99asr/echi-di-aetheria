import { describe, expect, it } from "vitest";
import { MAX_RAID_SIZE, RaidInstanceManager } from "../raid-sim.js";

describe("@aetheria/zone 12-Player Raid & Weekly Lockouts (S18)", () => {
  it("supports 12-player raids, tracks DPS/Heal, clears 3 bosses, and enforces weekly lockout", () => {
    const mgr = new RaidInstanceManager();
    const roster = Array.from({ length: MAX_RAID_SIZE }, (_, i) => `char_${i + 1}`);

    // 13 players rejected
    expect(mgr.createRaid([...roster, "char_13"]).reason).toBe("INVALID_RAID_SIZE");

    const r1 = mgr.createRaid(roster, "2026-W49");
    expect(r1.ok).toBe(true);
    const raidId = r1.raid!.raidId;

    mgr.recordContribution(raidId, "char_1", 125_000, 0);
    mgr.recordContribution(raidId, "char_2", 18_000, 95_000);

    const b1 = mgr.defeatBoss(raidId, "boss_gatekeeper");
    expect(b1.ok).toBe(true);
    expect(b1.rewardedCharIds).toHaveLength(12);
    expect(b1.tokensPerEligible).toBe(15);

    mgr.defeatBoss(raidId, "boss_archmage");
    const b3 = mgr.defeatBoss(raidId, "boss_eclipse_dragon");
    expect(b3.raidCleared).toBe(true);
    expect(r1.raid!.status).toBe("CLEARED");

    // Weekly lockout: char_1 re-runs boss_gatekeeper in same week with new player char_99 -> only char_99 gets loot!
    const r2 = mgr.createRaid(["char_1", "char_99"], "2026-W49");
    const rerun = mgr.defeatBoss(r2.raid!.raidId, "boss_gatekeeper");
    expect(rerun.rewardedCharIds).toEqual(["char_99"]);
  });
});
