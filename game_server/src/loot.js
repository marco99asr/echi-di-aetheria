/**
 * Data-driven loot engine for "Echi di Aetheria".
 *
 * Reads the machine-generated `docs/drops.json` catalog so every mob created by
 * the autonomous studio is actually farmable. Falls back to a small default
 * table when the catalog is missing/corrupted, keeping the server bootable.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PROJECT_ROOT = path.join(__dirname, '..', '..');

export class LootTable {
  constructor(rootDir = PROJECT_ROOT) {
    this.rootDir = rootDir;
    this.tables = {};
    this.items = new Map();
    this.loadedAt = 0;
    this.reload();
  }

  reload() {
    const dropsPath = path.join(this.rootDir, 'docs', 'drops.json');
    const itemsPath = path.join(this.rootDir, 'docs', 'items.json');

    if (fs.existsSync(itemsPath)) {
      try {
        const items = JSON.parse(fs.readFileSync(itemsPath, 'utf8'));
        this.items = new Map(items.map((item) => [item.id, item]));
      } catch (err) {
        console.warn(`[LootTable] items.json non leggibile: ${err.message}`);
      }
    }

    if (fs.existsSync(dropsPath)) {
      try {
        const data = JSON.parse(fs.readFileSync(dropsPath, 'utf8'));
        this.tables = data.tables && typeof data.tables === 'object' ? data.tables : {};
      } catch (err) {
        console.warn(`[LootTable] drops.json non leggibile: ${err.message}`);
        this.tables = {};
      }
    } else {
      this.tables = {};
    }
    this.loadedAt = Date.now();
  }

  /**
   * Rolls the loot table of a mob.
   * @param {number} mobTemplateId - docs/mobs.json id (e.g. 101)
   * @param {number} level - mob level, used by the fallback table
   * @returns {Array<{item_id:number,item_name:string,count:number}>}
   */
  roll(mobTemplateId, level = 1) {
    const key = `mob_${mobTemplateId}`;
    let table = this.tables[key];
    if (!Array.isArray(table) || table.length === 0) {
      // Deterministic fallback: a usable potion for every monster.
      const fallbackItem = this.items.get(10) ? 10 : (this.items.keys().next().value ?? null);
      table = fallbackItem === null
        ? []
        : [{ item_id: fallbackItem, chance: 0.25, min: 1, max: 1 }];
    }

    const rolls = [];
    for (const entry of table) {
      if (!entry || typeof entry.item_id !== 'number') continue;
      const chance = Math.max(0, Math.min(1, Number(entry.chance ?? 0.2)));
      if (Math.random() > chance) continue;
      const min = Math.max(1, Number(entry.min ?? 1));
      const max = Math.max(min, Number(entry.max ?? min));
      const count = min + Math.floor(Math.random() * (max - min + 1));
      const item = this.items.get(entry.item_id);
      rolls.push({
        item_id: entry.item_id,
        item_name: item ? item.name : `Oggetto #${entry.item_id}`,
        count,
      });
    }
    return rolls;
  }

  summary() {
    const tables = Object.keys(this.tables).length;
    const entries = Object.values(this.tables).reduce(
      (total, table) => total + (Array.isArray(table) ? table.length : 0),
      0,
    );
    return { tables, entries, items: this.items.size };
  }
}
