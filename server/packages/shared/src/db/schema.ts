import type { Generated } from "kysely";

export interface AccountsTable {
  id: string;
  email: string;
  username: string;
  password_hash: string;
  role: Generated<string>;
  created_at: Generated<string>;
  last_login_at: string | null;
}

export interface RefreshTokensTable {
  id: string;
  account_id: string;
  token_hash: string;
  expires_at: string;
  revoked_at: string | null;
  created_at: Generated<string>;
}

export interface CharactersTable {
  id: string;
  account_id: string;
  name: string;
  race_id: string;
  class_id: string;
  kingdom: string;
  level: Generated<number>;
  xp: Generated<number>;
  yang: Generated<number>;
  hp: number;
  mp: number;
  vit: number;
  intel: number;
  str: number;
  dex: number;
  zone_id: string;
  pos_x: number;
  pos_y: number;
  pos_z: number;
  created_at: Generated<string>;
  deleted_at: string | null;
}

export interface CharacterItemsTable {
  id: string;
  character_id: string;
  item_def_id: string;
  qty: Generated<number>;
  upgrade_level: Generated<number>;
  container: Generated<string>;
  slot_x: Generated<number>;
  slot_y: Generated<number>;
  equip_slot: string | null;
  sockets_json: Generated<string>;
  bonuses_json: Generated<string>;
  created_at: Generated<string>;
  updated_at: Generated<string>;
}

export interface EconomyLedgerTable {
  id: string;
  tx_type: string;
  from_char_id: string | null;
  to_char_id: string | null;
  yang_delta: Generated<number>;
  item_instance_id: string | null;
  item_def_id: string | null;
  item_qty: Generated<number>;
  metadata_json: Generated<string>;
  created_at: Generated<string>;
}

export interface AetheriaDatabase {
  accounts: AccountsTable;
  refresh_tokens: RefreshTokensTable;
  characters: CharactersTable;
  character_items: CharacterItemsTable;
  economy_ledger: EconomyLedgerTable;
}
