import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

export class GameDatabase {
  constructor(storagePath = null) {
    this.storagePath = storagePath || path.join(__dirname, '..', 'game_state.json');
    this.state = {
      accounts: {},
      characters: {},
      inventories: {}, // charId -> array of slots
      equipment: {},   // charId -> { weapon, armor, helmet, shield, shoes, necklace, bracelet, earrings }
      nextCharId: 1
    };
    if (this.storagePath !== ':memory:') {
      this._load();
    }
  }

  _load() {
    if (this.storagePath === ':memory:') return;
    const candidates = [this.storagePath, `${this.storagePath}.bak`];
    for (const filePath of candidates) {
      if (!fs.existsSync(filePath)) continue;
      try {
        const raw = fs.readFileSync(filePath, 'utf8');
        const parsed = JSON.parse(raw);
        if (parsed && typeof parsed === 'object') {
          this.state = {
            accounts: parsed.accounts || {},
            characters: parsed.characters || {},
            inventories: parsed.inventories || {},
            equipment: parsed.equipment || {},
            nextCharId: parsed.nextCharId || 1
          };
          return;
        }
      } catch (err) {
        console.warn(`[Database] Could not read ${filePath}: ${err.message}`);
      }
    }
  }

  _save() {
    if (this.storagePath === ':memory:') return;
    try {
      const payload = JSON.stringify(this.state, null, 2);
      const tmpPath = `${this.storagePath}.tmp`;
      const bakPath = `${this.storagePath}.bak`;

      fs.writeFileSync(tmpPath, payload, 'utf8');
      if (fs.existsSync(this.storagePath)) {
        try {
          fs.copyFileSync(this.storagePath, bakPath);
        } catch {
          // Non-fatal if backup copy cannot be refreshed
        }
      }
      fs.renameSync(tmpPath, this.storagePath);
    } catch (err) {
      console.error(`[Database] Failed to save state atomically: ${err.message}`);
    }
  }

  getOrCreateCharacter(username, characterName) {
    const existing = Object.values(this.state.characters).find(
      c => c.name.toLowerCase() === characterName.toLowerCase()
    );
    if (existing) {
      return existing;
    }

    const charId = this.state.nextCharId++;
    const newChar = {
      id: charId,
      accountUsername: username,
      name: characterName,
      classType: 'BLADE_WARRIOR',
      level: 1,
      exp: 0,
      yang: 1000,
      statStr: 16,
      statDex: 12,
      statInt: 5,
      statCon: 15,
      currentHp: 750,
      maxHp: 750,
      currentMp: 250,
      maxMp: 250,
      posX: 0.0,
      posY: 0.0,
      posZ: 0.0,
      rotationY: 0.0
    };

    this.state.characters[charId] = newChar;

    // Starter items: Starter Blade +0 and 10 Crimson Health Elixirs
    this.state.inventories[charId] = [
      { slotIndex: 0, itemId: 101, itemName: 'Lama del Recluta +0', count: 1 },
      { slotIndex: 1, itemId: 10, itemName: 'Elisir di Vitalita (P)', count: 10 }
    ];
    this.state.equipment[charId] = {
      weapon: null,
      armor: null,
      helmet: null,
      shield: null,
      shoes: null,
      necklace: null,
      bracelet: null,
      earrings: null
    };

    this._save();
    return newChar;
  }

  getInventory(characterId) {
    return this.state.inventories[characterId] || [];
  }

  getEquipment(characterId) {
    if (!this.state.equipment) this.state.equipment = {};
    if (!this.state.equipment[characterId]) {
      this.state.equipment[characterId] = {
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
    return this.state.equipment[characterId];
  }

  saveEquipment(characterId, equipmentMap) {
    if (!this.state.equipment) this.state.equipment = {};
    this.state.equipment[characterId] = { ...equipmentMap };
    this._save();
  }

  addInventoryItem(characterId, itemId, itemName, count = 1) {
    const inv = this.state.inventories[characterId] || [];

    // Check stackable item (Yang, Potions)
    const existing = inv.find(slot => slot.itemId === itemId);
    if (existing && [1, 10, 20].includes(itemId)) {
      existing.count += count;
      this._save();
      return existing.slotIndex;
    }

    // Find free slot between 0 and 19
    const occupied = new Set(inv.map(s => s.slotIndex));
    let freeSlot = -1;
    for (let s = 0; s < 20; s++) {
      if (!occupied.has(s)) {
        freeSlot = s;
        break;
      }
    }

    if (freeSlot !== -1) {
      inv.push({
        slotIndex: freeSlot,
        itemId,
        itemName,
        count
      });
      this.state.inventories[characterId] = inv;
      this._save();
      return freeSlot;
    }

    return null; // Inventory full
  }

  updateCharacterStats(characterId, stats) {
    const char = this.state.characters[characterId];
    if (char) {
      Object.assign(char, stats);
      this._save();
    }
  }
}
