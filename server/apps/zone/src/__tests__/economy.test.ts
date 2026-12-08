import { describe, expect, it } from "vitest";
import { WorldSim } from "../world-sim.js";

describe("@aetheria/zone ground loot, authoritative Forge +0..+9 & Merchant (S08)", () => {
  it("enforces 45s loot ownership and allows pickup after expiry or by owner", () => {
    const sim = new WorldSim({ rng: () => 0.1 }); // guarantees drops roll
    const playerA = sim.addPlayer({
      entityId: "p_a",
      accountId: "acc_a",
      charId: "char_a",
      charName: "Kaelen",
      x: 0,
      z: 0,
    });
    const playerB = sim.addPlayer({
      entityId: "p_b",
      accountId: "acc_b",
      charId: "char_b",
      charName: "Lyra",
      x: 1,
      z: 0,
    });
    playerA.basePhysAtk = 500;

    const dog = sim.spawnMob("wild_dog", 1.5, 0);
    expect(dog).not.toBeNull();
    if (!dog) return;

    sim.performBasicAttack(playerA.entityId, dog.entityId);
    const events = sim.drainCombatEvents();
    const drops = events.filter((e) => e.t === "LOOT_SPAWNED");
    expect(drops.length).toBeGreaterThanOrEqual(2);

    const firstDrop = drops[0]!;
    const secondDrop = drops[1]!;

    // Player B cannot steal Player A's drop during 45s ownership
    const stealTry = sim.pickupLoot(playerB.entityId, firstDrop.dropId);
    expect(stealTry.ok).toBe(false);
    expect(stealTry.reason).toBe("LOOT_OWNED_BY_OTHER");

    // Player A picks up first drop immediately
    const ownerPickup = sim.pickupLoot(playerA.entityId, firstDrop.dropId);
    expect(ownerPickup.ok).toBe(true);

    // Advance 46 seconds -> ownership expires, Player B can now pick up second drop
    sim.economy.tickDrops(46);
    const latePickup = sim.pickupLoot(playerB.entityId, secondDrop.dropId);
    expect(latePickup.ok).toBe(true);
  });

  it("executes authoritative Forge +0..+9: success, destruction on fail, and Blessed Scroll protection", () => {
    // 1. Success (+0 -> +1)
    const simOk = new WorldSim({ rng: () => 0.1 });
    const p1 = simOk.addPlayer({
      entityId: "p_1",
      accountId: "acc_1",
      charId: "char_1",
      charName: "SmithTest",
      yang: 5000,
    });
    const sword = simOk.economy.giveItem(p1, "sword_recruit", 1, 0)!;
    const upg1 = simOk.upgradeItem(p1.entityId, sword.instanceId, false);
    expect(upg1.ok).toBe(true);
    expect(sword.upgradeLevel).toBe(1);
    expect(p1.yang).toBe(4800); // 200 Yang cost for +0->+1

    // 2. Failure on +6 -> +7 (rng = 0.99 > 0.45):
    const simFail = new WorldSim({ rng: () => 0.99 });
    const p2 = simFail.addPlayer({
      entityId: "p_2",
      accountId: "acc_2",
      charId: "char_2",
      charName: "RiskySmith",
      yang: 30000,
    });
    const bladeA = simFail.economy.giveItem(p2, "sword_broad", 1, 6)!;
    const bladeB = simFail.economy.giveItem(p2, "sword_broad", 1, 6)!;
    simFail.economy.giveItem(p2, "mat_white_pearl", 2, 0);
    simFail.economy.giveItem(p2, "scroll_blessed", 1, 0);

    // Without Blessed Scroll -> DESTROYED
    const failDestroy = simFail.upgradeItem(p2.entityId, bladeA.instanceId, false);
    expect(failDestroy.ok).toBe(true);
    expect(p2.inventory.has(bladeA.instanceId)).toBe(false);
    const evDestroy = simFail.drainCombatEvents().find((e) => e.t === "UPGRADE_RESULT");
    expect(evDestroy?.t === "UPGRADE_RESULT" && evDestroy.outcome).toBe("DESTROYED");

    // With Blessed Scroll -> survives and downgrades to +5
    const failProtected = simFail.upgradeItem(p2.entityId, bladeB.instanceId, true);
    expect(failProtected.ok).toBe(true);
    expect(p2.inventory.has(bladeB.instanceId)).toBe(true);
    expect(bladeB.upgradeLevel).toBe(5);
    expect(simFail.economy.countItemDef(p2, "scroll_blessed")).toBe(0);
    const evProtected = simFail.drainCombatEvents().find((e) => e.t === "UPGRADE_RESULT");
    expect(evProtected?.t === "UPGRADE_RESULT" && evProtected.outcome).toBe("DOWNGRADE");
  });

  it("enforces Merchant distance and pays sell_value * qty on valid sale", () => {
    const sim = new WorldSim({ rng: () => 0.5 });
    const p = sim.addPlayer({
      entityId: "p_1",
      accountId: "acc_1",
      charId: "char_1",
      charName: "MerchantUser",
      yang: 100,
      x: 40,
      z: 40,
    });
    const potions = sim.economy.giveItem(p, "potion_red_s", 5, 0)!;

    // Too far from merchant (-9.4, -4.6)
    const farRes = sim.sellItem(p.entityId, potions.instanceId, 2);
    expect(farRes.ok).toBe(false);
    expect(farRes.reason).toBe("MERCHANT_TOO_FAR");

    // Move next to merchant and sell 3 potions (sell_value = 15 each -> +45 Yang)
    p.x = -9.0;
    p.z = -4.5;
    const nearRes = sim.sellItem(p.entityId, potions.instanceId, 3);
    expect(nearRes.ok).toBe(true);
    expect(p.yang).toBe(145);
    expect(potions.qty).toBe(2);
    const soldEv = sim.drainCombatEvents().find((e) => e.t === "VENDOR_SOLD");
    expect(soldEv?.t === "VENDOR_SOLD" && soldEv.yangGained).toBe(45);
  });
});
