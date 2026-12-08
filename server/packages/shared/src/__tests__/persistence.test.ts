import { afterEach, beforeEach, describe, expect, it } from "vitest";
import {
  createDatabase,
  getLedgerEntriesForChar,
  grantItemWithLedger,
  loadCharacterState,
  runMigrations,
  saveCharacterSnapshot,
  transferYangAndItemAtomic,
  type AetheriaDatabase,
  type DatabaseHandle,
} from "../db/index.js";

describe("@aetheria/shared persistence & anti-dupe economy_ledger (S05)", () => {
  let db: DatabaseHandle<AetheriaDatabase>;

  async function seedTwoCharacters(): Promise<{ charA: string; charB: string }> {
    const accId = "acc_test_s05";
    await db.db
      .insertInto("accounts")
      .values({
        id: accId,
        email: "s05@aetheria.gg",
        username: "TraderOne",
        password_hash: "scrypt$00$00",
        role: "player",
        last_login_at: null,
      })
      .execute();

    const charA = "char_a_s05";
    const charB = "char_b_s05";
    await db.db
      .insertInto("characters")
      .values([
        {
          id: charA,
          account_id: accId,
          name: "Kaelen",
          race_id: "hanren",
          class_id: "warrior",
          kingdom: "solaris",
          level: 1,
          xp: 0,
          yang: 1000,
          hp: 680,
          mp: 220,
          vit: 12,
          intel: 5,
          str: 14,
          dex: 7,
          zone_id: "village_solaris_1",
          pos_x: 0,
          pos_y: 0,
          pos_z: 0,
          deleted_at: null,
        },
        {
          id: charB,
          account_id: accId,
          name: "Lyra",
          race_id: "sylvae",
          class_id: "ninja",
          kingdom: "kharun",
          level: 1,
          xp: 0,
          yang: 200,
          hp: 540,
          mp: 260,
          vit: 9,
          intel: 6,
          str: 10,
          dex: 15,
          zone_id: "village_kharun_1",
          pos_x: 0,
          pos_y: 0,
          pos_z: 0,
          deleted_at: null,
        },
      ])
      .execute();

    return { charA, charB };
  }

  beforeEach(async () => {
    db = createDatabase<AetheriaDatabase>({ inMemory: true });
    await runMigrations(db.db);
  });

  afterEach(async () => {
    await db.close();
  });

  it("persists character snapshots and grants items with immutable economy_ledger entries", async () => {
    const { charA } = await seedTwoCharacters();

    const ok = await saveCharacterSnapshot(db.db, {
      charId: charA,
      zoneId: "valley_serpents",
      posX: 42.5,
      posY: 1.2,
      posZ: -18.75,
      hp: 610,
      xp: 350,
    });
    expect(ok).toBe(true);

    const granted = await grantItemWithLedger(db.db, {
      charId: charA,
      itemDefId: "sword_broad",
      qty: 1,
      upgradeLevel: 4,
      yangDelta: 250,
      txType: "LOOT",
      metadata: { source: "monolith_sorrow" },
    });
    expect(granted.itemId).toBeTruthy();

    const state = await loadCharacterState(db.db, charA);
    expect(state?.character.zone_id).toBe("valley_serpents");
    expect(state?.character.pos_x).toBeCloseTo(42.5, 4);
    expect(state?.character.yang).toBe(1250);
    expect(state?.items).toHaveLength(1);
    expect(state?.items[0]?.item_def_id).toBe("sword_broad");
    expect(state?.items[0]?.upgrade_level).toBe(4);

    const ledger = await getLedgerEntriesForChar(db.db, charA);
    expect(ledger).toHaveLength(1);
    expect(ledger[0]?.tx_type).toBe("LOOT");
    expect(ledger[0]?.yang_delta).toBe(250);
  });

  it("executes ACID anti-dupe transfers and rolls back completely on failure", async () => {
    const { charA, charB } = await seedTwoCharacters();

    const { itemId } = await grantItemWithLedger(db.db, {
      charId: charA,
      itemDefId: "armor_black_steel",
      qty: 1,
      upgradeLevel: 7,
      txType: "LOOT",
    });

    // 1. Insufficient Yang -> must roll back completely (item NOT transferred, Yang unchanged)
    await expect(
      transferYangAndItemAtomic(db.db, {
        fromCharId: charA,
        toCharId: charB,
        yangAmount: 999_999,
        itemInstanceId: itemId,
      })
    ).rejects.toThrow("INSUFFICIENT_YANG");

    const stateAAfterFail = await loadCharacterState(db.db, charA);
    const stateBAfterFail = await loadCharacterState(db.db, charB);
    expect(stateAAfterFail?.character.yang).toBe(1000);
    expect(stateBAfterFail?.character.yang).toBe(200);
    expect(stateAAfterFail?.items.map((i) => i.id)).toEqual([itemId]);
    expect(stateBAfterFail?.items).toHaveLength(0);

    // 2. Valid atomic transfer of 300 Yang + item
    const { ledgerId } = await transferYangAndItemAtomic(db.db, {
      fromCharId: charA,
      toCharId: charB,
      yangAmount: 300,
      itemInstanceId: itemId,
      txType: "TRADE",
    });
    expect(ledgerId).toBeTruthy();

    const stateAAfterOk = await loadCharacterState(db.db, charA);
    const stateBAfterOk = await loadCharacterState(db.db, charB);
    expect(stateAAfterOk?.character.yang).toBe(700);
    expect(stateBAfterOk?.character.yang).toBe(500);
    expect(stateAAfterOk?.items).toHaveLength(0);
    expect(stateBAfterOk?.items.map((i) => i.id)).toEqual([itemId]);

    // 3. Anti-dupe: replaying transfer of the same itemInstanceId from A must fail atomically
    await expect(
      transferYangAndItemAtomic(db.db, {
        fromCharId: charA,
        toCharId: charB,
        yangAmount: 100,
        itemInstanceId: itemId,
      })
    ).rejects.toThrow("ITEM_NOT_OWNED");

    // Yang must remain rolled back (700 / 500)
    const finalA = await loadCharacterState(db.db, charA);
    const finalB = await loadCharacterState(db.db, charB);
    expect(finalA?.character.yang).toBe(700);
    expect(finalB?.character.yang).toBe(500);

    const ledgerB = await getLedgerEntriesForChar(db.db, charB);
    expect(ledgerB).toHaveLength(1);
    expect(ledgerB[0]?.tx_type).toBe("TRADE");
    expect(ledgerB[0]?.item_instance_id).toBe(itemId);
  });
});
