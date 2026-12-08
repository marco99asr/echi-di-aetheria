import { sql, type Kysely } from "kysely";

/**
 * Idempotent SQL migrations compatible with both PostgreSQL 16 and PGlite WASM.
 */
export async function runMigrations<DB>(db: Kysely<DB>): Promise<void> {
  await sql`
    CREATE TABLE IF NOT EXISTS accounts (
      id TEXT PRIMARY KEY,
      email TEXT NOT NULL UNIQUE,
      username TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'player',
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      last_login_at TIMESTAMPTZ
    )
  `.execute(db);

  await sql`
    CREATE TABLE IF NOT EXISTS refresh_tokens (
      id TEXT PRIMARY KEY,
      account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
      token_hash TEXT NOT NULL UNIQUE,
      expires_at TIMESTAMPTZ NOT NULL,
      revoked_at TIMESTAMPTZ,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    )
  `.execute(db);

  await sql`
    CREATE INDEX IF NOT EXISTS idx_refresh_tokens_account_id
    ON refresh_tokens(account_id)
  `.execute(db);

  await sql`
    CREATE TABLE IF NOT EXISTS characters (
      id TEXT PRIMARY KEY,
      account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
      name TEXT NOT NULL UNIQUE,
      race_id TEXT NOT NULL,
      class_id TEXT NOT NULL,
      kingdom TEXT NOT NULL,
      level INTEGER NOT NULL DEFAULT 1,
      xp INTEGER NOT NULL DEFAULT 0,
      yang INTEGER NOT NULL DEFAULT 500,
      hp INTEGER NOT NULL,
      mp INTEGER NOT NULL,
      vit INTEGER NOT NULL,
      intel INTEGER NOT NULL,
      str INTEGER NOT NULL,
      dex INTEGER NOT NULL,
      zone_id TEXT NOT NULL,
      pos_x DOUBLE PRECISION NOT NULL DEFAULT 0,
      pos_y DOUBLE PRECISION NOT NULL DEFAULT 0,
      pos_z DOUBLE PRECISION NOT NULL DEFAULT 0,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      deleted_at TIMESTAMPTZ
    )
  `.execute(db);

  await sql`
    CREATE INDEX IF NOT EXISTS idx_characters_account_active
    ON characters(account_id)
    WHERE deleted_at IS NULL
  `.execute(db);

  await sql`
    CREATE TABLE IF NOT EXISTS character_items (
      id TEXT PRIMARY KEY,
      character_id TEXT NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
      item_def_id TEXT NOT NULL,
      qty INTEGER NOT NULL DEFAULT 1 CHECK (qty > 0),
      upgrade_level INTEGER NOT NULL DEFAULT 0 CHECK (upgrade_level >= 0 AND upgrade_level <= 9),
      container TEXT NOT NULL DEFAULT 'inventory',
      slot_x INTEGER NOT NULL DEFAULT 0,
      slot_y INTEGER NOT NULL DEFAULT 0,
      equip_slot TEXT,
      sockets_json TEXT NOT NULL DEFAULT '[]',
      bonuses_json TEXT NOT NULL DEFAULT '{}',
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    )
  `.execute(db);

  await sql`
    CREATE INDEX IF NOT EXISTS idx_character_items_char_container
    ON character_items(character_id, container)
  `.execute(db);

  await sql`
    CREATE TABLE IF NOT EXISTS economy_ledger (
      id TEXT PRIMARY KEY,
      tx_type TEXT NOT NULL,
      from_char_id TEXT,
      to_char_id TEXT,
      yang_delta INTEGER NOT NULL DEFAULT 0,
      item_instance_id TEXT,
      item_def_id TEXT,
      item_qty INTEGER NOT NULL DEFAULT 0,
      metadata_json TEXT NOT NULL DEFAULT '{}',
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    )
  `.execute(db);

  await sql`
    CREATE INDEX IF NOT EXISTS idx_economy_ledger_from
    ON economy_ledger(from_char_id, created_at)
  `.execute(db);

  await sql`
    CREATE INDEX IF NOT EXISTS idx_economy_ledger_to
    ON economy_ledger(to_char_id, created_at)
  `.execute(db);
}
