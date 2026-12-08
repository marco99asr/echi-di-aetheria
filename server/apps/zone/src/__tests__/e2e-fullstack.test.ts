import { describe, expect, it } from "vitest";
import { WebSocket } from "ws";
import {
  createCacheAndBus,
  createDatabase,
  createLogger,
  PROTOCOL_VERSION,
  runMigrations,
  signZoneTicket,
  loadCharacterState,
  type AetheriaDatabase,
  type S2CMessage,
} from "@aetheria/shared";
import { WorldSim } from "../world-sim.js";
import { ZoneServer } from "../zone-server.js";

const E2E_SECRET = "aetheria-e2e-fullstack-secret-s19";

/**
 * Attesa esplicita a scadenza di un messaggio di conio (anti-flake: niente
 * assunzioni su ritardi fissi, come da richiesta Orchestrator baseline af666f4).
 */
async function waitForMessageType(
  received: S2CMessage[],
  type: string,
  deadlineMs = 5000
): Promise<void> {
  const start = Date.now();
  while (Date.now() - start < deadlineMs) {
    if (received.some((m) => m.t === type)) return;
    await new Promise((r) => setTimeout(r, 10));
  }
  throw new Error(`Timeout (${deadlineMs}ms) in attesa di ${type}`);
}

describe("@aetheria/zone Full-Stack E2E & 50-Player 20 Hz Load Benchmark (S19)", () => {
  it("runs complete online loop: DB character -> zoneTicket -> WS HELLO -> move -> kill -> AUTO_LOOT -> persist on disconnect", async () => {
    const db = createDatabase<AetheriaDatabase>({ inMemory: true });
    await runMigrations(db.db);
    const cache = createCacheAndBus();
    const logger = createLogger("e2e-test", "silent");

    await db.db
      .insertInto("accounts")
      .values({
        id: "acc_e2e",
        email: "e2e@aetheria.gg",
        username: "E2EHero",
        password_hash: "scrypt$00$00",
        role: "player",
        last_login_at: null,
      })
      .execute();

    await db.db
      .insertInto("characters")
      .values({
        id: "char_e2e",
        account_id: "acc_e2e",
        name: "KaelenE2E",
        race_id: "hanren",
        class_id: "warrior",
        kingdom: "solaris",
        level: 1,
        xp: 0,
        yang: 500,
        hp: 680,
        mp: 220,
        vit: 12,
        intel: 5,
        str: 14,
        dex: 7,
        zone_id: "village_solaris_1",
        pos_x: 0,
        pos_y: 0,
        pos_z: 0,
        deleted_at: null,
      })
      .execute();

    const zone = new ZoneServer({
      port: 0,
      zoneId: "village_solaris_1",
      channel: 1,
      jwtSecret: E2E_SECRET,
      logger,
      db,
      autoStartLoop: false,
      rng: () => 0.1,
      initialMobs: [{ mobDefId: "wild_dog", x: 1.5, z: 0 }],
    });

    const ticket = signZoneTicket(
      {
        accountId: "acc_e2e",
        charId: "char_e2e",
        charName: "KaelenE2E",
        zoneId: "village_solaris_1",
        channel: 1,
      },
      E2E_SECRET
    );

    const ws = new WebSocket(`ws://127.0.0.1:${zone.getPort()}`);
    const received: S2CMessage[] = [];
    ws.on("message", (raw) => {
      received.push(JSON.parse(raw.toString("utf-8")) as S2CMessage);
    });

    try {
      await new Promise<void>((resolve, reject) => {
        ws.once("open", () => resolve());
        ws.once("error", reject);
      });

      // 1. Authenticate
      ws.send(JSON.stringify({ v: PROTOCOL_VERSION, t: "HELLO", ticket }));
      await new Promise((r) => setTimeout(r, 40));
      expect(received.some((m) => m.t === "WELCOME")).toBe(true);

      // Boost player attack slightly for 1-hit kill test
      const simPlayer = Array.from(zone.sim.players.values())[0]!;
      simPlayer.basePhysAtk = 500;
      const mobId = Array.from(zone.sim.mobs.keys())[0]!;

      // 2. Move & Attack mob -> Kill + Loot Spawned -> Auto-Loot
      ws.send(
        JSON.stringify({ v: PROTOCOL_VERSION, t: "MOVE_INPUT", seq: 1, targetX: 4, targetZ: 0, yaw: 0 })
      );
      await new Promise((r) => setTimeout(r, 25));
      zone.stepTick();
      zone.stepTick();

      ws.send(JSON.stringify({ v: PROTOCOL_VERSION, t: "ATTACK", targetId: mobId }));
      await waitForMessageType(received, "COMBAT_EVENT");
      await waitForMessageType(received, "ENTITY_DIED");
      await waitForMessageType(received, "LOOT_SPAWNED");

      ws.send(JSON.stringify({ v: PROTOCOL_VERSION, t: "AUTO_LOOT" }));
      await waitForMessageType(received, "LOOT_DESPAWNED");

      // 3. Disconnect -> Position persisted in PGlite DB
      await new Promise<void>((resolve) => {
        ws.once("close", () => resolve());
        ws.close();
      });

      // Il flush di persistenza è asincrono: attende a scadenza, non assume ritardi.
      let saved: Awaited<ReturnType<typeof loadCharacterState>> | null = null;
      const persistDeadline = Date.now() + 5000;
      while (Date.now() < persistDeadline) {
        saved = await loadCharacterState(db.db, "char_e2e");
        if (saved && saved.character.pos_x > 0.5) break;
        await new Promise((r) => setTimeout(r, 50));
      }
      expect(saved?.character.pos_x).toBeGreaterThan(0.5);
    } finally {
      await zone.close();
      await cache.close();
      await db.close();
    }
  });

  it("simulates 50 concurrent players + 30 mobs well within the 50ms (20 Hz) tick budget", () => {
    const sim = new WorldSim({ aoiCellSize: 32 });

    for (let i = 0; i < 50; i++) {
      const p = sim.addPlayer({
        entityId: `p_${i}`,
        accountId: `acc_${i}`,
        charId: `char_${i}`,
        charName: `Hero_${i}`,
        x: (i % 10) * 12 - 50,
        z: Math.floor(i / 10) * 12 - 25,
      });
      sim.queueMoveInput(p.entityId, 1, p.x + 15, p.z + 10, 0);
    }

    for (let m = 0; m < 30; m++) {
      sim.spawnMob(m % 5 === 0 ? "metin_sorrow" : "wild_dog", (m % 6) * 18 - 45, Math.floor(m / 6) * 18 - 30);
    }

    const t0 = performance.now();
    const ticks = 20;
    for (let t = 0; t < ticks; t++) {
      const deltas = sim.step(0.05);
      expect(deltas).toHaveLength(50);
    }
    const elapsedMs = performance.now() - t0;
    const avgTickMs = elapsedMs / ticks;

    expect(avgTickMs).toBeLessThan(25);
  });
});
