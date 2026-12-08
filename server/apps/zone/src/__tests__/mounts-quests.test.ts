import { describe, expect, it } from "vitest";
import { LAUNCH_MOUNTS, MountAndPetManager, QuestEngine } from "../mounts-quests-sim.js";

describe("@aetheria/zone Ground Mounts, Pet QoL & Quest Engine (S14)", () => {
  it("enforces ground-only mounts, out-of-combat summon, and Pet Auto-Loot radius boost", () => {
    const mgr = new MountAndPetManager();
    for (const m of LAUNCH_MOUNTS) {
      expect(m.canFly).toBe(false);
    }

    expect(mgr.summonMount("char_1", "mount_amber_tiger", true).ok).toBe(false);
    const ok = mgr.summonMount("char_1", "mount_amber_tiger", false);
    expect(ok.ok).toBe(true);
    expect(mgr.getMoveSpeedMultiplier("char_1")).toBeCloseTo(1.55, 2);

    mgr.dismount("char_1");
    expect(mgr.getMoveSpeedMultiplier("char_1")).toBe(1.0);

    // Pet companion expands Auto-Loot radius 4.5m -> 12.0m
    expect(mgr.getAutoLootRadiusM("char_1")).toBe(4.5);
    mgr.summonLootPet("char_1", "pet_fox_spirit");
    expect(mgr.getAutoLootRadiusM("char_1")).toBe(12.0);
  });

  it("tracks quest objectives, grants rewards on turn-in, and prevents double turn-in", () => {
    const qe = new QuestEngine();

    // Level 1 cannot accept level 5 Monolith quest
    expect(qe.acceptQuest("char_1", "q_shatter_monolith", 1).reason).toBe("LEVEL_TOO_LOW");

    // Accept level 1 beast hunt quest
    expect(qe.acceptQuest("char_1", "q_village_beasts", 1).ok).toBe(true);
    expect(qe.turnInQuest("char_1", "q_village_beasts").reason).toBe("QUEST_OBJECTIVES_INCOMPLETE");

    // Kill 5 wild_dog
    const upd = qe.recordEvent("char_1", "KILL_MOB", "wild_dog", 5);
    expect(upd[0]?.status).toBe("READY_TO_TURN_IN");

    const turnIn = qe.turnInQuest("char_1", "q_village_beasts");
    expect(turnIn.ok).toBe(true);
    expect(turnIn.rewards?.xp).toBe(320);
    expect(turnIn.rewards?.yang).toBe(450);

    // Double turn-in blocked
    const dup = qe.turnInQuest("char_1", "q_village_beasts");
    expect(dup.ok).toBe(false);
    expect(dup.reason).toBe("QUEST_ALREADY_COMPLETED");
  });
});
