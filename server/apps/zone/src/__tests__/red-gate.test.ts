import { describe, expect, it } from "vitest";
import { loadAndValidateAllGameData } from "@aetheria/shared";
import { WorldSim } from "../world-sim.js";
import { RedGateManager, BREACH_RADIUS_M, BREACH_DURATION_SEC } from "../red-gate-sim.js";

describe("Red Gate Rango E — ciclo end-to-end (VISUAL_CONTRACTS_GATE_SHADOW)", () => {
  it("gates.json valida il contratto: RED_CHAOS E a village_solaris_1", () => {
    const data = loadAndValidateAllGameData();
    const gate = data.gates.gates.find((g) => g.id === "gate_solaris_e_01");
    expect(gate).toBeDefined();
    expect(gate!.rank).toBe("E");
    expect(gate!.variant).toBe("RED_CHAOS");
    expect(gate!.seed).toBe(1042188);
    expect(gate!.stabilityTimer).toBe(1800);
    expect(gate!.biomeTag).toBe("village_solaris_1");
    expect(gate!.position).toEqual([18.0, 0.0, 46.0]);
  });

  it("stabilityTimer <= 0 emette UN SOLO ZONE_BREACH_STARTED col contratto §2", () => {
    const mgr = new RedGateManager([
      {
        id: "gate_solaris_e_01",
        rank: "E",
        variant: "RED_CHAOS",
        seed: 1042188,
        stabilityTimer: 10,
        biomeTag: "village_solaris_1",
        position: [18.0, 0.0, 46.0],
      },
    ]);

    mgr.tick(9);
    expect(mgr.statesForZone("village_solaris_1")[0]!.phase).toBe("STABLE");

    const breaches = mgr.tick(2); // 11s totali > 10s di stabilità
    expect(breaches).toHaveLength(1);
    expect(breaches[0]).toMatchObject({
      t: "ZONE_BREACH_STARTED",
      gateId: "gate_solaris_e_01",
      variant: "RED_CHAOS",
      origin: [18.0, 0.0, 46.0],
      radius: BREACH_RADIUS_M,
      durationSec: BREACH_DURATION_SEC,
    });

    // Nessun doppio breach nei tick successivi
    expect(mgr.tick(60)).toHaveLength(0);
    expect(mgr.statesForZone("village_solaris_1")[0]!.phase).toBe("BREACHED");
  });

  it("WorldSim: breach -> spawn boss -> sconfitta -> primo 'Sorge' garantito", () => {
    const sim = new WorldSim({ zoneId: "village_solaris_1", rng: () => 0.99 });
    const player = sim.addPlayer({
      entityId: "p_red",
      accountId: "acc_red",
      charId: "char_red",
      charName: "Cacciatore",
      x: 18,
      z: 40,
    });
    player.basePhysAtk = 100000;

    // Nessun boss prima del breach
    const beforeBoss = Array.from(sim.mobs.values()).filter(
      (m) => m.mobDefId === "red_gate_boss_e"
    );
    expect(beforeBoss).toHaveLength(0);

    // Scaliamo la stabilità oltre i 1800s
    sim.step(1801);
    const breachEvents = sim
      .drainCombatEvents()
      .filter((e) => e.t === "ZONE_BREACH_STARTED");
    expect(breachEvents).toHaveLength(1);

    // Il boss della Fenditura è spawnato all'origin del Gate
    const boss = Array.from(sim.mobs.values()).find(
      (m) => m.mobDefId === "red_gate_boss_e"
    );
    expect(boss).toBeDefined();
    expect(Math.hypot(boss!.x - 18, boss!.z - 46)).toBeLessThan(6);

    // Sconfitta del boss: primo Risveglio garantito anche con rng sfavorevole
    // (il boss può aver perseguito il player durante il tick lunghissimo: riposiziona)
    player.isDead = false;
    player.hp = player.maxHp;
    player.x = boss!.x;
    player.z = boss!.z + 1.5;
    player.attackCdTimer = 0;
    const atkRes = sim.performBasicAttack(player.entityId, boss!.entityId);
    expect(atkRes.ok).toBe(true);
    const diedEvents = sim
      .drainCombatEvents()
      .filter((e) => e.t === "ENTITY_DIED" && "shadowExtracted" in e);
    const bossDeath = diedEvents.find(
      (e) => (e as { entityId: string }).entityId === boss!.entityId
    ) as { shadowExtracted?: boolean; shadowRank?: string; pos?: { x: number } } | undefined;
    expect(bossDeath).toBeDefined();
    expect(bossDeath!.shadowExtracted).toBe(true);
    expect(bossDeath!.shadowRank).toBe("E");
    expect(bossDeath!.pos).toBeDefined();

    // L'ombra è nella roster del proprietario e dà bonus
    const roster = sim.shadows.listFor(player.charId);
    expect(roster).toHaveLength(1);
    expect(roster[0]!.name).toContain("Bestia Cremisi");
    expect(roster[0]!.active).toBe(true);
    expect(sim.shadows.getCombatBonuses(player.charId).physAtkFlat).toBeGreaterThan(0);

    // Seconda morte dello stesso boss (respawn) -> nessun secondo arisen garantito
    sim.redGates.markBossDefeated(boss!.entityId);
    const state = sim.redGates.get("gate_solaris_e_01");
    expect(state?.phase).toBe("BOSS_DEFEATED");
  });

  it("snapshot: la stabilità residua è esportabile per la label 3D del portal", () => {
    const mgr = new RedGateManager([
      {
        id: "gate_solaris_e_01",
        rank: "E",
        variant: "RED_CHAOS",
        seed: 1042188,
        stabilityTimer: 100,
        biomeTag: "village_solaris_1",
        position: [18.0, 0.0, 46.0],
      },
    ]);
    mgr.tick(40);
    const snap = mgr.snapshotFor("village_solaris_1");
    expect(snap).toHaveLength(1);
    expect(snap[0]!["stabilityTimer"]).toBe(60);
    expect(snap[0]!["phase"]).toBe("STABLE");
  });
});
