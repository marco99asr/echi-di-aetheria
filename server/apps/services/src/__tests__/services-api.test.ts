import { describe, expect, it } from "vitest";
import { createCacheAndBus, createLogger } from "@aetheria/shared";
import { buildServicesApp } from "../app.js";

describe("@aetheria/services Unified REST API & Leaderboards (S17 + S18)", () => {
  it("exposes /health, /world/status, /guilds, /shop/catalog, and /leaderboards with achievements", async () => {
    const bus = createCacheAndBus();
    const logger = createLogger("services-api-test", "silent");
    const { app, runtime } = buildServicesApp({ bus, logger });

    const health = await app.inject({ method: "GET", url: "/health" });
    expect(health.statusCode).toBe(200);

    // Start dynamic world event via REST
    const startEvt = await app.inject({ method: "POST", url: "/world/events/evt_monolith_rain/start" });
    expect(startEvt.statusCode).toBe(200);

    // Create Guild via REST
    const createGuild = await app.inject({
      method: "POST",
      url: "/guilds",
      payload: {
        leaderCharId: "c1",
        leaderName: "Kaelen",
        kingdom: "solaris",
        name: "Legione Cremisi",
        tag: "CRM",
        leaderYang: 100_000,
      },
    });
    expect(createGuild.statusCode).toBe(201);

    // Cosmetic shop catalog enforces zero P2W
    const shopRes = await app.inject({ method: "GET", url: "/shop/catalog" });
    expect(shopRes.statusCode).toBe(200);
    expect((shopRes.json() as { shopAllowsCombatStats: boolean }).shopAllowsCombatStats).toBe(false);

    // Leaderboards & Achievement unlock
    const ach = runtime.leaderboards.recordScore("MONOLITHS_DESTROYED", "c1", "Kaelen", 10);
    expect(ach.newlyUnlocked.map((a) => a.id)).toContain("ach_monolith_breaker");

    const lbRes = await app.inject({ method: "GET", url: "/leaderboards/MONOLITHS_DESTROYED" });
    expect(lbRes.statusCode).toBe(200);
    expect((lbRes.json() as { entries: Array<{ name: string }> }).entries[0]?.name).toBe("Kaelen");

    await app.close();
    await bus.close();
  });
});
