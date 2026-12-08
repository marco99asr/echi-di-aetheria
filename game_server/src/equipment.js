/**
 * Equipment Grid & Authoritative Stat Recalculation Engine for "Echi di Aetheria"
 * Tracks equipped items across 8 slots and computes net combat attributes.
 */

import { SocketEngine } from './sockets.js';

export const EQUIPMENT_SLOTS = [
  'weapon',
  'armor',
  'helmet',
  'shield',
  'shoes',
  'necklace',
  'bracelet',
  'earrings'
];

export class EquipmentEngine {
  /**
   * Initializes or returns the player's equipped items map.
   */
  static getPlayerEquipment(player) {
    if (!player.equipment) {
      player.equipment = {
        weapon: null,
        armor: null,
        helmet: null,
        shield: null,
        shoes: null,
        necklace: null,
        bracelet: null,
        earrings: null
      };
    }
    return player.equipment;
  }

  /**
   * Equips an item from the player's inventory into the designated slot.
   */
  static equipItem(player, slotIndex, database) {
    const inv = database.getInventory(player.characterId);
    const item = inv.find(s => s.slotIndex === slotIndex);
    if (!item) {
      return { success: false, reason: 'Nessun oggetto trovato nello slot inventario' };
    }

    // Determine equipment slot type
    let targetSlot = item.slotType || 'weapon';
    if (item.itemId >= 100 && item.itemId < 200) targetSlot = 'weapon';
    else if (item.itemId === 501) targetSlot = 'armor';
    else if (item.itemId === 502) targetSlot = 'helmet';
    else if (item.itemId === 503) targetSlot = 'shield';
    else if (item.itemId === 504) targetSlot = 'shoes';

    const equip = this.getPlayerEquipment(player);
    const oldEquipped = equip[targetSlot];

    // Remove item from inventory
    const itemIdx = inv.indexOf(item);
    if (itemIdx !== -1) {
      inv.splice(itemIdx, 1);
    }

    // If an item was already equipped in that slot, put it back into inventory
    if (oldEquipped) {
      database.addInventoryItem(player.characterId, oldEquipped.itemId, oldEquipped.itemName, 1);
    }

    // Equip the new item
    equip[targetSlot] = item;
    if (typeof database.saveEquipment === 'function') {
      database.saveEquipment(player.characterId, equip);
    } else {
      database._save();
    }

    // Recalculate stats
    this.recalculateStats(player);

    return {
      success: true,
      slot: targetSlot,
      equippedItem: item,
      previousItem: oldEquipped,
      equipment: equip,
      stats: this.getStatsSummary(player)
    };
  }

  /**
   * Unequips an item from the specified equipment slot and moves it back to inventory.
   */
  static unequipItem(player, slotName, database) {
    const equip = this.getPlayerEquipment(player);
    const item = equip[slotName];
    if (!item) {
      return { success: false, reason: 'Nessun oggetto equipaggiato in questo slot' };
    }

    const freeSlot = database.addInventoryItem(player.characterId, item.itemId, item.itemName, 1);
    if (freeSlot === null) {
      return { success: false, reason: 'Inventario pieno, impossibile disequipaggiare' };
    }

    equip[slotName] = null;
    if (typeof database.saveEquipment === 'function') {
      database.saveEquipment(player.characterId, equip);
    } else {
      database._save();
    }

    this.recalculateStats(player);

    return {
      success: true,
      slot: slotName,
      unequippedItem: item,
      equipment: equip,
      stats: this.getStatsSummary(player)
    };
  }

  /**
   * Recalculates all derived combat stats for the player.
   */
  static recalculateStats(player) {
    const equip = this.getPlayerEquipment(player);

    let gearAttack = 0;
    let gearDefense = 0;
    let gearSpeed = 0;
    let bonusCrit = 0.05; // 5% baseline
    let bonusPierce = 0.03; // 3% baseline

    for (const [slot, item] of Object.entries(equip)) {
      if (!item) continue;

      // Extract upgrade level bonus
      let upgLevel = 0;
      const match = item.itemName ? item.itemName.match(/\+(\d+)$/) : null;
      if (match) upgLevel = parseInt(match[1], 10);

      // Base item attack / defense
      if (slot === 'weapon') {
        const baseAtk = item.minAttack || 20;
        gearAttack += baseAtk + (upgLevel * 8);
      } else if (slot === 'armor') {
        const baseDef = item.defense || 25;
        gearDefense += baseDef + (upgLevel * 6);
      } else if (slot === 'helmet') {
        gearDefense += (item.defense || 12) + (upgLevel * 3);
      } else if (slot === 'shield') {
        gearDefense += (item.defense || 18) + (upgLevel * 4);
      } else if (slot === 'shoes') {
        gearDefense += (item.defense || 6) + (upgLevel * 2);
        gearSpeed += (item.speedBonus || 0.8);
      }

      // Add socketed spirit stone bonuses
      const stoneBonuses = SocketEngine.getBonuses(item);
      bonusCrit += stoneBonuses.critRate;
      bonusPierce += stoneBonuses.pierceRate;
      gearSpeed += stoneBonuses.speedBonus;
      gearDefense += stoneBonuses.defenseBonus;
    }

    // Formula: Total Attack = (STR * 1.5) + (DEX * 0.5) + gearAttack
    player.attackPower = Math.round((player.statStr * 1.5) + (player.statDex * 0.5) + gearAttack);

    // Formula: Total Defense = (CON * 0.8) + gearDefense
    player.defensePower = Math.round((player.statCon * 0.8) + gearDefense);

    // Speed
    player.moveSpeed = 5.0 + gearSpeed;

    // Crit & Pierce
    player.critChance = Math.min(1.0, bonusCrit);
    player.pierceChance = Math.min(1.0, bonusPierce);

    return {
      attackPower: player.attackPower,
      defensePower: player.defensePower,
      moveSpeed: player.moveSpeed,
      critChance: player.critChance,
      pierceChance: player.pierceChance
    };
  }

  static getStatsSummary(player) {
    return {
      level: player.level,
      hp: player.hp,
      maxHp: player.maxHp,
      mp: player.currentMp,
      maxMp: player.maxMp,
      attackPower: player.attackPower,
      defensePower: player.defensePower,
      moveSpeed: player.moveSpeed,
      critChance: player.critChance,
      pierceChance: player.pierceChance
    };
  }
}
