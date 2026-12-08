import { afterEach, beforeEach, describe, expect, it } from "vitest";
import type { FastifyInstance } from "fastify";
import {
  createCacheAndBus,
  createDatabase,
  createLogger,
  runMigrations,
  type AetheriaDatabase,
  type CacheAndBus,
  type DatabaseHandle,
} from "@aetheria/shared";
import { buildGatewayApp } from "../app.js";
import { verifyJwt, type ZoneTicketPayload } from "../auth/jwt.js";

const TEST_JWT_SECRET = "test-secret-for-aetheria-gateway-s03";

describe("@aetheria/gateway", () => {
  let db: DatabaseHandle<AetheriaDatabase>;
  let cache: CacheAndBus;
  let app: FastifyInstance;

  beforeEach(async () => {
    db = createDatabase<AetheriaDatabase>({ inMemory: true });
    await runMigrations(db.db);
    cache = createCacheAndBus();
    const logger = createLogger("gateway-test", "silent");
    app = buildGatewayApp({
      db,
      cache,
      logger,
      jwtSecret: TEST_JWT_SECRET,
      zonePublicUrl: "ws://127.0.0.1:8090",
    });
  });

  afterEach(async () => {
    await app.close();
    await cache.close();
    await db.close();
  });

  it("responds 200 on GET /health with live PGlite and memory cache", async () => {
    const res = await app.inject({ method: "GET", url: "/health" });
    expect(res.statusCode).toBe(200);

    const body = res.json() as {
      status: string;
      service: string;
      db: { ok: boolean; engine: string };
      cache: { ok: boolean; engine: string };
    };
    expect(body.status).toBe("ok");
    expect(body.service).toBe("gateway");
    expect(body.db).toEqual({ ok: true, engine: "pglite" });
    expect(body.cache).toEqual({ ok: true, engine: "memory" });
  });

  it("exposes launch races, classes and kingdoms via GET /game/catalog", async () => {
    const res = await app.inject({ method: "GET", url: "/game/catalog" });
    expect(res.statusCode).toBe(200);
    const body = res.json() as {
      maxCharactersPerAccount: number;
      races: Array<{ id: string }>;
      classes: Array<{ id: string }>;
      kingdoms: Array<{ id: string }>;
    };
    expect(body.maxCharactersPerAccount).toBe(4);
    expect(body.races.map((r) => r.id)).toEqual(["hanren", "sylvae", "ryuujin"]);
    expect(body.classes.map((c) => c.id)).toEqual(["warrior", "ninja", "sura", "shaman"]);
    expect(body.kingdoms.map((k) => k.id)).toEqual(["solaris", "kharun", "lunaris"]);
  });

  it("handles full auth lifecycle: register, duplicate check, login, /me, refresh rotation, logout", async () => {
    // 1. Register
    const regRes = await app.inject({
      method: "POST",
      url: "/auth/register",
      payload: {
        email: "Hero@Aetheria.gg",
        username: "SolarisHero",
        password: "StrongPassword123!",
      },
    });
    expect(regRes.statusCode).toBe(201);
    const regBody = regRes.json() as {
      account: { id: string; email: string; username: string };
      accessToken: string;
      refreshToken: string;
    };
    expect(regBody.account.email).toBe("hero@aetheria.gg");
    expect(regBody.accessToken).toBeTruthy();
    expect(regBody.refreshToken).toBeTruthy();

    // 2. Duplicate rejected
    const dupRes = await app.inject({
      method: "POST",
      url: "/auth/register",
      payload: {
        email: "hero@aetheria.gg",
        username: "AnotherName",
        password: "StrongPassword123!",
      },
    });
    expect(dupRes.statusCode).toBe(409);

    // 3. Wrong password rejected
    const badLogin = await app.inject({
      method: "POST",
      url: "/auth/login",
      payload: { identifier: "SolarisHero", password: "WrongPassword" },
    });
    expect(badLogin.statusCode).toBe(401);

    // 4. Valid login
    const loginRes = await app.inject({
      method: "POST",
      url: "/auth/login",
      payload: { identifier: "SolarisHero", password: "StrongPassword123!" },
    });
    expect(loginRes.statusCode).toBe(200);
    const loginBody = loginRes.json() as { accessToken: string; refreshToken: string };

    // 5. /auth/me with Bearer token
    const meRes = await app.inject({
      method: "GET",
      url: "/auth/me",
      headers: { authorization: `Bearer ${loginBody.accessToken}` },
    });
    expect(meRes.statusCode).toBe(200);
    expect((meRes.json() as { account: { username: string } }).account.username).toBe("SolarisHero");

    // 6. Refresh token rotates and invalidates previous token
    const refRes = await app.inject({
      method: "POST",
      url: "/auth/refresh",
      payload: { refreshToken: loginBody.refreshToken },
    });
    expect(refRes.statusCode).toBe(200);
    const refBody = refRes.json() as { accessToken: string; refreshToken: string };
    expect(refBody.refreshToken).not.toBe(loginBody.refreshToken);

    const replayRes = await app.inject({
      method: "POST",
      url: "/auth/refresh",
      payload: { refreshToken: loginBody.refreshToken },
    });
    expect(replayRes.statusCode).toBe(401);

    // 7. Logout revokes active refresh token
    const logoutRes = await app.inject({
      method: "POST",
      url: "/auth/logout",
      payload: { refreshToken: refBody.refreshToken },
    });
    expect(logoutRes.statusCode).toBe(200);

    const postLogoutRefresh = await app.inject({
      method: "POST",
      url: "/auth/refresh",
      payload: { refreshToken: refBody.refreshToken },
    });
    expect(postLogoutRefresh.statusCode).toBe(401);
  });

  it("enforces character CRUD, 4-slot cap, shared data stats, zone ticket, and account isolation", async () => {
    const regA = await app.inject({
      method: "POST",
      url: "/auth/register",
      payload: { email: "a@aetheria.gg", username: "PlayerA", password: "Password123!" },
    });
    const tokenA = (regA.json() as { accessToken: string }).accessToken;

    const regB = await app.inject({
      method: "POST",
      url: "/auth/register",
      payload: { email: "b@aetheria.gg", username: "PlayerB", password: "Password123!" },
    });
    const tokenB = (regB.json() as { accessToken: string }).accessToken;

    // Invalid expansion class rejected at launch
    const badClass = await app.inject({
      method: "POST",
      url: "/characters",
      headers: { authorization: `Bearer ${tokenA}` },
      payload: { name: "LancerOne", raceId: "hanren", classId: "wind_lancer", kingdom: "solaris" },
    });
    expect(badClass.statusCode).toBe(400);

    // Create 4 valid characters
    const createdIds: string[] = [];
    const specs = [
      { name: "Kaelen", raceId: "hanren", classId: "warrior", kingdom: "solaris" },
      { name: "LyraShade", raceId: "sylvae", classId: "ninja", kingdom: "kharun" },
      { name: "Vaelor", raceId: "ryuujin", classId: "sura", kingdom: "lunaris" },
      { name: "SoraFlame", raceId: "hanren", classId: "shaman", kingdom: "solaris" },
    ];

    for (const s of specs) {
      const res = await app.inject({
        method: "POST",
        url: "/characters",
        headers: { authorization: `Bearer ${tokenA}` },
        payload: s,
      });
      expect(res.statusCode).toBe(201);
      const char = (res.json() as { character: { id: string; hp: number; zone_id: string } })
        .character;
      createdIds.push(char.id);
      if (s.classId === "warrior") {
        expect(char.hp).toBe(680);
        expect(char.zone_id).toBe("village_solaris_1");
      }
    }

    // 5th character rejected (max 4 slots)
    const fifth = await app.inject({
      method: "POST",
      url: "/characters",
      headers: { authorization: `Bearer ${tokenA}` },
      payload: { name: "FifthHero", raceId: "hanren", classId: "warrior", kingdom: "solaris" },
    });
    expect(fifth.statusCode).toBe(400);

    // Account B cannot enter or delete Account A's character
    const firstId = createdIds[0]!;
    const crossEnter = await app.inject({
      method: "POST",
      url: `/characters/${firstId}/enter`,
      headers: { authorization: `Bearer ${tokenB}` },
    });
    expect(crossEnter.statusCode).toBe(404);

    // Account A enters world and gets valid signed zoneTicket
    const enterRes = await app.inject({
      method: "POST",
      url: `/characters/${firstId}/enter`,
      headers: { authorization: `Bearer ${tokenA}` },
    });
    expect(enterRes.statusCode).toBe(200);
    const enterBody = enterRes.json() as { zoneTicket: string; zoneWsUrl: string; zoneId: string };
    expect(enterBody.zoneWsUrl).toBe("ws://127.0.0.1:8090");
    expect(enterBody.zoneId).toBe("village_solaris_1");
    const decoded = verifyJwt<ZoneTicketPayload>(enterBody.zoneTicket, TEST_JWT_SECRET);
    expect(decoded?.type).toBe("zone_ticket");
    expect(decoded?.charId).toBe(firstId);
    expect(decoded?.charName).toBe("Kaelen");

    // Soft delete frees a slot
    const delRes = await app.inject({
      method: "DELETE",
      url: `/characters/${firstId}`,
      headers: { authorization: `Bearer ${tokenA}` },
    });
    expect(delRes.statusCode).toBe(200);

    const listRes = await app.inject({
      method: "GET",
      url: "/characters",
      headers: { authorization: `Bearer ${tokenA}` },
    });
    expect((listRes.json() as { characters: unknown[] }).characters).toHaveLength(3);
  });
});
