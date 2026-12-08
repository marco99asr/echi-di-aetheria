import { z } from "zod";

/** Alias storici normalizzati in ingresso (contratto S1.1). */
const LEGACY_ZONE_ID_ALIASES: ReadonlyMap<string, string> = new Map([
  ["village1_solaris", "village_solaris_1"],
]);

const serverConfigSchema = z.object({
  NODE_ENV: z.enum(["development", "test", "production"]).default("development"),
  LOG_LEVEL: z.enum(["fatal", "error", "warn", "info", "debug", "trace", "silent"]).default("info"),
  DATABASE_URL: z.string().trim().optional(),
  REDIS_URL: z.string().trim().optional(),
  PGLITE_DATA_DIR: z.string().trim().default(".data/pgdata"),
  GATEWAY_PORT: z.coerce.number().int().min(1).max(65535).default(8080),
  JWT_SECRET: z.string().min(16).default("aetheria-dev-jwt-secret-change-in-prod"),
  ZONE_PORT: z.coerce.number().int().min(1).max(65535).default(8090),
  ZONE_PUBLIC_URL: z.string().trim().default("ws://127.0.0.1:8090"),
  ZONE_ID: z.string().trim().min(1).default("village_solaris_1"),
  ZONE_CHANNEL: z.coerce.number().int().min(1).max(20).default(1),
  SERVICES_PORT: z.coerce.number().int().min(1).max(65535).default(8095),
});

export type ServerConfig = z.infer<typeof serverConfigSchema>;

export function loadServerConfig(
  env: Record<string, string | undefined> = process.env
): ServerConfig {
  const trimmedZoneId = env.ZONE_ID?.trim();
  const normalized = {
    ...env,
    DATABASE_URL: env.DATABASE_URL?.trim() || undefined,
    REDIS_URL: env.REDIS_URL?.trim() || undefined,
    ZONE_ID:
      trimmedZoneId !== undefined
        ? LEGACY_ZONE_ID_ALIASES.get(trimmedZoneId) ?? trimmedZoneId
        : undefined,
  };
  return serverConfigSchema.parse(normalized);
}
