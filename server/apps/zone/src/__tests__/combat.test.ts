import { describe, expect, it } from "vitest";
import { WorldSim } from "../world-sim.js";

describe("@aetheria/zone authoritative combat, Mob FSM & Monolith waves (S06)", () => {
  it("executes 4-hit Cleave combo and applies 3.4m knockback + stagger on the 4th finisher", () => {
    const sim = new WorldSim({ rng: () => 0.9 }); // deterministic non-crit/non-pierce
    const player = sim.addPlayer({
      entityId: "p_1",
      accountId: "acc_1",
      charId: "char_1",
      charName: "Kaelen",
      classId: "warrior",
      x: 0,
      z: 0,
    });
    const mob = sim.spawnMob("orc_raider", 2.0, 0);
    expect(mob).not.toBeNull();
    if (!mob) return;

    const initialX = mob.x;

    // Perform 4 combo hits advancing simulation time between attacks
    for (let step = 1; step <= 4; step++) {
      const res = sim.performBasicAttack(player.entityId, mob.entityId);
      expect(res.ok).toBe(true);
      const events = sim.drainCombatEvents();
      const hitEv = events.find(
        (e) => e.t === "COMBAT_EVENT" && e.attackerId === player.entityId
      );
      expect(hitEv?.t).toBe("COMBAT_EVENT");
      if (hitEv && hitEv.t === "COMBAT_EVENT") {
        expect(hitEv.comboStep).toBe(step);
        expect(hitEv.knockbackApplied).toBe(step === 4);
      }
      // Advance 0.4s so attackCdTimer (0.35s) clears
      for (let t = 0; t < 8; t++) sim.step(0.05);
      // Keep mob in melee range before hit 4
      if (step < 4) {
        mob.x = 2.0;
        mob.z = 0;
      }
    }

    // 4th hit pushed mob ~3.4m away from player (plus 0.4s stagger kept it from walking back immediately)
    expect(mob.x).toBeGreaterThan(initialX + 2.5);
  });

  it("casts active class skills (slot 1 multi-hit & slot 3 self-buff) with MP cost and cooldown", () => {
    const sim = new WorldSim({ rng: () => 0.9 });
    const player = sim.addPlayer({
      entityId: "p_1",
      accountId: "acc_1",
      charId: "char_1",
      charName: "Kaelen",
      classId: "warrior",
      mp: 220,
      x: 0,
      z: 0,
    });
    const mob = sim.spawnMob("orc_raider", 2.2, 0);
    expect(mob).not.toBeNull();
    if (!mob) return;

    // 1. Cast slot 3 (Aura della Spada - self buff: +45 phys_atk_flat, cost 80 MP)
    const buffRes = sim.castSkillSlot(player.entityId, 3);
    expect(buffRes.ok).toBe(true);
    expect(player.mp).toBe(140);
    expect(player.activeBuffs.has("warrior_sword_aura")).toBe(true);
    const buffEvents = sim.drainCombatEvents();
    expect(buffEvents.some((e) => e.t === "BUFF_APPLIED" && e.skillId === "warrior_sword_aura")).toBe(
      true
    );

    // 2. Cast slot 1 (Taglio a Tre Vie - 3 hits, cost 40 MP)
    const skRes = sim.castSkillSlot(player.entityId, 1, mob.entityId);
    expect(skRes.ok).toBe(true);
    expect(player.mp).toBe(100);
    const skEvents = sim.drainCombatEvents().filter((e) => e.t === "COMBAT_EVENT");
    expect(skEvents).toHaveLength(3);

    // 3. Re-casting slot 1 immediately fails with SKILL_ON_COOLDOWN
    const cdRes = sim.castSkillSlot(player.entityId, 1, mob.entityId);
    expect(cdRes.ok).toBe(false);
    expect(cdRes.reason).toBe("SKILL_ON_COOLDOWN");
  });

  it("triggers Monolith guardian waves at 75%/50%/25% HP and awards XP & Yang on kill", () => {
    const sim = new WorldSim({ rng: () => 0.9 });
    const player = sim.addPlayer({
      entityId: "p_1",
      accountId: "acc_1",
      charId: "char_1",
      charName: "Kaelen",
      classId: "warrior",
      x: 0,
      z: 0,
    });
    // Boost attack so we cross all monolith thresholds cleanly in a few swings
    player.basePhysAtk = 1800;

    const monolith = sim.spawnMob("metin_sorrow", 2.0, 0);
    expect(monolith).not.toBeNull();
    if (!monolith) return;
    expect(monolith.name).toBe("Monolito del Dolore");
    expect(monolith.isMonolith).toBe(true);

    const seenThresholds: number[] = [];
    let diedEventSeen = false;

    for (let i = 0; i < 12; i++) {
      sim.performBasicAttack(player.entityId, monolith.entityId);
      const events = sim.drainCombatEvents();
      for (const ev of events) {
        if (ev.t === "MONOLITH_WAVE") {
          seenThresholds.push(ev.threshold);
          expect(ev.monolithName).toBe("Monolito del Dolore");
          expect(ev.spawnedIds.length).toBe(4);
        }
        if (ev.t === "ENTITY_DIED" && ev.entityId === monolith.entityId) {
          diedEventSeen = true;
          expect(ev.xpReward).toBe(650);
          expect(ev.yangReward).toBeGreaterThanOrEqual(400);
        }
      }
      for (let t = 0; t < 8; t++) sim.step(0.05);
      if (diedEventSeen) break;
    }

    expect(seenThresholds).toEqual([0.75, 0.5, 0.25]);
    expect(diedEventSeen).toBe(true);
    expect(player.level).toBeGreaterThanOrEqual(2);
    expect(player.statPoints).toBeGreaterThanOrEqual(3);
    expect(player.yang).toBeGreaterThan(500);

    // Allocate 3 stat points into STR and verify derived physAtk rises & overspend fails
    const atkBefore = player.basePhysAtk;
    const allocOk = sim.allocateStat(player.entityId, "str", 3);
    expect(allocOk.ok).toBe(true);
    expect(player.basePhysAtk).toBeGreaterThan(atkBefore);
    const statEv = sim.drainCombatEvents().find((e) => e.t === "STATS_UPDATED");
    expect(statEv?.t).toBe("STATS_UPDATED");

    const allocFail = sim.allocateStat(player.entityId, "str", 99);
    expect(allocFail.ok).toBe(false);
    expect(allocFail.reason).toBe("INSUFFICIENT_STAT_POINTS");
  });
});
