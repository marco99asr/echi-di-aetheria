import { afterEach, describe, expect, it } from "vitest";
import { WebSocket } from "ws";
import {
  createDatabase,
  createLogger,
  loadCharacterState,
  PROTOCOL_VERSION,
  runMigrations,
  signZoneTicket,
  type AetheriaDatabase,
  type S2CMessage,
} from "@aetheria/shared";
import { ZoneTickLoop } from "../tick-loop.js";
import { ZoneServer } from "../zone-server.js";

const TEST_SECRET = "zone-test-secret-key-s04-aetheria";

interface TestClient {
  ws: WebSocket;
  inbox: S2CMessage[];
  waitForType: <T extends S2CMessage["t"]>(
    type: T,
    timeoutMs?: number
  ) => Promise<Extract<S2CMessage, { t: T }>>;
  sendJson: (payload: unknown) => void;
  close: () => Promise<void>;
}

async function connectClient(port: number): Promise<TestClient> {
  const ws = new WebSocket(`ws://127.0.0.1:${port}`);
  const inbox: S2CMessage[] = [];
  const waiters: Array<(msg: S2CMessage) => void> = [];

  ws.on("message", (raw) => {
    const parsed = JSON.parse(raw.toString("utf-8")) as S2CMessage;
    inbox.push(parsed);
    for (let i = waiters.length - 1; i >= 0; i--) {
      const fn = waiters[i];
      if (fn) fn(parsed);
    }
  });

  await new Promise<void>((resolve, reject) => {
    ws.once("open", () => resolve());
    ws.once("error", reject);
  });

  return {
    ws,
    inbox,
    sendJson: (payload: unknown) => {
      ws.send(JSON.stringify(payload));
    },
    waitForType: <T extends S2CMessage["t"]>(type: T, timeoutMs: number = 2000) => {
      const existingIdx = inbox.findIndex((m) => m.t === type);
      if (existingIdx !== -1) {
        const [found] = inbox.splice(existingIdx, 1);
        return Promise.resolve(found as Extract<S2CMessage, { t: T }>);
      }
      return new Promise<Extract<S2CMessage, { t: T }>>((resolve, reject) => {
        const timer = setTimeout(() => {
          reject(new Error(`Timeout waiting for message type ${type}`));
        }, timeoutMs);

        const listener = (msg: S2CMessage) => {
          if (msg.t === type) {
            clearTimeout(timer);
            const idx = waiters.indexOf(listener);
            if (idx !== -1) waiters.splice(idx, 1);
            const inIdx = inbox.indexOf(msg);
            if (inIdx !== -1) inbox.splice(inIdx, 1);
            resolve(msg as Extract<S2CMessage, { t: T }>);
          }
        };
        waiters.push(listener);
      });
    },
    close: async () => {
      if (ws.readyState === WebSocket.OPEN || ws.readyState === WebSocket.CONNECTING) {
        await new Promise<void>((resolve) => {
          ws.once("close", () => resolve());
          ws.close();
        });
      }
    },
  };
}

describe("@aetheria/zone", () => {
  let server: ZoneServer | null = null;
  const clients: TestClient[] = [];

  afterEach(async () => {
    for (const c of clients) {
      await c.close();
    }
    clients.length = 0;
    if (server) {
      await server.close();
      server = null;
    }
  });

  it("executes deterministic 20 Hz simulation ticks within budget", () => {
    const seenTicks: number[] = [];
    const loop = new ZoneTickLoop((dt, tick) => {
      expect(dt).toBeCloseTo(0.05, 5);
      seenTicks.push(tick);
    }, 20);

    for (let i = 0; i < 5; i++) {
      loop.step();
    }

    const metrics = loop.getMetrics();
    expect(seenTicks).toEqual([1, 2, 3, 4, 5]);
    expect(metrics.targetHz).toBe(20);
    expect(metrics.budgetMs).toBe(50);
    expect(metrics.tickCount).toBe(5);
    expect(metrics.maxDurationMs).toBeLessThan(50);
  });

  it("rejects invalid zoneTicket on HELLO and closes with 4001", async () => {
    server = new ZoneServer({
      port: 0,
      zoneId: "village_solaris_1",
      channel: 1,
      jwtSecret: TEST_SECRET,
      logger: createLogger("zone-test", "silent"),
      autoStartLoop: false,
    });

    const client = await connectClient(server.getPort());
    clients.push(client);

    const closeCodePromise = new Promise<number>((resolve) => {
      client.ws.once("close", (code) => resolve(code));
    });

    client.sendJson({ v: PROTOCOL_VERSION, t: "HELLO", ticket: "bad.ticket.signature" });
    const errMsg = await client.waitForType("ERROR");
    expect(errMsg.code).toBe("INVALID_TICKET");
    expect(await closeCodePromise).toBe(4001);
  });

  it("syncs nearby players via AOI, enforces anti-teleport speed cap, and isolates distant players", async () => {
    const spawnByChar: Record<string, { x: number; y: number; z: number }> = {
      char_a: { x: 0, y: 0, z: 0 },
      char_b: { x: 8, y: 0, z: 0 },
      char_far: { x: 180, y: 0, z: 180 },
    };

    server = new ZoneServer({
      port: 0,
      zoneId: "village_solaris_1",
      channel: 1,
      jwtSecret: TEST_SECRET,
      logger: createLogger("zone-test", "silent"),
      autoStartLoop: false,
      aoiCellSize: 32,
      resolveSpawnPos: (charId) => spawnByChar[charId] ?? { x: 0, y: 0, z: 0 },
    });

    const port = server.getPort();
    const clientA = await connectClient(port);
    const clientB = await connectClient(port);
    const clientFar = await connectClient(port);
    clients.push(clientA, clientB, clientFar);

    const ticketA = signZoneTicket(
      { accountId: "acc_a", charId: "char_a", charName: "Kaelen", zoneId: "village_solaris_1", channel: 1 },
      TEST_SECRET
    );
    const ticketB = signZoneTicket(
      { accountId: "acc_b", charId: "char_b", charName: "Lyra", zoneId: "village_solaris_1", channel: 1 },
      TEST_SECRET
    );
    const ticketFar = signZoneTicket(
      { accountId: "acc_c", charId: "char_far", charName: "DistantScout", zoneId: "village_solaris_1", channel: 1 },
      TEST_SECRET
    );

    clientA.sendJson({ v: PROTOCOL_VERSION, t: "HELLO", ticket: ticketA });
    clientB.sendJson({ v: PROTOCOL_VERSION, t: "HELLO", ticket: ticketB });
    clientFar.sendJson({ v: PROTOCOL_VERSION, t: "HELLO", ticket: ticketFar });

    const welcomeA = await clientA.waitForType("WELCOME");
    const welcomeB = await clientB.waitForType("WELCOME");
    const welcomeFar = await clientFar.waitForType("WELCOME");

    expect(welcomeA.charName).toBe("Kaelen");
    expect(welcomeB.charName).toBe("Lyra");
    expect(welcomeFar.pos.x).toBe(180);

    // Client A attempts teleport to x=500 -> server must clamp movement to 7.6 * 0.05 = 0.38m per tick
    clientA.sendJson({
      v: PROTOCOL_VERSION,
      t: "MOVE_INPUT",
      seq: 1,
      targetX: 500,
      targetZ: 0,
      yaw: 0,
    });

    // Wait briefly so WS frames arrive before stepping the deterministic tick
    await new Promise((r) => setTimeout(r, 25));
    server.stepTick();

    const enterA = await clientA.waitForType("AOI_ENTER");
    expect(enterA.entities.map((e) => e.id)).toEqual([welcomeB.entityId]);

    const snapA = await clientA.waitForType("SNAPSHOT");
    expect(snapA.ackSeq).toBe(1);
    // Anti-speedhack / anti-teleport: moved at most 0.38m on tick 1
    expect(snapA.self.x).toBeCloseTo(0.38, 2);
    expect(snapA.nearby.map((e) => e.id)).toEqual([welcomeB.entityId]);

    // Distant player at (180, 180) must NOT see A or B in AOI
    const snapFar = await clientFar.waitForType("SNAPSHOT");
    expect(snapFar.nearby).toHaveLength(0);

    // When Client B disconnects, Client A receives AOI_LEAVE
    await clientB.close();
    const leaveA = await clientA.waitForType("AOI_LEAVE");
    expect(leaveA.entityIds).toEqual([welcomeB.entityId]);
  });

  it("persists player position on disconnect and restores it on reconnect via PGlite", async () => {
    const db = createDatabase<AetheriaDatabase>({ inMemory: true });
    await runMigrations(db.db);

    try {
      await db.db
        .insertInto("accounts")
        .values({
          id: "acc_persist",
          email: "persist@aetheria.gg",
          username: "PersistHero",
          password_hash: "scrypt$00$00",
          role: "player",
          last_login_at: null,
        })
        .execute();

      await db.db
        .insertInto("characters")
        .values({
          id: "char_persist",
          account_id: "acc_persist",
          name: "PersistKaelen",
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
          pos_x: 2.0,
          pos_y: 0.0,
          pos_z: 0.0,
          deleted_at: null,
        })
        .execute();

      server = new ZoneServer({
        port: 0,
        zoneId: "village_solaris_1",
        channel: 1,
        jwtSecret: TEST_SECRET,
        logger: createLogger("zone-test", "silent"),
        db,
        autoStartLoop: false,
      });

      const ticket = signZoneTicket(
        {
          accountId: "acc_persist",
          charId: "char_persist",
          charName: "PersistKaelen",
          zoneId: "village_solaris_1",
          channel: 1,
        },
        TEST_SECRET
      );

      // First session: loads pos_x = 2.0, moves 3 ticks toward x = 20 -> x = 3.14
      const c1 = await connectClient(server.getPort());
      clients.push(c1);
      c1.sendJson({ v: PROTOCOL_VERSION, t: "HELLO", ticket });
      const w1 = await c1.waitForType("WELCOME");
      expect(w1.pos.x).toBeCloseTo(2.0, 2);

      c1.sendJson({ v: PROTOCOL_VERSION, t: "MOVE_INPUT", seq: 1, targetX: 20, targetZ: 0, yaw: 0 });
      await new Promise((r) => setTimeout(r, 25));
      server.stepTick();
      server.stepTick();
      server.stepTick();
      await c1.close();
      await new Promise((r) => setTimeout(r, 40));

      const saved = await loadCharacterState(db.db, "char_persist");
      expect(saved?.character.pos_x).toBeCloseTo(3.14, 2);

      // Reconnect session: spawns directly at saved pos_x (~3.14)
      const c2 = await connectClient(server.getPort());
      clients.push(c2);
      c2.sendJson({ v: PROTOCOL_VERSION, t: "HELLO", ticket });
      const w2 = await c2.waitForType("WELCOME");
      expect(w2.pos.x).toBeCloseTo(3.14, 2);
    } finally {
      if (server) {
        await server.close();
        server = null;
      }
      await db.close();
    }
  });
});
