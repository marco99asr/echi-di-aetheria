import { describe, expect, it } from "vitest";
import { sql } from "kysely";
import { createCacheAndBus, createDatabase, loadServerConfig } from "../index.js";

interface TestDB {
  ledger_smoke: {
    id: number;
    label: string;
    yang: number;
  };
}

describe("@aetheria/shared", () => {
  it("loads default server config with Zod validation", () => {
    const cfg = loadServerConfig({ NODE_ENV: "test", GATEWAY_PORT: "8181" });
    expect(cfg.NODE_ENV).toBe("test");
    expect(cfg.GATEWAY_PORT).toBe(8181);
    // Contratto S1.1: il default è la chiave dati Solaris runtime
    expect(cfg.ZONE_ID).toBe("village_solaris_1");
    expect(cfg.DATABASE_URL).toBeUndefined();
  });

  it("S1-Q01: normalizza il valore storico village1_solaris e conserva altri override", () => {
    const legacy = loadServerConfig({ ZONE_ID: "village1_solaris" });
    expect(legacy.ZONE_ID).toBe("village_solaris_1");

    // Anche con spazi attorno al valore storico
    const legacySpaced = loadServerConfig({ ZONE_ID: "  village1_solaris  " });
    expect(legacySpaced.ZONE_ID).toBe("village_solaris_1");

    // Un override di altra zona resta invariato
    const other = loadServerConfig({ ZONE_ID: "village_kharun_1" });
    expect(other.ZONE_ID).toBe("village_kharun_1");

    // Override esplicito del valore corrente: invariato
    const explicit = loadServerConfig({ ZONE_ID: "village_solaris_1" });
    expect(explicit.ZONE_ID).toBe("village_solaris_1");

    // Regressione Orchestrator: lookup limitato alla chiave storica —
    // chiavi del prototipo di Object (es. "constructor") NON vengono risolute
    const protoKey = loadServerConfig({ ZONE_ID: "constructor" });
    expect(protoKey.ZONE_ID).toBe("constructor");
    const protoKey2 = loadServerConfig({ ZONE_ID: "toString" });
    expect(protoKey2.ZONE_ID).toBe("toString");
    const protoKey3 = loadServerConfig({ ZONE_ID: "__proto__" });
    expect(protoKey3.ZONE_ID).toBe("__proto__");
  });

  it("supports real PostgreSQL transactions (commit & rollback) via PGlite", async () => {
    const handle = createDatabase<TestDB>({ inMemory: true });
    expect(handle.engine).toBe("pglite");
    expect(await handle.ping()).toBe(true);

    await sql`CREATE TABLE ledger_smoke (id INTEGER PRIMARY KEY, label TEXT NOT NULL, yang INTEGER NOT NULL)`.execute(
      handle.db
    );

    await handle.db.transaction().execute(async (trx) => {
      await trx.insertInto("ledger_smoke").values({ id: 1, label: "drop", yang: 250 }).execute();
    });

    await expect(
      handle.db.transaction().execute(async (trx) => {
        await trx.insertInto("ledger_smoke").values({ id: 2, label: "rolled_back", yang: 999 }).execute();
        throw new Error("simulated_failure");
      })
    ).rejects.toThrow("simulated_failure");

    const rows = await handle.db.selectFrom("ledger_smoke").selectAll().execute();
    expect(rows).toEqual([{ id: 1, label: "drop", yang: 250 }]);

    await handle.close();
  });

  it("supports KV, pub/sub, and sorted sets on InMemoryCacheAndBus", async () => {
    const bus = createCacheAndBus();
    expect(bus.engine).toBe("memory");
    expect(await bus.ping()).toBe(true);

    await bus.set("ticket:abc", "char_42", 60);
    expect(await bus.get("ticket:abc")).toBe("char_42");

    const received: string[] = [];
    const unsubscribe = await bus.subscribe("world:events", (_ch, payload) => {
      received.push(payload);
    });
    await bus.publish("world:events", JSON.stringify({ type: "MONOLITH_SPAWN" }));
    expect(received).toHaveLength(1);
    await unsubscribe();

    await bus.zadd("abyss:ranks:solaris", 4200, "HeroA");
    await bus.zadd("abyss:ranks:solaris", 9100, "HeroB");
    const top = await bus.zrevrange("abyss:ranks:solaris", 0, 1);
    expect(top[0]?.member).toBe("HeroB");
    expect(top[1]?.member).toBe("HeroA");

    await bus.close();
  });
});
