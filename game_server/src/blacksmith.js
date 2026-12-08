export class BlacksmithEngine {
  static UPGRADE_RATES = [
    { level: 0, target: 1, chance: 100, cost: 1000 },
    { level: 1, target: 2, chance: 100, cost: 2000 },
    { level: 2, target: 3, chance: 100, cost: 4000 },
    { level: 3, target: 4, chance: 90, cost: 8000 },
    { level: 4, target: 5, chance: 80, cost: 15000 },
    { level: 5, target: 6, chance: 70, cost: 30000 },
    { level: 6, target: 7, chance: 50, cost: 65000 },
    { level: 7, target: 8, chance: 35, cost: 120000 },
    { level: 8, target: 9, chance: 20, cost: 250000 }
  ];

  static upgradeItem(player, slotIndex, useBlessedScroll = false, database) {
    const inv = database.getInventory(player.characterId);
    const item = inv.find(s => s.slotIndex === slotIndex);

    if (!item) {
      return { success: false, status: 'FAILED_NO_ITEM', reason: 'Nessun oggetto nello slot specificato' };
    }

    // Extract level from name: e.g. "Lama del Recluta +0" or default 0
    let currentLevel = 0;
    const match = item.itemName.match(/\+(\d+)$/);
    if (match) {
      currentLevel = parseInt(match[1], 10);
    }

    if (currentLevel >= 9) {
      return { success: false, status: 'FAILED_MAX_LEVEL', reason: 'L oggetto ha già raggiunto il livello massimo (+9)' };
    }

    const rule = this.UPGRADE_RATES[currentLevel];
    if (!rule) {
      return { success: false, status: 'FAILED_NO_RULE', reason: 'Regola di upgrade non definita' };
    }

    if (player.yang < rule.cost) {
      return { success: false, status: 'FAILED_INSUFFICIENT_YANG', reason: `Yang insufficienti (richiesti: ${rule.cost} Yang)` };
    }

    // Deduct cost
    player.yang -= rule.cost;

    const roll = Math.random() * 100.0;
    const isSuccess = roll <= rule.chance;

    if (isSuccess) {
      const nextLevel = currentLevel + 1;
      const baseName = item.itemName.replace(/\+\d+$/, '').trim();
      item.itemName = `${baseName} +${nextLevel}`;
      database._save();

      return {
        success: true,
        status: 'SUCCESS',
        slotIndex,
        itemId: item.itemId,
        itemName: item.itemName,
        newLevel: nextLevel,
        remainingYang: player.yang,
        message: `La forgia e fiammeggiata! L oggetto e ora ${item.itemName}!`
      };
    } else {
      if (useBlessedScroll) {
        // Blessed Scroll protects from destruction and only downgrades 1 level
        const nextLevel = Math.max(0, currentLevel - 1);
        const baseName = item.itemName.replace(/\+\d+$/, '').trim();
        item.itemName = `${baseName} +${nextLevel}`;
        database._save();

        return {
          success: true,
          status: 'FAILED_DOWNGRADE',
          slotIndex,
          itemId: item.itemId,
          itemName: item.itemName,
          newLevel: nextLevel,
          remainingYang: player.yang,
          message: `Il Mastro Forgiatore ha fallito, ma il Papiro Consacrato ha protetto l'oggetto! (${item.itemName})`
        };
      } else {
        // Traditional met1n2 failure: DESTROY ITEM
        const index = inv.indexOf(item);
        if (index !== -1) {
          inv.splice(index, 1);
        }
        database._save();

        return {
          success: true,
          status: 'FAILED_DESTROYED',
          slotIndex,
          itemId: item.itemId,
          itemName: item.itemName,
          newLevel: 0,
          remainingYang: player.yang,
          message: `Il Mastro Forgiatore scuote la testa: la lama si e spezzata ed e andata distrutta!`
        };
      }
    }
  }
}
