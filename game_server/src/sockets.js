/**
 * Spirit Stone (Pietre Spiritiche) Socketing Engine for "Echi di Aetheria"
 * Handles socket creation, spirit stone insertion, failure shard mechanics,
 * and socket cleaning with Ghost Scrolls (Papiro Spettrale).
 */

export const STONE_CATALOG = {
  301: { name: 'Pietra del Colpo Mortale +3', target: 'weapon', bonus: { critRate: 0.15 } },
  302: { name: 'Pietra della Perforazione +3', target: 'weapon', bonus: { pierceRate: 0.15 } },
  303: { name: 'Pietra della Frettolosita +3', target: 'armor', bonus: { speedBonus: 1.5 } },
  304: { name: 'Pietra della Difesa +3', target: 'armor', bonus: { defenseBonus: 35 } }
};

export const SHARD_ITEM_ID = 399; // Scheggia di Pietra

export class SocketEngine {
  /**
   * Initializes sockets for an item if not present.
   * @param {Object} item - Inventory item object
   * @param {number} maxSockets - Max socket count (default 2 or 3)
   */
  static ensureSockets(item, maxSockets = 2) {
    if (!Array.isArray(item.sockets)) {
      item.sockets = [];
      for (let i = 0; i < maxSockets; i++) {
        item.sockets.push({ index: i, state: 'EMPTY', stoneId: null, stoneName: null, bonus: {} });
      }
    }
    return item.sockets;
  }

  /**
   * Attempts to insert a spirit stone into an item.
   * @param {Object} item - The gear item receiving the stone
   * @param {number} stoneItemId - ID of the spirit stone being inserted
   * @param {number|null} forceRoll - Optional deterministic roll for testing (0..100)
   */
  static insertStone(item, stoneItemId, forceRoll = null) {
    const stoneDef = STONE_CATALOG[stoneItemId];
    if (!stoneDef) {
      return { success: false, reason: 'Pietra Spiritica non riconosciuta' };
    }

    this.ensureSockets(item, item.maxSockets || 2);

    // Find first empty socket
    const emptySocket = item.sockets.find(s => s.state === 'EMPTY');
    if (!emptySocket) {
      return { success: false, reason: 'Nessun castone libero disponibile sull\'oggetto' };
    }

    // Verify gear compatibility
    const itemType = (item.slotType || item.type || 'weapon').toLowerCase();
    if (stoneDef.target === 'weapon' && itemType !== 'weapon') {
      return { success: false, reason: 'Questa pietra puo essere incastonata solo su un\'arma' };
    }
    if (stoneDef.target === 'armor' && itemType !== 'armor' && itemType !== 'chest') {
      return { success: false, reason: 'Questa pietra puo essere incastonata solo su una corazza' };
    }

    // Success rate: 50%
    const roll = forceRoll !== null ? forceRoll : Math.random() * 100.0;
    const isSuccess = roll < 50.0;

    if (isSuccess) {
      emptySocket.state = 'OCCUPIED';
      emptySocket.stoneId = stoneItemId;
      emptySocket.stoneName = stoneDef.name;
      emptySocket.bonus = { ...stoneDef.bonus };

      return {
        success: true,
        status: 'SUCCESS',
        socketIndex: emptySocket.index,
        stoneName: stoneDef.name,
        bonus: emptySocket.bonus,
        sockets: item.sockets,
        message: `La Pietra Spiritica si e legata armoniosamente all'oggetto!`
      };
    } else {
      emptySocket.state = 'BROKEN';
      emptySocket.stoneId = SHARD_ITEM_ID;
      emptySocket.stoneName = 'Scheggia di Pietra';
      emptySocket.bonus = {};

      return {
        success: true,
        status: 'BROKEN',
        socketIndex: emptySocket.index,
        stoneName: 'Scheggia di Pietra',
        sockets: item.sockets,
        message: `La Pietra Spiritica si e infranta lasciando una scheggia nel castone!`
      };
    }
  }

  /**
   * Cleans all broken shards from an item using a Ghost Scroll (Papiro Spettrale).
   * @param {Object} item - The gear item
   */
  static cleanShards(item) {
    this.ensureSockets(item);
    let cleanedCount = 0;
    for (const s of item.sockets) {
      if (s.state === 'BROKEN') {
        s.state = 'EMPTY';
        s.stoneId = null;
        s.stoneName = null;
        s.bonus = {};
        cleanedCount++;
      }
    }

    return {
      success: true,
      cleanedCount,
      sockets: item.sockets,
      message: cleanedCount > 0
        ? `Il Papiro Spettrale ha dissolto ${cleanedCount} scheggia/e dai castoni!`
        : `Nessuna scheggia da ripulire nell'oggetto.`
    };
  }

  /**
   * Sums all active stone bonuses on an item.
   */
  static getBonuses(item) {
    const total = {
      critRate: 0,
      pierceRate: 0,
      speedBonus: 0,
      defenseBonus: 0
    };
    if (!item || !Array.isArray(item.sockets)) return total;

    for (const s of item.sockets) {
      if (s.state === 'OCCUPIED' && s.bonus) {
        if (s.bonus.critRate) total.critRate += s.bonus.critRate;
        if (s.bonus.pierceRate) total.pierceRate += s.bonus.pierceRate;
        if (s.bonus.speedBonus) total.speedBonus += s.bonus.speedBonus;
        if (s.bonus.defenseBonus) total.defenseBonus += s.bonus.defenseBonus;
      }
    }
    return total;
  }
}
