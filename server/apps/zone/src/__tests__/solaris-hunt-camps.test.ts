import { describe, expect, it } from "vitest";
import { WebSocket } from "ws";
import {
  createCacheAndBus,
  createDatabase,
  createLogger,
  loadAndValidateAllGameData,
  PROTOCOL_VERSION,
  runMigrations,
  signZoneTicket,
  type AetheriaDatabase,
} from "@aetheria/shared";
import { buildInitialMobsForZone } from "../spawn-layout.js";
import { ZoneServer } from "../zone-server.js";

// Contratto S1.1: i tre campi di caccia canonici di Solaris.
const SOLARIS_HUNT_PACKS = [
  { id: "sp_sol_north_boars", mobDefId: "thorn_boar", x: -20, z: -45, count: 5, spreadMeters: 6, name: "Cinghiale Spinato" },
  { id: "sp_sol_east_bandits", mobDefId: "bandit_recruit", x: 45, z: -8, count: 4, spreadMeters: 5, name: "Bandito Recluta" },
  { id: "sp_sol_south_wolves", mobDefId: "hungry_wolf", x: -15, z: 50, count: 3, spreadMeters: 7, name: "Lupo Famelico" },
] as const;

const TEST_SECRET = "aetheria-sprint1-hunt-camps-secret";
const MOVE_SPEED_MPS = 7.6; // default WorldSim

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

/**
 * Attesa esplicita a scadenza di un pacchetto che soddisfa il predicato
 * (richiesta Orchestrator: mai assumere arrivals entro un ritardo fisso).
 */
async function waitForPacket(
  received: Array<Record<string, unknown>>,
  label: string,
  predicate: (msg: Record<string, unknown>) => boolean,
  deadlineMs = 5000
): Promise<Record<string, unknown>> {
  const start = Date.now();
  while (Date.now() - start < deadlineMs) {
    const found = received.find(predicate);
    if (found) return found;
    await sleep(10);
  }
  throw new Error(`Timeout (${deadlineMs}ms) in attesa di: ${label}`);
}

describe("S1-Q02 — Spawn e combattimento via WebSocket sui campi di Solaris (S1.1–S1.2)", () => {
  it("i tre pack esistono nei dati reali con conteggio e raggio da contratto", () => {
    const data = loadAndValidateAllGameData();
    for (const pack of SOLARIS_HUNT_PACKS) {
      const entry = data.zoneSpawns.spawns.find((s) => s.id === pack.id);
      expect(entry, `pack ${pack.id} mancante in zone_spawns.json`).toBeDefined();
      expect(entry!.zoneId).toBe("village_solaris_1");
      expect(entry!.mobDefId).toBe(pack.mobDefId);
      expect(entry!.x).toBe(pack.x);
      expect(entry!.z).toBe(pack.z);
      expect(entry!.count).toBe(pack.count);
      expect(entry!.spreadMeters).toBe(pack.spreadMeters);
    }
  });

  it("buildInitialMobsForZone è deterministico e entro il raggio del pack", () => {
    const data = loadAndValidateAllGameData();
    const zoneSpawns = data.zoneSpawns.spawns.filter((s) => s.zoneId === "village_solaris_1");
    const layoutA = buildInitialMobsForZone(zoneSpawns);
    const layoutB = buildInitialMobsForZone(zoneSpawns);
    expect(layoutA).toEqual(layoutB);

    for (const pack of SOLARIS_HUNT_PACKS) {
      const packMobs = layoutA.filter((m) => m.mobDefId === pack.mobDefId);
      expect(packMobs.length).toBeGreaterThanOrEqual(pack.count);
      // Il primo mob è al centro del pack; gli altri entro spreadMeters
      const first = packMobs[0]!;
      expect(Math.hypot(first.x - pack.x, first.z - pack.z)).toBeLessThan(0.001);
      for (const mob of packMobs) {
        expect(Math.hypot(mob.x - pack.x, mob.z - pack.z)).toBeLessThanOrEqual(pack.spreadMeters + 0.001);
      }
    }
  });

  it(
    "sessione WS isolata: WELCOME a contratto, walk su ogni campo (ackSeq + ≤2m), mob osservati, ATTACK -> COMBAT_EVENT",
    async () => {
      const db = createDatabase<AetheriaDatabase>({ inMemory: true });
      await runMigrations(db.db);
      const cache = createCacheAndBus();
      const logger = createLogger("s1-q02-test", "silent");

      await db.db
        .insertInto("accounts")
        .values({
          id: "acc_s1q02",
          email: "s1q02@aetheria.gg",
          username: "SolarisHunter",
          password_hash: "scrypt$00$00",
          role: "player",
          last_login_at: null,
        })
        .execute();
      await db.db
        .insertInto("characters")
        .values({
          id: "char_s1q02",
          account_id: "acc_s1q02",
          name: "CacciatoreS1",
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

      const data = loadAndValidateAllGameData();
      const zoneSpawns = data.zoneSpawns.spawns.filter((s) => s.zoneId === "village_solaris_1");
      const initialMobs = buildInitialMobsForZone(zoneSpawns);

      const zone = new ZoneServer({
        port: 0,
        zoneId: "village_solaris_1",
        channel: 1,
        jwtSecret: TEST_SECRET,
        logger,
        db,
        autoStartLoop: false,
        rng: () => 0.5,
        initialMobs,
      });

      const ticket = signZoneTicket(
        {
          accountId: "acc_s1q02",
          charId: "char_s1q02",
          charName: "CacciatoreS1",
          zoneId: "village_solaris_1",
          channel: 1,
        },
        TEST_SECRET
      );

      const ws = new WebSocket(`ws://127.0.0.1:${zone.getPort()}`);
      // eslint-disable-next-line @typescript-eslint/no-explicit-any
      const received: any[] = [];
      ws.on("message", (raw) => {
        received.push(JSON.parse(raw.toString("utf-8")));
      });

      try {
        await new Promise<void>((resolve, reject) => {
          ws.once("open", () => resolve());
          ws.once("error", reject);
        });

        ws.send(JSON.stringify({ v: PROTOCOL_VERSION, t: "HELLO", ticket }));
        const welcome = await waitForPacket(received, "WELCOME", (m) => m.t === "WELCOME");
        expect(welcome.zoneId).toBe("village_solaris_1");
        expect(welcome.tickHz).toBe(20);
        const playerId = welcome.entityId as string;

        let seq = 0;
        for (const pack of SOLARIS_HUNT_PACKS) {
          received.length = 0;
          seq += 1;
          ws.send(
            JSON.stringify({
              v: PROTOCOL_VERSION,
              t: "MOVE_INPUT",
              seq,
              targetX: pack.x,
              targetZ: pack.z,
              yaw: 0,
            })
          );
          // Lascia processare il messaggio al server; il walk proceeds coi tick
          const totalTicks = Math.ceil((Math.hypot(pack.x, pack.z) / MOVE_SPEED_MPS) * 20) + 200;
          let arrived = false;
          for (let chunk = 0; chunk < Math.ceil(totalTicks / 20); chunk++) {
            for (let i = 0; i < 20; i++) {
              zone.stepTick();
            }
            await sleep(2); // lascia filtrare gli eventi WS al loop
            const player = zone.sim.players.get(playerId);
            if (player && Math.hypot(player.x - pack.x, player.z - pack.z) <= 2.0) {
              arrived = true;
              break;
            }
          }
          expect(arrived, `non arrivo al campo ${pack.id} entro ${totalTicks} tick`).toBe(true);

          // SNAPSHOT con ackSeq corrispondente all'ultimo MOVE_INPUT (attesa esplicita)
          await waitForPacket(
            received,
            `SNAPSHOT ackSeq=${seq} dopo il walk verso ${pack.id}`,
            (m) => m.t === "SNAPSHOT" && m.ackSeq === seq
          );

          // Mob atteso osservato via AOI_ENTER o SNAPSHOT.nearby (attesa esplicita)
          await waitForPacket(
            received,
            `${pack.name} osservato vicino al campo ${pack.id}`,
            (m) => {
              if (m.t === "AOI_ENTER") {
                const ents = (m.entities ?? []) as Array<Record<string, unknown>>;
                return ents.some((e) => e.name === pack.name);
              }
              if (m.t === "SNAPSHOT") {
                const near = (m.nearby ?? []) as Array<Record<string, unknown>>;
                return near.some((e) => e.name === pack.name);
              }
              return false;
            }
          );

          // Combattimento autoritativo sul primo campo (Cinghiali del Nord)
          if (pack.id === "sp_sol_north_boars") {
            const player = zone.sim.players.get(playerId)!;
            player.basePhysAtk = 500; // one-shot sul cinghiale per verifica pulita
            let nearestMobId = "";
            let nearestDist = Number.POSITIVE_INFINITY;
            let targetHpBefore = 0;
            let targetMaxHp = 0;
            for (const mob of zone.sim.mobs.values()) {
              if (mob.mobDefId !== pack.mobDefId) continue;
              const d = Math.hypot(mob.x - player.x, mob.z - player.z);
              if (d < nearestDist) {
                nearestDist = d;
                nearestMobId = mob.entityId;
                targetHpBefore = mob.hp;
                targetMaxHp = mob.maxHp;
              }
            }
            expect(nearestMobId).not.toBe("");
            expect(nearestDist).toBeLessThanOrEqual(3.8); // portata cleave

            received.length = 0;
            player.attackCdTimer = 0;
            ws.send(JSON.stringify({ v: PROTOCOL_VERSION, t: "ATTACK", targetId: nearestMobId }));

            const combat = await waitForPacket(
              received,
              `COMBAT_EVENT su ${nearestMobId}`,
              (m) =>
                m.t === "COMBAT_EVENT" && m.attackerId === playerId && m.targetId === nearestMobId
            );
            expect(combat.damage).toBeGreaterThan(0);
            expect(combat.targetHp).toBeLessThan(targetHpBefore);
            expect(combat.targetMaxHp).toBe(targetMaxHp);
          }
        }
      } finally {
        ws.close();
        await zone.close();
        await cache.close();
        await db.close();
      }
    },
    30_000
  );
});
