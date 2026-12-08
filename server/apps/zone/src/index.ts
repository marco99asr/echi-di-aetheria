import {
  createCacheAndBus,
  createDatabase,
  createLogger,
  getDefaultSharedDataDir,
  loadAndValidateAllGameData,
  loadServerConfig,
  runMigrations,
} from "@aetheria/shared";
import { ZoneServer } from "./zone-server.js";
import { buildInitialMobsForZone } from "./spawn-layout.js";

async function main(): Promise<void> {
  const config = loadServerConfig();
  const logger = createLogger(`zone:${config.ZONE_ID}:ch${config.ZONE_CHANNEL}`, config.LOG_LEVEL);
  const db = createDatabase({
    databaseUrl: config.DATABASE_URL,
    pgliteDataDir: config.PGLITE_DATA_DIR,
  });
  await runMigrations(db.db);
  const bus = createCacheAndBus(config.REDIS_URL);

  const gameData = loadAndValidateAllGameData(getDefaultSharedDataDir());
  const initialMobs = buildInitialMobsForZone(
    gameData.zoneSpawns.spawns.filter((s) => s.zoneId === config.ZONE_ID)
  );
  logger.info({ spawns: initialMobs.length }, "Loaded data-driven mob spawns for zone");

  const server = new ZoneServer({
    port: config.ZONE_PORT,
    zoneId: config.ZONE_ID,
    channel: config.ZONE_CHANNEL,
    jwtSecret: config.JWT_SECRET,
    logger,
    db,
    writeBehindMs: 30_000,
    tickHz: 20,
    initialMobs,
  });

  logger.info(
    {
      port: server.getPort(),
      zoneId: config.ZONE_ID,
      channel: config.ZONE_CHANNEL,
      dbEngine: db.engine,
      hz: 20,
    },
    "Aetheria Zone Server running"
  );

  const shutdown = async () => {
    await server.close();
    await bus.close();
    await db.close();
    process.exit(0);
  };
  process.on("SIGINT", shutdown);
  process.on("SIGTERM", shutdown);
}

main().catch((err: unknown) => {
  console.error("[zone] Fatal startup error:", err);
  process.exit(1);
});
