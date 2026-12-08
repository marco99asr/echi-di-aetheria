import fs from "node:fs";
import path from "node:path";
import { Kysely, PostgresDialect, sql } from "kysely";
import { Pool } from "pg";
import { PGliteDialect } from "./pglite-dialect.js";
import type { AetheriaDatabase } from "./schema.js";

export * from "./schema.js";
export * from "./migrations.js";
export * from "./persistence.js";

export type DatabaseEngine = "postgres" | "pglite";

export interface DatabaseHandle<DB = AetheriaDatabase> {
  db: Kysely<DB>;
  engine: DatabaseEngine;
  ping: () => Promise<boolean>;
  close: () => Promise<void>;
}

export interface CreateDatabaseOptions {
  databaseUrl?: string;
  pgliteDataDir?: string;
  inMemory?: boolean;
}

export function createDatabase<DB = AetheriaDatabase>(
  options: CreateDatabaseOptions = {}
): DatabaseHandle<DB> {
  if (options.databaseUrl) {
    const pool = new Pool({ connectionString: options.databaseUrl });
    const db = new Kysely<DB>({
      dialect: new PostgresDialect({ pool }),
    });
    return {
      db,
      engine: "postgres",
      ping: async () => {
        const res = await sql<{ ok: number }>`SELECT 1 AS ok`.execute(db);
        return res.rows[0]?.ok === 1;
      },
      close: async () => {
        await db.destroy();
      },
    };
  }

  let dataDir: string | undefined;
  if (!options.inMemory && options.pgliteDataDir) {
    dataDir = path.resolve(options.pgliteDataDir);
    fs.mkdirSync(dataDir, { recursive: true });
  }

  const db = new Kysely<DB>({
    dialect: new PGliteDialect(dataDir),
  });

  return {
    db,
    engine: "pglite",
    ping: async () => {
      const res = await sql<{ ok: number }>`SELECT 1 AS ok`.execute(db);
      return res.rows[0]?.ok === 1;
    },
    close: async () => {
      await db.destroy();
    },
  };
}
