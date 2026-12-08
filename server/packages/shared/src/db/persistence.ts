import { randomUUID } from "node:crypto";
import type { Kysely, Selectable } from "kysely";
import type {
  AetheriaDatabase,
  CharacterItemsTable,
  CharactersTable,
  EconomyLedgerTable,
} from "./schema.js";

export type CharacterRow = Selectable<CharactersTable>;
export type CharacterItemRow = Selectable<CharacterItemsTable>;
export type EconomyLedgerRow = Selectable<EconomyLedgerTable>;

export interface LoadedCharacterState {
  character: CharacterRow;
  items: CharacterItemRow[];
}

export interface CharacterPositionSnapshot {
  charId: string;
  zoneId?: string;
  posX: number;
  posY: number;
  posZ: number;
  hp?: number;
  mp?: number;
  level?: number;
  xp?: number;
}

export async function loadCharacterState(
  db: Kysely<AetheriaDatabase>,
  charId: string
): Promise<LoadedCharacterState | null> {
  const character = await db
    .selectFrom("characters")
    .selectAll()
    .where("id", "=", charId)
    .where("deleted_at", "is", null)
    .executeTakeFirst();

  if (!character) {
    return null;
  }

  const items = await db
    .selectFrom("character_items")
    .selectAll()
    .where("character_id", "=", charId)
    .orderBy("created_at", "asc")
    .execute();

  return { character, items };
}

export async function saveCharacterSnapshot(
  db: Kysely<AetheriaDatabase>,
  snap: CharacterPositionSnapshot
): Promise<boolean> {
  const updateFields: Partial<{
    zone_id: string;
    pos_x: number;
    pos_y: number;
    pos_z: number;
    hp: number;
    mp: number;
    level: number;
    xp: number;
  }> = {
    pos_x: snap.posX,
    pos_y: snap.posY,
    pos_z: snap.posZ,
  };

  if (snap.zoneId !== undefined) updateFields.zone_id = snap.zoneId;
  if (snap.hp !== undefined) updateFields.hp = snap.hp;
  if (snap.mp !== undefined) updateFields.mp = snap.mp;
  if (snap.level !== undefined) updateFields.level = snap.level;
  if (snap.xp !== undefined) updateFields.xp = snap.xp;

  const res = await db
    .updateTable("characters")
    .set(updateFields)
    .where("id", "=", snap.charId)
    .where("deleted_at", "is", null)
    .executeTakeFirst();

  return Number(res.numUpdatedRows) > 0;
}

export interface GrantItemParams {
  charId: string;
  itemDefId: string;
  qty: number;
  upgradeLevel?: number;
  slotX?: number;
  slotY?: number;
  txType?: "LOOT" | "QUEST" | "ADMIN";
  yangDelta?: number;
  metadata?: Record<string, unknown>;
}

export async function grantItemWithLedger(
  db: Kysely<AetheriaDatabase>,
  params: GrantItemParams
): Promise<{ itemId: string; ledgerId: string }> {
  if (params.qty <= 0) {
    throw new Error("INVALID_QTY");
  }
  const yangDelta = params.yangDelta ?? 0;
  if (yangDelta < 0) {
    throw new Error("INVALID_YANG_DELTA");
  }

  return db.transaction().execute(async (trx) => {
    const char = await trx
      .selectFrom("characters")
      .select(["id", "yang"])
      .where("id", "=", params.charId)
      .where("deleted_at", "is", null)
      .executeTakeFirst();

    if (!char) {
      throw new Error("CHARACTER_NOT_FOUND");
    }

    const itemId = randomUUID();
    await trx
      .insertInto("character_items")
      .values({
        id: itemId,
        character_id: params.charId,
        item_def_id: params.itemDefId,
        qty: params.qty,
        upgrade_level: params.upgradeLevel ?? 0,
        container: "inventory",
        slot_x: params.slotX ?? 0,
        slot_y: params.slotY ?? 0,
        equip_slot: null,
        sockets_json: "[]",
        bonuses_json: "{}",
      })
      .execute();

    if (yangDelta > 0) {
      await trx
        .updateTable("characters")
        .set({ yang: char.yang + yangDelta })
        .where("id", "=", params.charId)
        .execute();
    }

    const ledgerId = randomUUID();
    await trx
      .insertInto("economy_ledger")
      .values({
        id: ledgerId,
        tx_type: params.txType ?? "LOOT",
        from_char_id: null,
        to_char_id: params.charId,
        yang_delta: yangDelta,
        item_instance_id: itemId,
        item_def_id: params.itemDefId,
        item_qty: params.qty,
        metadata_json: JSON.stringify(params.metadata ?? {}),
      })
      .execute();

    return { itemId, ledgerId };
  });
}

export interface AtomicTransferParams {
  fromCharId: string;
  toCharId: string;
  yangAmount: number;
  itemInstanceId?: string;
  txType?: "TRADE" | "MARKET";
  metadata?: Record<string, unknown>;
}

/**
 * ACID anti-dupe transfer of Yang and/or an item instance between two characters.
 * Any failure rolls back the entire transaction atomically.
 */
export async function transferYangAndItemAtomic(
  db: Kysely<AetheriaDatabase>,
  params: AtomicTransferParams
): Promise<{ ledgerId: string }> {
  if (params.fromCharId === params.toCharId) {
    throw new Error("SELF_TRANSFER_FORBIDDEN");
  }
  if (!Number.isInteger(params.yangAmount) || params.yangAmount < 0) {
    throw new Error("INVALID_YANG_AMOUNT");
  }
  if (params.yangAmount === 0 && !params.itemInstanceId) {
    throw new Error("EMPTY_TRANSFER");
  }

  return db.transaction().execute(async (trx) => {
    const sender = await trx
      .selectFrom("characters")
      .select(["id", "yang"])
      .where("id", "=", params.fromCharId)
      .where("deleted_at", "is", null)
      .executeTakeFirst();

    const receiver = await trx
      .selectFrom("characters")
      .select(["id", "yang"])
      .where("id", "=", params.toCharId)
      .where("deleted_at", "is", null)
      .executeTakeFirst();

    if (!sender || !receiver) {
      throw new Error("CHARACTER_NOT_FOUND");
    }

    if (params.yangAmount > 0) {
      if (sender.yang < params.yangAmount) {
        throw new Error("INSUFFICIENT_YANG");
      }
      await trx
        .updateTable("characters")
        .set({ yang: sender.yang - params.yangAmount })
        .where("id", "=", sender.id)
        .execute();

      await trx
        .updateTable("characters")
        .set({ yang: receiver.yang + params.yangAmount })
        .where("id", "=", receiver.id)
        .execute();
    }

    let movedDefId: string | null = null;
    let movedQty = 0;

    if (params.itemInstanceId) {
      const item = await trx
        .selectFrom("character_items")
        .select(["id", "character_id", "item_def_id", "qty", "container"])
        .where("id", "=", params.itemInstanceId)
        .executeTakeFirst();

      if (!item || item.character_id !== sender.id || item.container !== "inventory") {
        throw new Error("ITEM_NOT_OWNED");
      }

      const upd = await trx
        .updateTable("character_items")
        .set({
          character_id: receiver.id,
          updated_at: new Date().toISOString(),
        })
        .where("id", "=", item.id)
        .where("character_id", "=", sender.id)
        .executeTakeFirst();

      if (Number(upd.numUpdatedRows) !== 1) {
        throw new Error("ITEM_CONCURRENT_MODIFICATION");
      }

      movedDefId = item.item_def_id;
      movedQty = item.qty;
    }

    const ledgerId = randomUUID();
    await trx
      .insertInto("economy_ledger")
      .values({
        id: ledgerId,
        tx_type: params.txType ?? "TRADE",
        from_char_id: sender.id,
        to_char_id: receiver.id,
        yang_delta: params.yangAmount,
        item_instance_id: params.itemInstanceId ?? null,
        item_def_id: movedDefId,
        item_qty: movedQty,
        metadata_json: JSON.stringify(params.metadata ?? {}),
      })
      .execute();

    return { ledgerId };
  });
}

export async function getLedgerEntriesForChar(
  db: Kysely<AetheriaDatabase>,
  charId: string
): Promise<EconomyLedgerRow[]> {
  return db
    .selectFrom("economy_ledger")
    .selectAll()
    .where((eb) => eb.or([eb("from_char_id", "=", charId), eb("to_char_id", "=", charId)]))
    .orderBy("created_at", "asc")
    .execute();
}
