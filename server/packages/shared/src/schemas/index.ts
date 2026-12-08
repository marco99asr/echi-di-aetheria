import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { BalanceConfigSchema, type BalanceConfig } from "./balance.schema.js";
import {
  ClassesFileSchema,
  RacesFileSchema,
  type ClassesFile,
  type RacesFile,
} from "./character.schema.js";
import { EventsFileSchema, type EventsFile } from "./event.schema.js";
import { ItemsFileSchema, type ItemsFile } from "./item.schema.js";
import { LootTablesFileSchema, type LootTablesFile } from "./loot-table.schema.js";
import { MobsFileSchema, type MobsFile } from "./mob.schema.js";
import { NpcsFileSchema, type NpcsFile } from "./npc.schema.js";
import {
  ZoneSpawnsFileSchema,
  type ZoneSpawnsFile,
} from "./zone-spawns.schema.js";
import { QuestsFileSchema, type QuestsFile } from "./quest.schema.js";
import { GatesFileSchema, type GatesFile } from "./gate.schema.js";
import { SkillsFileSchema, type SkillsFile } from "./skill.schema.js";
import { UpgradeTableFileSchema, type UpgradeTableFile } from "./upgrade.schema.js";
import { XpTableFileSchema, type XpTableFile } from "./xp-table.schema.js";
import { ZonesFileSchema, type ZonesFile } from "./zone.schema.js";

export * from "./item.schema.js";
export * from "./mob.schema.js";
export * from "./skill.schema.js";
export * from "./character.schema.js";
export * from "./loot-table.schema.js";
export * from "./zone.schema.js";
export * from "./npc.schema.js";
export * from "./zone-spawns.schema.js";
export * from "./quest.schema.js";
export * from "./gate.schema.js";
export * from "./xp-table.schema.js";
export * from "./upgrade.schema.js";
export * from "./event.schema.js";
export * from "./balance.schema.js";

export interface ValidatedGameData {
  items: ItemsFile;
  mobs: MobsFile;
  skills: SkillsFile;
  upgradeTable: UpgradeTableFile;
  classes: ClassesFile;
  races: RacesFile;
  lootTables: LootTablesFile;
  zones: ZonesFile;
  npcs: NpcsFile;
  zoneSpawns: ZoneSpawnsFile;
  quests: QuestsFile;
  gates: GatesFile;
  xpTable: XpTableFile;
  events: EventsFile;
  balance: BalanceConfig;
}

function readJson(filePath: string): unknown {
  const raw = fs.readFileSync(filePath, "utf-8");
  return JSON.parse(raw) as unknown;
}

export function getDefaultSharedDataDir(): string {
  const __filename = fileURLToPath(import.meta.url);
  const __dirname = path.dirname(__filename);
  // Works from both src/schemas/ and dist/schemas/
  return path.resolve(__dirname, "../../data");
}

export function loadAndValidateAllGameData(
  dataDir: string = getDefaultSharedDataDir()
): ValidatedGameData {
  const items = ItemsFileSchema.parse(readJson(path.join(dataDir, "items.json")));
  const mobs = MobsFileSchema.parse(readJson(path.join(dataDir, "mobs.json")));
  const skills = SkillsFileSchema.parse(readJson(path.join(dataDir, "skills.json")));
  const upgradeTable = UpgradeTableFileSchema.parse(
    readJson(path.join(dataDir, "upgrade_table.json"))
  );
  const classes = ClassesFileSchema.parse(readJson(path.join(dataDir, "classes.json")));
  const races = RacesFileSchema.parse(readJson(path.join(dataDir, "races.json")));
  const lootTables = LootTablesFileSchema.parse(readJson(path.join(dataDir, "loot_tables.json")));
  const zones = ZonesFileSchema.parse(readJson(path.join(dataDir, "zones.json")));
  const npcs = NpcsFileSchema.parse(readJson(path.join(dataDir, "npcs.json")));
  const zoneSpawns = ZoneSpawnsFileSchema.parse(
    readJson(path.join(dataDir, "zone_spawns.json"))
  );
  const quests = QuestsFileSchema.parse(readJson(path.join(dataDir, "quests.json")));
  const gates = GatesFileSchema.parse(readJson(path.join(dataDir, "gates.json")));
  const xpTable = XpTableFileSchema.parse(readJson(path.join(dataDir, "xp_table.json")));
  const events = EventsFileSchema.parse(readJson(path.join(dataDir, "events.json")));
  const balance = BalanceConfigSchema.parse(readJson(path.join(dataDir, "balance.json")));

  // Cross-reference integrity checks
  const itemIds = new Set(items.items.map((it) => it.id));
  if (!itemIds.has(upgradeTable.blessed_scroll_id)) {
    throw new Error(`Unknown blessed_scroll_id: ${upgradeTable.blessed_scroll_id}`);
  }
  for (const rule of upgradeTable.rules) {
    for (const mat of rule.materials) {
      if (!itemIds.has(mat.item_id)) {
        throw new Error(`Upgrade +${rule.from_level} references unknown item_id: ${mat.item_id}`);
      }
    }
  }
  for (const mob of mobs.mobs) {
    for (const drop of mob.loot_table) {
      if (!itemIds.has(drop.item_id)) {
        throw new Error(`Mob ${mob.id} references unknown loot item_id: ${drop.item_id}`);
      }
    }
  }
  for (const tbl of lootTables.tables) {
    for (const g of tbl.groups) {
      for (const entry of g.entries) {
        if (!itemIds.has(entry.item)) {
          throw new Error(`LootTable ${tbl.id} references unknown item: ${entry.item}`);
        }
      }
    }
    for (const rare of tbl.rare) {
      if (!itemIds.has(rare.item)) {
        throw new Error(`LootTable ${tbl.id} rare entry references unknown item: ${rare.item}`);
      }
    }
  }

  // NPC integrity: zones must exist, dialogue links must resolve within the NPC
  const zoneIds = new Set(zones.zones.map((z) => z.id));
  for (const npc of npcs.npcs) {
    if (!zoneIds.has(npc.zoneId)) {
      throw new Error(`NPC ${npc.id} references unknown zoneId: ${npc.zoneId}`);
    }
    const nodeIds = new Set(npc.dialogueNodes.map((n) => n.id));
    for (const node of npc.dialogueNodes) {
      for (const option of node.options) {
        if (!nodeIds.has(option.nextId)) {
          throw new Error(
            `NPC ${npc.id} node ${node.id} has option with unresolved nextId: ${option.nextId}`
          );
        }
      }
    }
  }

  // Spawn integrity: zones and mob defs must exist, ids unique
  const mobIds = new Set(mobs.mobs.map((m) => m.id));
  const spawnIds = new Set<string>();
  for (const spawn of zoneSpawns.spawns) {
    if (!zoneIds.has(spawn.zoneId)) {
      throw new Error(`Spawn ${spawn.id} references unknown zoneId: ${spawn.zoneId}`);
    }
    if (!mobIds.has(spawn.mobDefId)) {
      throw new Error(`Spawn ${spawn.id} references unknown mobDefId: ${spawn.mobDefId}`);
    }
    if (spawnIds.has(spawn.id)) {
      throw new Error(`Duplicate spawn id: ${spawn.id}`);
    }
    spawnIds.add(spawn.id);
  }

  for (const mob of mobs.mobs) {
    for (const waveMobId of mob.wave_mobs ?? []) {
      if (!mobIds.has(waveMobId)) {
        throw new Error(`Mob ${mob.id} wave references unknown mobDefId: ${waveMobId}`);
      }
    }
  }

  // Quest integrity: objectives and rewards must reference known mobs/items
  for (const quest of quests.quests) {
    if (
      (quest.objectiveType === "KILL_MOB" || quest.objectiveType === "DESTROY_MONOLITH") &&
      !mobIds.has(quest.targetId)
    ) {
      throw new Error(`Quest ${quest.id} references unknown mob target: ${quest.targetId}`);
    }
    if (quest.objectiveType === "COLLECT_ITEM" && !itemIds.has(quest.targetId)) {
      throw new Error(`Quest ${quest.id} references unknown collect item: ${quest.targetId}`);
    }
    if (quest.rewardItemDefId !== undefined && !itemIds.has(quest.rewardItemDefId)) {
      throw new Error(`Quest ${quest.id} references unknown reward item: ${quest.rewardItemDefId}`);
    }
  }

  // Gate integrity: biomeTag must reference a known zone, ids unique
  const gateIds = new Set<string>();
  for (const gate of gates.gates) {
    if (!zoneIds.has(gate.biomeTag)) {
      throw new Error(`Gate ${gate.id} references unknown biomeTag zone: ${gate.biomeTag}`);
    }
    if (gateIds.has(gate.id)) {
      throw new Error(`Duplicate gate id: ${gate.id}`);
    }
    gateIds.add(gate.id);
  }

  const classIds = new Set(classes.classes.map((c) => c.id));
  for (const sk of skills.skills) {
    if (!classIds.has(sk.class_id)) {
      throw new Error(`Skill ${sk.id} references unknown class_id: ${sk.class_id}`);
    }
  }

  return {
    items,
    mobs,
    skills,
    upgradeTable,
    classes,
    races,
    lootTables,
    zones,
    npcs,
    zoneSpawns,
    quests,
    gates,
    xpTable,
    events,
    balance,
  };
}
