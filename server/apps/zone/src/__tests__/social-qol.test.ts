import { describe, expect, it } from "vitest";
import { MAX_CHAT_LENGTH } from "../social-sim.js";
import { WorldSim } from "../world-sim.js";

describe("@aetheria/zone Social & QoL (Chat, Party XP, Travel Stones, Auto-Loot) (S09)", () => {
  it("sanitizes chat, enforces 240-char cap, routes WHISPER/KINGDOM, and rate-limits spam", () => {
    const sim = new WorldSim();
    const pA = sim.addPlayer({
      entityId: "p_a",
      accountId: "acc_a",
      charId: "char_a",
      charName: "Kaelen",
      kingdom: "solaris",
    });
    const pB = sim.addPlayer({
      entityId: "p_b",
      accountId: "acc_b",
      charId: "char_b",
      charName: "Lyra",
      kingdom: "kharun",
    });

    // Control chars stripped + truncated to 240
    const longMsg = `\x07${"A".repeat(300)}\n`;
    const r1 = sim.social.processChat(pA, "KINGDOM", longMsg, sim.players, undefined, 1000);
    expect(r1.ok).toBe(true);
    expect(r1.message?.text).toHaveLength(MAX_CHAT_LENGTH);
    expect(r1.recipients).toEqual(["p_a"]); // pB is in kharun, not solaris

    // Whisper reaches sender and target only
    const w = sim.social.processChat(pA, "WHISPER", "Ciao Lyra!", sim.players, "Lyra", 1100);
    expect(w.ok).toBe(true);
    expect(w.recipients).toEqual(["p_a", "p_b"]);

    // Rate limit: 5 messages in <5s succeed, 6th rejected
    for (let i = 0; i < 3; i++) {
      expect(sim.social.processChat(pA, "ZONE", `msg ${i}`, sim.players, undefined, 1200 + i).ok).toBe(true);
    }
    const spam = sim.social.processChat(pA, "ZONE", "spam", sim.players, undefined, 1500);
    expect(spam.ok).toBe(false);
    expect(spam.reason).toBe("CHAT_RATE_LIMITED");
    expect(pB.charName).toBe("Lyra");
  });

  it("forms a party and shares XP with group bonus among nearby members", () => {
    const sim = new WorldSim({ rng: () => 0.9 });
    const pA = sim.addPlayer({
      entityId: "p_a",
      accountId: "acc_a",
      charId: "char_a",
      charName: "Kaelen",
      x: 0,
      z: 0,
    });
    const pB = sim.addPlayer({
      entityId: "p_b",
      accountId: "acc_b",
      charId: "char_b",
      charName: "Lyra",
      x: 6,
      z: 0,
    });
    pA.basePhysAtk = 500;

    const created = sim.social.createParty(pA.entityId, sim.players);
    expect(created.ok).toBe(true);
    const inv = sim.social.inviteToParty(pA.entityId, pB.entityId, sim.players);
    expect(inv.ok).toBe(true);
    const acc = sim.social.acceptInvite(pB.entityId, created.partyId!, sim.players);
    expect(acc.ok).toBe(true);

    // Kill wild_dog (exp_reward = 45). 2 nearby members -> +15% bonus = 51.75 / 2 = 26 XP each!
    const dog = sim.spawnMob("wild_dog", 1.5, 0)!;
    sim.performBasicAttack(pA.entityId, dog.entityId);

    expect(pA.xp).toBe(26);
    expect(pB.xp).toBe(26);
  });

  it("enforces Travel Stone out-of-combat check, cooldown, and Auto-Loot sweep", () => {
    const sim = new WorldSim({ zoneId: "village_solaris_1", rng: () => 0.1 });
    const p = sim.addPlayer({
      entityId: "p_a",
      accountId: "acc_a",
      charId: "char_a",
      charName: "Kaelen",
      x: 0,
      z: 0,
    });
    p.basePhysAtk = 500;

    // Kill mob -> enters combat (inCombatTimer = 5s) + spawns multiple ground drops
    const dog = sim.spawnMob("wild_dog", 1.5, 0)!;
    sim.performBasicAttack(p.entityId, dog.entityId);
    const dropsBefore = sim.economy.drops.size;
    expect(dropsBefore).toBeGreaterThanOrEqual(2);

    // Auto-loot picks up all owned drops within 4.5m in one call
    const auto = sim.autoLootNearby(p.entityId);
    expect(auto.ok).toBe(true);
    expect(auto.pickedCount).toBe(dropsBefore);
    expect(sim.economy.drops.size).toBe(0);

    // Teleport blocked while in combat
    const tpBlocked = sim.teleportToTravelStone(p.entityId, "ts_solaris_north_gate");
    expect(tpBlocked.ok).toBe(false);
    expect(tpBlocked.reason).toBe("IN_COMBAT");

    // Advance 5.5s out of combat -> teleport succeeds to (0, 0, -24)
    for (let i = 0; i < 110; i++) sim.step(0.05);
    const tpOk = sim.teleportToTravelStone(p.entityId, "ts_solaris_north_gate");
    expect(tpOk.ok).toBe(true);
    expect(p.z).toBe(-24);

    // Immediate second teleport rejected by cooldown
    const tpCd = sim.teleportToTravelStone(p.entityId, "ts_solaris_square");
    expect(tpCd.ok).toBe(false);
    expect(tpCd.reason).toBe("TELEPORT_ON_COOLDOWN");
  });
});
