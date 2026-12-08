import {
  createCacheAndBus,
  createDatabase,
  createLogger,
  loadAndValidateAllGameData,
  loadServerConfig,
  runMigrations,
} from "@aetheria/shared";
import { buildGatewayApp } from "./app.js";

async function main(): Promise<void> {
  const config = loadServerConfig();
  const logger = createLogger("gateway", config.LOG_LEVEL);
  const db = createDatabase({
    databaseUrl: config.DATABASE_URL,
    pgliteDataDir: config.PGLITE_DATA_DIR,
  });
  await runMigrations(db.db);

  const cache = createCacheAndBus(config.REDIS_URL);
  const gameData = loadAndValidateAllGameData();

  const app = buildGatewayApp({
    db,
    cache,
    logger,
    jwtSecret: config.JWT_SECRET,
    zonePublicUrl: config.ZONE_PUBLIC_URL,
    gameData,
  });
  await app.listen({ port: config.GATEWAY_PORT, host: "0.0.0.0" });
  logger.info(
    { port: config.GATEWAY_PORT, dbEngine: db.engine, cacheEngine: cache.engine },
    "Aetheria Gateway listening"
  );

  const shutdown = async () => {
    await app.close();
    await cache.close();
    await db.close();
    process.exit(0);
  };
  process.on("SIGINT", shutdown);
  process.on("SIGTERM", shutdown);
}

main().catch((err: unknown) => {
  console.error("[gateway] Fatal startup error:", err);
  process.exit(1);
});
