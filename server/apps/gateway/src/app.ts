import Fastify, { type FastifyInstance } from "fastify";
import {
  loadAndValidateAllGameData,
  type AetheriaDatabase,
  type AppLogger,
  type CacheAndBus,
  type DatabaseHandle,
  type ValidatedGameData,
} from "@aetheria/shared";
import { registerAuthRoutes } from "./routes/auth.routes.js";
import { registerCharacterRoutes } from "./routes/character.routes.js";

export interface GatewayDeps {
  db: DatabaseHandle<AetheriaDatabase>;
  cache: CacheAndBus;
  logger: AppLogger;
  jwtSecret: string;
  zonePublicUrl: string;
  gameData: ValidatedGameData;
}

export interface BuildGatewayOptions {
  db: DatabaseHandle<AetheriaDatabase>;
  cache: CacheAndBus;
  logger: AppLogger;
  jwtSecret?: string;
  zonePublicUrl?: string;
  gameData?: ValidatedGameData;
}

export function buildGatewayApp(options: BuildGatewayOptions): FastifyInstance {
  const deps: GatewayDeps = {
    db: options.db,
    cache: options.cache,
    logger: options.logger,
    jwtSecret: options.jwtSecret ?? "aetheria-dev-jwt-secret-change-in-prod",
    zonePublicUrl: options.zonePublicUrl ?? "ws://127.0.0.1:8090",
    gameData: options.gameData ?? loadAndValidateAllGameData(),
  };

  const app = Fastify({ logger: false });

  app.get("/health", async (_request, reply) => {
    const [dbOk, cacheOk] = await Promise.all([deps.db.ping(), deps.cache.ping()]);
    const ok = dbOk && cacheOk;
    return reply.code(ok ? 200 : 503).send({
      status: ok ? "ok" : "degraded",
      service: "gateway",
      db: { ok: dbOk, engine: deps.db.engine },
      cache: { ok: cacheOk, engine: deps.cache.engine },
      timestamp: new Date().toISOString(),
    });
  });

  registerAuthRoutes(app, deps);
  registerCharacterRoutes(app, deps);

  app.addHook("onClose", async () => {
    deps.logger.info("Gateway shutting down");
  });

  return app;
}
