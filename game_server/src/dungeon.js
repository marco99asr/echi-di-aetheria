/**
 * Demon Tower (Torre dei Demoni) Dungeon Engine for "Echi di Aetheria"
 * Implements authoritative multi-floor instance progression, floor objectives,
 * boss encounters, and the Tower Blacksmith (Fabbro della Torre).
 */

export class DungeonFloor {
  constructor(floorNumber, name, objectiveDescription) {
    this.floorNumber = floorNumber;
    this.name = name;
    this.objectiveDescription = objectiveDescription;
    this.cleared = false;
    this.mobsRemaining = 0;
    this.monolithRemaining = false;
    this.bossRemaining = false;
  }
}

export class DemonTowerInstance {
  constructor(instanceId, players = []) {
    this.instanceId = instanceId;
    this.players = new Set(players); // Player entities inside this instance
    this.currentFloorNumber = 1;
    this.maxFloors = 4;
    this.state = 'IN_PROGRESS'; // 'IN_PROGRESS', 'FLOOR_CLEARED', 'COMPLETED', 'FAILED'
    this.timerSeconds = 300; // 5 minute countdown per floor
    this.towerBlacksmithUsed = new Set(); // Players who used their free tower upgrade

    this.floors = {
      1: new DungeonFloor(1, 'Atrio delle Anime Infestate', 'Elimina tutti gli 8 spiriti guardiani per sbloccare il portale.'),
      2: new DungeonFloor(2, 'Terrazza del Monolito Oscuro', 'Distruggi il Monolito Demoniaco prima dello scadere del tempo.'),
      3: new DungeonFloor(3, 'Corte del Re Demone', 'Sconfiggi il temibile Re Demone della Torre!'),
      4: new DungeonFloor(4, 'Santuario del Fabbro di Torre', 'Il Fabbro di Torre ti attende: forgia un oggetto con 100% di successo senza costi!')
    };

    this.initFloor(1);
  }

  getCurrentFloor() {
    return this.floors[this.currentFloorNumber];
  }

  initFloor(floorNum) {
    this.currentFloorNumber = floorNum;
    const floor = this.getCurrentFloor();
    floor.cleared = false;

    if (floorNum === 1) {
      floor.mobsRemaining = 8;
    } else if (floorNum === 2) {
      floor.monolithRemaining = true;
      floor.mobsRemaining = 4;
    } else if (floorNum === 3) {
      floor.bossRemaining = true;
      floor.mobsRemaining = 2;
    } else if (floorNum === 4) {
      // Reward floor: Tower Blacksmith appears
      floor.cleared = true;
      this.state = 'COMPLETED';
    }
  }

  onMobKilled() {
    const floor = this.getCurrentFloor();
    if (floor.mobsRemaining > 0) {
      floor.mobsRemaining--;
    }
    this.checkFloorCompletion();
  }

  onMonolithDestroyed() {
    const floor = this.getCurrentFloor();
    floor.monolithRemaining = false;
    this.checkFloorCompletion();
  }

  onBossDefeated() {
    const floor = this.getCurrentFloor();
    floor.bossRemaining = false;
    this.checkFloorCompletion();
  }

  checkFloorCompletion() {
    const floor = this.getCurrentFloor();
    if (floor.cleared) return;

    if (floor.floorNumber === 1 && floor.mobsRemaining === 0) {
      floor.cleared = true;
    } else if (floor.floorNumber === 2 && !floor.monolithRemaining && floor.mobsRemaining === 0) {
      floor.cleared = true;
    } else if (floor.floorNumber === 3 && !floor.bossRemaining) {
      floor.cleared = true;
    }

    if (floor.cleared) {
      this.state = 'FLOOR_CLEARED';
    }
  }

  ascendToNextFloor() {
    const floor = this.getCurrentFloor();
    if (!floor.cleared) {
      return { success: false, reason: 'Il piano corrente non e ancora stato completato!' };
    }

    if (this.currentFloorNumber < this.maxFloors) {
      this.initFloor(this.currentFloorNumber + 1);
      this.state = this.currentFloorNumber === 4 ? 'COMPLETED' : 'IN_PROGRESS';
      return {
        success: true,
        newFloor: this.currentFloorNumber,
        floorData: this.getCurrentFloor(),
        message: `La barriera si dissolve! Siete ascesi al Piano ${this.currentFloorNumber}: ${this.getCurrentFloor().name}!`
      };
    } else {
      return { success: false, reason: 'Avete gia raggiunto il vertice della Torre!' };
    }
  }

  /**
   * Tower Blacksmith upgrade: 100% success rate, 0 Yang cost, no destruction.
   */
  towerBlacksmithUpgrade(player, slotIndex, database) {
    if (this.currentFloorNumber !== 4) {
      return { success: false, reason: 'Il Fabbro di Torre appare solo al 4° piano!' };
    }
    if (this.towerBlacksmithUsed.has(player.characterId)) {
      return { success: false, reason: 'Hai gia utilizzato la grazia del Fabbro di Torre in questa scalata!' };
    }

    const inv = database.getInventory(player.characterId);
    const item = inv.find(s => s.slotIndex === slotIndex);
    if (!item) {
      return { success: false, reason: 'Nessun oggetto trovato nello slot indicato' };
    }

    let currentLevel = 0;
    const match = item.itemName.match(/\+(\d+)$/);
    if (match) currentLevel = parseInt(match[1], 10);

    if (currentLevel >= 9) {
      return { success: false, reason: 'L oggetto e gia al livello massimo (+9)!' };
    }

    const nextLevel = currentLevel + 1;
    const baseName = item.itemName.replace(/\+\d+$/, '').trim();
    item.itemName = `${baseName} +${nextLevel}`;
    database._save();

    this.towerBlacksmithUsed.add(player.characterId);

    return {
      success: true,
      status: 'SUCCESS',
      slotIndex,
      itemId: item.itemId,
      itemName: item.itemName,
      newLevel: nextLevel,
      message: `Il Fabbro di Torre solleva il suo martello dorato: ${item.itemName} forgiato con successo senza alcun costo!`
    };
  }
}
