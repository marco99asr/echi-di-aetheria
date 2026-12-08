import {
  PROTOCOL_VERSION,
  type ItemDef,
  type MobDef,
  type S2CLootDespawned,
  type S2CLootSpawned,
  type S2CUpgradeResult,
  type S2CVendorSold,
  type UpgradeRuleDef,
  type ValidatedGameData,
} from "@aetheria/shared";

export interface SimInventoryItem {
  instanceId: string;
  itemDefId: string;
  qty: number;
  upgradeLevel: number;
}

export interface GroundDrop {
  dropId: string;
  x: number;
  z: number;
  ownerEntityId: string | null;
  ownershipRemainingSec: number;
  despawnRemainingSec: number;
  itemDefId?: string;
  qty?: number;
  yangAmount?: number;
}

export interface EconomyActor {
  entityId: string;
  x: number;
  z: number;
  yang: number;
  isDead: boolean;
  inventory: Map<string, SimInventoryItem>;
}

export type EconomyEvent = S2CLootSpawned | S2CLootDespawned | S2CUpgradeResult | S2CVendorSold;

export class EconomySim {
  readonly drops = new Map<string, GroundDrop>();
  readonly itemDefs = new Map<string, ItemDef>();
  readonly upgradeRulesByFrom = new Map<number, UpgradeRuleDef>();
  readonly merchantPos: { x: number; z: number };
  private nextDropSeq = 1;
  private nextItemSeq = 1;

  constructor(
    private readonly gameData: ValidatedGameData,
    private readonly rng: () => number,
    merchantPos: { x: number; z: number } = { x: -9.4, z: -4.6 }
  ) {
    this.merchantPos = merchantPos;
    for (const it of gameData.items.items) {
      this.itemDefs.set(it.id, it);
    }
    for (const rule of gameData.upgradeTable.rules) {
      this.upgradeRulesByFrom.set(rule.from_level, rule);
    }
  }

  giveItem(
    actor: EconomyActor,
    itemDefId: string,
    qty: number = 1,
    upgradeLevel: number = 0
  ): SimInventoryItem | null {
    const def = this.itemDefs.get(itemDefId);
    if (!def || qty <= 0) return null;

    if (def.stackable) {
      for (const existing of actor.inventory.values()) {
        if (existing.itemDefId === itemDefId && existing.qty + qty <= def.max_stack) {
          existing.qty += qty;
          return existing;
        }
      }
    }

    const instanceId = `it_${this.nextItemSeq++}`;
    const created: SimInventoryItem = {
      instanceId,
      itemDefId,
      qty,
      upgradeLevel: Math.max(0, Math.min(9, upgradeLevel)),
    };
    actor.inventory.set(instanceId, created);
    return created;
  }

  countItemDef(actor: EconomyActor, itemDefId: string): number {
    let total = 0;
    for (const it of actor.inventory.values()) {
      if (it.itemDefId === itemDefId) {
        total += it.qty;
      }
    }
    return total;
  }

  consumeItemDef(actor: EconomyActor, itemDefId: string, qtyNeeded: number): boolean {
    if (this.countItemDef(actor, itemDefId) < qtyNeeded) {
      return false;
    }
    let remaining = qtyNeeded;
    for (const [instId, it] of Array.from(actor.inventory.entries())) {
      if (it.itemDefId !== itemDefId) continue;
      if (it.qty <= remaining) {
        remaining -= it.qty;
        actor.inventory.delete(instId);
      } else {
        it.qty -= remaining;
        remaining = 0;
      }
      if (remaining === 0) break;
    }
    return true;
  }

  spawnMobDrops(
    mobDef: MobDef,
    x: number,
    z: number,
    ownerEntityId: string
  ): S2CLootSpawned[] {
    const events: S2CLootSpawned[] = [];
    const ownershipSec = this.gameData.balance.economy.lootOwnershipSec;

    // 1. Yang drop
    const yangSpan = Math.max(0, mobDef.yang_max - mobDef.yang_min);
    const yangAmount = mobDef.yang_min + Math.floor(this.rng() * (yangSpan + 1));
    if (yangAmount > 0) {
      const dropId = `drop_${this.nextDropSeq++}`;
      const drop: GroundDrop = {
        dropId,
        x,
        z,
        ownerEntityId,
        ownershipRemainingSec: ownershipSec,
        despawnRemainingSec: 120,
        yangAmount,
      };
      this.drops.set(dropId, drop);
      events.push({
        v: PROTOCOL_VERSION,
        t: "LOOT_SPAWNED",
        dropId,
        x,
        z,
        ownerEntityId,
        yangAmount,
      });
    }

    // 2. Rolled item drops
    for (let i = 0; i < mobDef.loot_table.length; i++) {
      const entry = mobDef.loot_table[i]!;
      if (this.rng() <= entry.chance) {
        const qtySpan = Math.max(0, entry.max_qty - entry.min_qty);
        const qty = entry.min_qty + Math.floor(this.rng() * (qtySpan + 1));
        const angle = (Math.PI * 2 * i) / Math.max(1, mobDef.loot_table.length);
        const dx = Math.round((x + Math.cos(angle) * 1.4) * 1000) / 1000;
        const dz = Math.round((z + Math.sin(angle) * 1.4) * 1000) / 1000;
        const dropId = `drop_${this.nextDropSeq++}`;
        const drop: GroundDrop = {
          dropId,
          x: dx,
          z: dz,
          ownerEntityId,
          ownershipRemainingSec: ownershipSec,
          despawnRemainingSec: 120,
          itemDefId: entry.item_id,
          qty,
        };
        this.drops.set(dropId, drop);
        events.push({
          v: PROTOCOL_VERSION,
          t: "LOOT_SPAWNED",
          dropId,
          x: dx,
          z: dz,
          ownerEntityId,
          itemDefId: entry.item_id,
          qty,
        });
      }
    }

    return events;
  }

  tickDrops(dtSeconds: number): S2CLootDespawned[] {
    const expired: S2CLootDespawned[] = [];
    for (const [dropId, drop] of Array.from(this.drops.entries())) {
      if (drop.ownershipRemainingSec > 0) {
        drop.ownershipRemainingSec = Math.max(0, drop.ownershipRemainingSec - dtSeconds);
        if (drop.ownershipRemainingSec === 0) {
          drop.ownerEntityId = null;
        }
      }
      drop.despawnRemainingSec -= dtSeconds;
      if (drop.despawnRemainingSec <= 0) {
        this.drops.delete(dropId);
        expired.push({
          v: PROTOCOL_VERSION,
          t: "LOOT_DESPAWNED",
          dropId,
        });
      }
    }
    return expired;
  }

  pickupLoot(
    actor: EconomyActor,
    dropId: string,
    maxDistance: number = 4.5
  ): { ok: boolean; reason?: string; event?: S2CLootDespawned; pickedItemId?: string; pickedQty?: number } {
    if (actor.isDead) return { ok: false, reason: "PLAYER_DEAD" };
    const drop = this.drops.get(dropId);
    if (!drop) return { ok: false, reason: "DROP_NOT_FOUND" };

    if (drop.ownerEntityId !== null && drop.ownerEntityId !== actor.entityId) {
      return { ok: false, reason: "LOOT_OWNED_BY_OTHER" };
    }

    const dist = Math.hypot(drop.x - actor.x, drop.z - actor.z);
    if (dist > maxDistance) {
      return { ok: false, reason: "LOOT_TOO_FAR" };
    }

    if (drop.yangAmount && drop.yangAmount > 0) {
      actor.yang += drop.yangAmount;
    }
    if (drop.itemDefId && drop.qty && drop.qty > 0) {
      this.giveItem(actor, drop.itemDefId, drop.qty, 0);
    }

    this.drops.delete(dropId);
    return {
      ok: true,
      event: {
        v: PROTOCOL_VERSION,
        t: "LOOT_DESPAWNED",
        dropId,
        pickedByEntityId: actor.entityId,
      },
      pickedItemId: drop.itemDefId,
      pickedQty: drop.qty ?? 0,
    };
  }

  attemptUpgrade(
    actor: EconomyActor,
    itemInstanceId: string,
    useBlessedScroll: boolean
  ): { ok: boolean; reason?: string; event?: S2CUpgradeResult } {
    const item = actor.inventory.get(itemInstanceId);
    if (!item) return { ok: false, reason: "ITEM_NOT_FOUND" };

    const def = this.itemDefs.get(item.itemDefId);
    if (!def || (def.type !== "weapon" && def.type !== "armor")) {
      return { ok: false, reason: "ITEM_NOT_UPGRADEABLE" };
    }

    if (item.upgradeLevel >= this.gameData.upgradeTable.max_level) {
      return { ok: false, reason: "ALREADY_MAX_LEVEL" };
    }

    const rule = this.upgradeRulesByFrom.get(item.upgradeLevel);
    if (!rule) return { ok: false, reason: "NO_UPGRADE_RULE" };

    if (actor.yang < rule.yang_cost) {
      return { ok: false, reason: "INSUFFICIENT_YANG" };
    }

    for (const mat of rule.materials) {
      if (this.countItemDef(actor, mat.item_id) < mat.qty) {
        return { ok: false, reason: "INSUFFICIENT_MATERIALS" };
      }
    }

    const scrollId = this.gameData.upgradeTable.blessed_scroll_id;
    if (useBlessedScroll && this.countItemDef(actor, scrollId) < 1) {
      return { ok: false, reason: "MISSING_BLESSED_SCROLL" };
    }

    // Deduct costs atomically
    actor.yang -= rule.yang_cost;
    for (const mat of rule.materials) {
      this.consumeItemDef(actor, mat.item_id, mat.qty);
    }
    if (useBlessedScroll) {
      this.consumeItemDef(actor, scrollId, 1);
    }

    const fromLevel = item.upgradeLevel;
    const succeeded = this.rng() < rule.success_rate;
    let outcome: S2CUpgradeResult["outcome"];
    let toLevel = fromLevel;

    if (succeeded) {
      item.upgradeLevel = rule.to_level;
      toLevel = item.upgradeLevel;
      outcome = "SUCCESS";
    } else if (useBlessedScroll) {
      if (fromLevel > 0) {
        item.upgradeLevel = fromLevel - 1;
        toLevel = item.upgradeLevel;
        outcome = "DOWNGRADE";
      } else {
        outcome = "SAFE_FAIL";
      }
    } else if (rule.destroy_on_fail) {
      actor.inventory.delete(itemInstanceId);
      toLevel = 0;
      outcome = "DESTROYED";
    } else {
      outcome = "SAFE_FAIL";
    }

    return {
      ok: true,
      event: {
        v: PROTOCOL_VERSION,
        t: "UPGRADE_RESULT",
        itemInstanceId,
        itemDefId: item.itemDefId,
        outcome,
        fromLevel,
        toLevel,
        yangSpent: rule.yang_cost,
        remainingYang: actor.yang,
      },
    };
  }

  sellItemToMerchant(
    actor: EconomyActor,
    itemInstanceId: string,
    qty: number = 1
  ): { ok: boolean; reason?: string; event?: S2CVendorSold } {
    if (actor.isDead) return { ok: false, reason: "PLAYER_DEAD" };

    const dist = Math.hypot(actor.x - this.merchantPos.x, actor.z - this.merchantPos.z);
    if (dist > 8.0) {
      return { ok: false, reason: "MERCHANT_TOO_FAR" };
    }

    const item = actor.inventory.get(itemInstanceId);
    if (!item) return { ok: false, reason: "ITEM_NOT_FOUND" };
    if (!Number.isInteger(qty) || qty <= 0 || qty > item.qty) {
      return { ok: false, reason: "INVALID_QTY" };
    }

    const def = this.itemDefs.get(item.itemDefId);
    if (!def) return { ok: false, reason: "UNKNOWN_ITEM_DEF" };

    const yangGained = def.sell_value * qty;
    item.qty -= qty;
    if (item.qty <= 0) {
      actor.inventory.delete(itemInstanceId);
    }
    actor.yang += yangGained;

    return {
      ok: true,
      event: {
        v: PROTOCOL_VERSION,
        t: "VENDOR_SOLD",
        itemInstanceId,
        itemDefId: item.itemDefId,
        qtySold: qty,
        yangGained,
        remainingYang: actor.yang,
      },
    };
  }
}
