import { createCacheAndBus, createLogger, loadServerConfig } from "@aetheria/shared";
import { buildServicesApp } from "./app.js";

async function main(): Promise<void> {
  const config = loadServerConfig();
  const logger = createLogger("services", config.LOG_LEVEL);
  const bus = createCacheAndBus(config.REDIS_URL);

  const { app, runtime } = buildServicesApp({ bus, logger });
  await runtime.wsd.evaluateOnce();
  runtime.wsd.start();
  await app.listen({ port: config.SERVICES_PORT, host: "0.0.0.0" });

  logger.info(
    { port: config.SERVICES_PORT, cacheEngine: bus.engine },
    "Aetheria Support Services (WSD + Guilds + Market + Shop + Leaderboards) listening"
  );

  const shutdown = async () => {
    runtime.wsd.stop();
    await app.close();
    await bus.close();
    process.exit(0);
  };
  process.on("SIGINT", shutdown);
  process.on("SIGTERM", shutdown);
}

main().catch((err: unknown) => {
  console.error("[services] Fatal startup error:", err);
  process.exit(0);
});
