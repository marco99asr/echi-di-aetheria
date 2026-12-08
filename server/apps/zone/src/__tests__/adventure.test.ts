import { describe, expect, it } from "vitest";
import { WorldSim } from "../world-sim.js";

function makeSim() {
  const sim = new WorldSim({ rng: () => 0.1 });
  const player = sim.addPlayer({
    entityId: "p_adv",
    accountId: "acc_adv",
    charId: "char_adv",
    charName: "Avventuriero",
    x: 0,
    z: 0,
  });
  return { sim, player };
}

describe("ADVENTURE_ACTION live wiring (S13/S14 systems in play)", () => {
  it("STATUS returns the full data-driven quest catalog as AVAILABLE", () => {
    const { sim, player } = makeSim();
    const res = sim.handleAdventureAction(player.entityId, { action: "STATUS" });
    expect(res.ok).toBe(true);

    const state = sim.buildAdventureState(player);
    expect(state.quests.length).toBeGreaterThanOrEqual(6);
    expect(state.quests.every((q) => q.status === "AVAILABLE")).toBe(true);
    expect(state.mounts).toHaveLength(3);
    expect(state.activeMountId).toBeNull();
    expect(state.dungeon).toBeNull();
    expect(state.raid).toBeNull();
  });

  it("quest lifecycle: accept -> kill progress -> turn-in grants XP/Yang/item", () => {
    const { sim, player } = makeSim();
    player.basePhysAtk = 3000;

    const tooLow = sim.handleAdventureAction(player.entityId, {
      action: "QUEST_ACCEPT",
      questId: "q_shatter_monolith",
    });
    expect(tooLow.ok).toBe(false);
    expect(tooLow.reason).toBe("LEVEL_TOO_LOW");

    const accept = sim.handleAdventureAction(player.entityId, {
      action: "QUEST_ACCEPT",
      questId: "q_village_beasts",
    });
    expect(accept.ok).toBe(true);

    const yangBefore = player.yang;
    for (let i = 0; i < 5; i++) {
      // Tutti entro il raggio cleave (3.8m) del player in (0,0)
      const dog = sim.spawnMob("wild_dog", 1.4 + i * 0.3, 0);
      expect(dog).not.toBeNull();
      player.attackCdTimer = 0;
      sim.performBasicAttack(player.entityId, dog!.entityId);
    }

    const midState = sim.buildAdventureState(player);
    const beastQuest = midState.quests.find((q) => q.questId === "q_village_beasts")!;
    expect(beastQuest.progress).toBe(5);
    expect(beastQuest.status).toBe("READY_TO_TURN_IN");

    const turnIn = sim.handleAdventureAction(player.entityId, {
      action: "QUEST_TURN_IN",
      questId: "q_village_beasts",
    });
    expect(turnIn.ok).toBe(true);
    expect(player.yang).toBeGreaterThanOrEqual(yangBefore + 450);
    expect(sim.economy.countItemDef(player, "potion_red_l")).toBeGreaterThanOrEqual(1);

    const doneState = sim.buildAdventureState(player);
    expect(doneState.quests.find((q) => q.questId === "q_village_beasts")!.status).toBe(
      "COMPLETED"
    );

    const repeat = sim.handleAdventureAction(player.entityId, {
      action: "QUEST_TURN_IN",
      questId: "q_village_beasts",
    });
    expect(repeat.ok).toBe(false);
  });

  it("mounts: summon applies server-side speed, combat blocks mount, dismount restores", () => {
    const { sim, player } = makeSim();
    const baseSpeed = player.moveSpeed;

    const summon = sim.handleAdventureAction(player.entityId, {
      action: "MOUNT_SUMMON",
      mountId: "mount_warhorse",
    });
    expect(summon.ok).toBe(true);
    expect(player.moveSpeed).toBeCloseTo(baseSpeed * 1.35, 5);

    player.inCombatTimer = 2;
    sim.companions.dismount(player.charId);
    player.moveSpeed = baseSpeed;
    const inCombat = sim.handleAdventureAction(player.entityId, {
      action: "MOUNT_SUMMON",
      mountId: "mount_warhorse",
    });
    expect(inCombat.ok).toBe(false);
    expect(inCombat.reason).toBe("CANNOT_MOUNT_IN_COMBAT");
    player.inCombatTimer = 0;

    const dismount = sim.handleAdventureAction(player.entityId, {
      action: "MOUNT_DISMOUNT",
    });
    expect(dismount.ok).toBe(true);
    expect(player.moveSpeed).toBe(baseSpeed);
  });

  it("pet summon is reflected in ADVENTURE_STATE", () => {
    const { sim, player } = makeSim();
    const res = sim.handleAdventureAction(player.entityId, {
      action: "PET_SUMMON",
      petId: "pet_fox",
    });
    expect(res.ok).toBe(true);
    expect(sim.buildAdventureState(player).activePetId).toBe("pet_fox");
  });

  it("dungeon: create -> guard claim before completion -> clear 6 objectives -> claim chest", () => {
    const { sim, player } = makeSim();

    const create = sim.handleAdventureAction(player.entityId, { action: "DUNGEON_CREATE" });
    expect(create.ok).toBe(true);
    expect(player.activeDungeonId).not.toBeNull();

    const dup = sim.handleAdventureAction(player.entityId, { action: "DUNGEON_CREATE" });
    expect(dup.reason).toBe("DUNGEON_ALREADY_ACTIVE");

    const earlyClaim = sim.handleAdventureAction(player.entityId, { action: "DUNGEON_CLAIM" });
    expect(earlyClaim.ok).toBe(false);
    expect(earlyClaim.reason).toBe("DUNGEON_NOT_COMPLETED");

    // 4 objectives piano 1 + 1 piano 2 + 1 boss piano 3
    for (let i = 0; i < 6; i++) {
      sim.dungeons.recordObjectiveKill(player.activeDungeonId!);
    }
    const state = sim.buildAdventureState(player);
    expect(state.dungeon?.status).toBe("COMPLETED");
    expect(state.dungeon?.floors.every((f) => f.cleared)).toBe(true);

    const yangBefore = player.yang;
    const claim = sim.handleAdventureAction(player.entityId, { action: "DUNGEON_CLAIM" });
    expect(claim.ok).toBe(true);
    expect(player.yang).toBeGreaterThanOrEqual(yangBefore);

    const secondClaim = sim.handleAdventureAction(player.entityId, { action: "DUNGEON_CLAIM" });
    expect(secondClaim.reason).toBe("CHEST_ALREADY_CLAIMED");
  });

  it("raid: create -> defeat bosses -> weekly lockout prevents double defeat", () => {
    const { sim, player } = makeSim();

    const create = sim.handleAdventureAction(player.entityId, { action: "RAID_CREATE" });
    expect(create.ok).toBe(true);
    expect(player.activeRaidId).not.toBeNull();

    const first = sim.handleAdventureAction(player.entityId, {
      action: "RAID_DEFEAT",
      bossId: "boss_gatekeeper",
    });
    expect(first.ok).toBe(true);

    const dup = sim.handleAdventureAction(player.entityId, {
      action: "RAID_DEFEAT",
      bossId: "boss_gatekeeper",
    });
    expect(dup.reason).toBe("BOSS_ALREADY_DEFEATED");

    sim.handleAdventureAction(player.entityId, { action: "RAID_DEFEAT", bossId: "boss_archmage" });
    const last = sim.handleAdventureAction(player.entityId, {
      action: "RAID_DEFEAT",
      bossId: "boss_eclipse_dragon",
    });
    expect(last.ok).toBe(true);

    const state = sim.buildAdventureState(player);
    expect(state.raid?.status).toBe("CLEARED");
    expect(state.raid?.encounters.every((e) => e.defeated)).toBe(true);
  });

  it("dead players cannot perform adventure actions", () => {
    const { sim, player } = makeSim();
    player.isDead = true;
    const res = sim.handleAdventureAction(player.entityId, { action: "STATUS" });
    expect(res.ok).toBe(false);
    expect(res.reason).toBe("PLAYER_UNAVAILABLE");
  });

  it("BUGFIX: COLLECT_ITEM quests progress when loot with that item is picked up", () => {
    const sim = new WorldSim({ rng: () => 0.1 }); // guarantee drop rolls
    const player = sim.addPlayer({
      entityId: "p_col",
      accountId: "acc_col",
      charId: "char_col",
      charName: "Collezionista",
      x: 0,
      z: 0,
    });
    player.level = 5;
    player.basePhysAtk = 3000;

    const accept = sim.handleAdventureAction(player.entityId, {
      action: "QUEST_ACCEPT",
      questId: "q_wisp_dust",
    });
    expect(accept.ok).toBe(true);

    // lake_wisp droppa mat_wisp_dust (chance 0.35, rng 0.1 => sempre)
    const wisp = sim.spawnMob("lake_wisp", 1.5, 0);
    expect(wisp).not.toBeNull();
    player.attackCdTimer = 0;
    sim.performBasicAttack(player.entityId, wisp!.entityId);

    const lootEvents = sim
      .drainCombatEvents()
      .filter((e) => e.t === "LOOT_SPAWNED" && "itemDefId" in e && (e as { itemDefId?: string }).itemDefId === "mat_wisp_dust");
    expect(lootEvents.length).toBeGreaterThanOrEqual(1);

    const dropId = (lootEvents[0] as { dropId: string }).dropId;
    const pickup = sim.pickupLoot(player.entityId, dropId);
    expect(pickup.ok).toBe(true);

    const state = sim.buildAdventureState(player);
    const quest = state.quests.find((q) => q.questId === "q_wisp_dust")!;
    expect(quest.progress).toBeGreaterThanOrEqual(1);
  });
});
