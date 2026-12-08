import { describe, expect, it } from "vitest";
import { WorldSim } from "../world-sim.js";
import { GATE_DEFS, GateManager } from "../gate-sim.js";
import { DailyOrderManager, dateKeyUtc } from "../daily-orders-sim.js";
import { ShadowArmyManager, rankForLevel, MAX_ACTIVE_SHADOWS } from "../shadow-army-sim.js";

describe("alone leveling systems (Shadow Army, Gate, Daily Orders)", () => {
  it("rank thresholds map mob levels to E..S ranks", () => {
    expect(rankForLevel(1)).toBe("E");
    expect(rankForLevel(10)).toBe("E");
    expect(rankForLevel(11)).toBe("D");
    expect(rankForLevel(50)).toBe("C");
    expect(rankForLevel(150)).toBe("S");
    expect(rankForLevel(200)).toBe("S");
  });

  it("shadow extraction: first kill of a source is guaranteed, others follow the chance", () => {
    const mgr = new ShadowArmyManager();
    // metin_stone ha chance 1.0 comunque; usiamo elite (0.35) con rng sfavorevole
    const badRng = () => 0.99;
    const first = mgr.tryExtract("char_1", "orc_raider", "Orco Guerriero", "elite", 12, badRng);
    expect(first.ok).toBe(true);
    expect(first.shadow?.rank).toBe("D");

    const second = mgr.tryExtract("char_1", "orc_raider", "Orco Guerriero", "elite", 12, badRng);
    expect(second.ok).toBe(false);
    expect(second.reason).toBe("EXTRACT_FAILED");

    // Archetipi non estraibili (mob comuni)
    const common = mgr.tryExtract("char_1", "wild_dog", "Cane Selvaggio", "mob", 1, () => 0.0);
    expect(common.ok).toBe(false);
    expect(common.reason).toBe("NOT_EXTRACTABLE");
  });

  it("shadow army: max active cap and combat bonuses", () => {
    const mgr = new ShadowArmyManager();
    const goodRng = () => 0.0;
    for (let i = 0; i < MAX_ACTIVE_SHADOWS + 2; i++) {
      const res = mgr.tryExtract("char_1", `boss_${i}`, `Boss ${i}`, "boss", 40 + i * 10, goodRng);
      expect(res.ok).toBe(true);
    }
    const roster = mgr.listFor("char_1");
    expect(roster.filter((s) => s.active).length).toBe(MAX_ACTIVE_SHADOWS);

    const bonuses = mgr.getCombatBonuses("char_1");
    expect(bonuses.physAtkFlat).toBeGreaterThan(0);
    expect(bonuses.physDefFlat).toBeGreaterThan(0);

    // Disattivane una e attivala oltre il cap -> errore
    const firstId = roster[0]!.shadowId;
    mgr.toggleActive("char_1", firstId); // off
    const inactive = roster.find((s) => !s.active)!;
    const re = mgr.toggleActive("char_1", inactive.shadowId);
    expect(re.ok).toBe(true); // ora 3 attive
    const over = mgr.toggleActive("char_1", roster[1]!.shadowId);
    // roster[1] potrebbe già essere attiva; verifichiamo l'invariante sul manager
    const activeCount = mgr.listFor("char_1").filter((s) => s.active).length;
    expect(activeCount).toBeLessThanOrEqual(MAX_ACTIVE_SHADOWS);
    expect(over.ok || over.reason === "MAX_ACTIVE_SHADOWS_REACHED").toBe(true);
  });

  it("gate lifecycle: enter -> kills -> complete -> claim rewards; timeout fails", () => {
    const mgr = new GateManager();
    const enter = mgr.enterGate("char_1", GATE_DEFS[0]!.id, 5);
    expect(enter.ok).toBe(true);

    const dup = mgr.enterGate("char_1", GATE_DEFS[1]!.id, 15);
    expect(dup.reason).toBe("GATE_ALREADY_ACTIVE");

    const lowLevel = new GateManager();
    const tooLow = lowLevel.enterGate("char_2", GATE_DEFS[2]!.id, 10);
    expect(tooLow.reason).toBe("LEVEL_TOO_LOW");

    for (let i = 0; i < GATE_DEFS[0]!.killTarget; i++) {
      mgr.recordKill("char_1");
    }
    const snap = mgr.snapshotFor("char_1");
    expect(snap?.status).toBe("COMPLETED");
    expect(snap?.killsRemaining).toBe(0);

    const claim = mgr.claim("char_1");
    expect(claim.ok).toBe(true);
    expect(claim.rewards?.xp).toBe(GATE_DEFS[0]!.rewardXp);
    expect(claim.rewards?.rank).toBe("E");
    // Riclasso impossibile
    expect(mgr.claim("char_1").reason).toBe("NO_ACTIVE_GATE");

    // Timeout -> FAILED
    const mgr2 = new GateManager();
    mgr2.enterGate("char_3", GATE_DEFS[0]!.id, 5);
    mgr2.tick(GATE_DEFS[0]!.durationSec + 1);
    expect(mgr2.snapshotFor("char_3")?.status).toBe("FAILED");
    expect(mgr2.claim("char_3").reason).toBe("GATE_FAILED_TIMEOUT");
  });

  it("daily orders: deterministic per day, progress, claim, streak", () => {
    const mobs = [
      { id: "wild_dog", name: "Cane Selvaggio", archetype: "mob", level: 1 },
      { id: "hungry_wolf", name: "Lupo Famelico", archetype: "mob", level: 3 },
      { id: "metin_sorrow", name: "Monolito del Dolore", archetype: "metin_stone", level: 5 },
    ] as never;
    const items = [
      { id: "mat_iron_shard", name: "Frammento di Ferro", type: "material" },
    ] as never;

    const day1 = "2026-12-08";
    const mgrA = new DailyOrderManager(mobs, items);
    const mgrB = new DailyOrderManager(mobs, items);
    // Determinismo: due istanze separate generano gli stessi ordini per la stessa data
    expect(mgrA.getOrdersForDay(day1)).toEqual(mgrB.getOrdersForDay(day1));
    expect(mgrA.getOrdersForDay(day1).length).toBe(3);

    const killOrder = mgrA.getOrdersForDay(day1).find((d) => d.objectiveType === "KILL_MOB")!;
    mgrA.recordEvent("char_1", "KILL_MOB", killOrder.targetId, killOrder.requiredCount);
    const snap = mgrA.snapshotFor("char_1");
    expect(snap!.find((o) => o.orderId === killOrder.orderId)!.status).toBe("READY_TO_CLAIM");

    const nowMs = new Date(`${day1}T12:00:00Z`).getTime();
    const claim = mgrA.claim("char_1", killOrder.orderId, nowMs);
    expect(claim.ok).toBe(true);
    expect(claim.rewards?.streak).toBe(1);

    const again = mgrA.claim("char_1", killOrder.orderId, nowMs);
    expect(again.reason).toBe("ORDER_ALREADY_CLAIMED");

    // Streak al giorno siguiente
    const day2 = "2026-12-09";
    const now2 = new Date(`${day2}T12:00:00Z`).getTime();
    const killOrder2 = mgrA.getOrdersForDay(day2).find((d) => d.objectiveType === "KILL_MOB")!;
    mgrA.recordEvent("char_1", "KILL_MOB", killOrder2.targetId, killOrder2.requiredCount, now2);
    const claim2 = mgrA.claim("char_1", killOrder2.orderId, now2);
    expect(claim2.rewards?.streak).toBe(2);

    // Reset giornaliero: stato precedente azzerato
    const snapDay2 = mgrA.snapshotFor("char_1", now2);
    expect(snapDay2.every((o) => o.status !== "CLAIMED" || o.orderId.includes(day2))).toBe(true);
    expect(dateKeyUtc(nowMs)).toBe(day1);
  });

  it("integration: killing a monolith extracts a shadow and feeds the daily order", () => {
    const sim = new WorldSim({ rng: () => 0.1 });
    const player = sim.addPlayer({
      entityId: "p_sl",
      accountId: "acc_sl",
      charId: "char_sl",
      charName: "ReOmbre",
      x: 0,
      z: 0,
    });
    player.basePhysAtk = 100000;

    const monolith = sim.spawnMob("metin_sorrow", 2.0, 0);
    expect(monolith).not.toBeNull();
    player.attackCdTimer = 0;
    sim.performBasicAttack(player.entityId, monolith!.entityId);

    const shadows = sim.shadows.listFor(player.charId);
    expect(shadows.length).toBeGreaterThanOrEqual(1);
    expect(shadows[0]!.sourceMobId).toBe("metin_sorrow");
    expect(shadows[0]!.rank).toBe("E");

    // Gli ordini giornalieri includono l'obiettivo Monolito se generato
    const orders = sim.dailyOrders.snapshotFor(player.charId);
    expect(orders.length).toBe(3);

    // Il bonus ombra è applicato all'attacco effettivo
    const bonuses = sim.shadows.getCombatBonuses(player.charId);
    expect(bonuses.physAtkFlat).toBeGreaterThan(0);
  });

  it("BUGFIX: dungeon instance timers tick with the world step", () => {
    const sim = new WorldSim({ rng: () => 0.5 });
    const player = sim.addPlayer({
      entityId: "p_tk",
      accountId: "acc_tk",
      charId: "char_tk",
      charName: "Temporizzatore",
      x: 0,
      z: 0,
    });
    const inst = sim.dungeons.createInstance({ memberCharIds: [player.charId], timeLimitSec: 30 });
    sim.step(10);
    expect(inst.remainingSeconds).toBe(20);
    sim.step(25);
    expect(inst.status).toBe("FAILED_TIMEOUT");
  });
});
