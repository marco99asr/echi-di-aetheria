import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { loadAndValidateAllGameData } from "../schemas/index.js";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const SHARED_DATA_DIR = path.resolve(__dirname, "../../data");
const CLIENT_DATA_DIR = path.resolve(__dirname, "../../../../../game_client/data");

const EXPORTED_CLIENT_FILES = [
  "items.json",
  "mobs.json",
  "skills.json",
  "upgrade_table.json",
  "classes.json",
  "races.json",
  "zones.json",
  "npcs.json",
  "gates.json",
  "xp_table.json",
  "balance.json",
] as const;

describe("Aetheria Shared Game Data (ADR-003 & ADR-007)", () => {
  it("validates all 12 canonical JSON files and cross-references with Zod", () => {
    const data = loadAndValidateAllGameData(SHARED_DATA_DIR);

    expect(data.items.items.length).toBeGreaterThanOrEqual(15);
    expect(data.mobs.mobs.length).toBeGreaterThanOrEqual(6);
    expect(data.skills.skills.length).toBeGreaterThanOrEqual(7);
    expect(data.upgradeTable.max_level).toBe(9);
    expect(data.upgradeTable.rules).toHaveLength(9);
    expect(data.classes.classes.length).toBeGreaterThanOrEqual(4);
    expect(data.races.races.length).toBeGreaterThanOrEqual(3);
    expect(data.lootTables.tables.length).toBeGreaterThanOrEqual(3);
    expect(data.zones.zones.length).toBeGreaterThanOrEqual(4);
    expect(data.mobs.mobs.length).toBeGreaterThanOrEqual(13);
    // S13+: ogni villaggio coperto da campi di grind con pack multipli
    const villageSpawnCounts = ["village_solaris_1", "village_kharun_1", "village_lunaris_1"].map(
      (zoneId) =>
        data.zoneSpawns.spawns.filter((s) => s.zoneId === zoneId).length
    );
    for (const count of villageSpawnCounts) {
      expect(count).toBeGreaterThanOrEqual(4);
    }
    // Ogni Monolito ha almeno una variante presente in ogni villaggio
    for (const zoneId of ["village_solaris_1", "village_kharun_1", "village_lunaris_1"]) {
      const hasMonolith = data.zoneSpawns.spawns.some(
        (s) => s.zoneId === zoneId && data.mobs.mobs.find((m) => m.id === s.mobDefId)?.archetype === "metin_stone"
      );
      expect(hasMonolith).toBe(true);
    }
    expect(data.npcs.npcs.length).toBeGreaterThanOrEqual(12);
    // S13: ogni villaggio di partenza ha i 4 NPC funzionali del GDD cap. 09
    for (const villageZone of [
      "village_solaris_1",
      "village_kharun_1",
      "village_lunaris_1",
    ]) {
      const rolesForVillage = data.npcs.npcs
        .filter((npc) => npc.zoneId === villageZone)
        .map((npc) => npc.role)
        .sort();
      expect(rolesForVillage).toEqual(
        expect.arrayContaining(["blacksmith", "alchemist", "instructor", "guard"])
      );
    }
    expect(data.xpTable.maxLevel).toBe(150);
    expect(data.xpTable.fastCapLevel).toBe(50);
    expect(data.quests.quests.length).toBeGreaterThanOrEqual(6);
    // Le quest storiche restano referenziabili dai test esistenti
    const questIds = data.quests.quests.map((q) => q.id);
    expect(questIds).toContain("q_village_beasts");
    expect(questIds).toContain("q_shatter_monolith");
    expect(data.events.events.length).toBeGreaterThanOrEqual(3);
  });

  it("enforces Click-to-Move without WASD, QWER+1234 skills, and zero Pay-to-Win", () => {
    const data = loadAndValidateAllGameData(SHARED_DATA_DIR);

    expect(data.balance.controls.primaryMovement).toBe("CLICK_TO_MOVE");
    expect(data.balance.controls.allowWasdMovement).toBe(false);
    expect(data.balance.controls.cameraOrbitButton).toBe("RIGHT_MOUSE");
    expect(data.balance.controls.skillHotkeys).toEqual(
      expect.arrayContaining(["1", "2", "3", "4", "Q", "W", "E", "R"])
    );
    expect(data.balance.controls.quickbarHotkeys).toEqual(["F1", "F2", "F3", "F4"]);
    expect(data.balance.economy.shopAllowsCombatStats).toBe(false);
  });

  it("contains zero Metin/met1n2 strings in player-facing names and descriptions", () => {
    const data = loadAndValidateAllGameData(SHARED_DATA_DIR);
    const playerFacingStrings: string[] = [
      ...data.items.items.map((x) => x.name),
      ...data.mobs.mobs.map((x) => x.name),
      ...data.skills.skills.map((x) => x.name),
      ...data.classes.classes.map((x) => x.name),
      ...data.classes.classes.flatMap((x) => x.specs.map((s) => s.name)),
      ...data.races.races.flatMap((x) => [x.name, x.passiveDesc]),
      ...data.zones.zones.flatMap((x) => [x.name, ...x.travelStones.map((t) => t.name)]),
      ...data.npcs.npcs.flatMap((x) => [x.name, x.description]),
      ...data.events.events.map((x) => x.name),
    ];

    for (const label of playerFacingStrings) {
      expect(label.toLowerCase()).not.toContain("metin");
    }
  });

  it("rejects broken cross-references between mobs and items", () => {
    const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "aetheria-bad-data-"));
    try {
      for (const fileName of fs.readdirSync(SHARED_DATA_DIR)) {
        fs.copyFileSync(path.join(SHARED_DATA_DIR, fileName), path.join(tmpDir, fileName));
      }
      const mobsPath = path.join(tmpDir, "mobs.json");
      const mobsRaw = JSON.parse(fs.readFileSync(mobsPath, "utf-8")) as {
        version: number;
        mobs: Array<{ loot_table: Array<{ item_id: string; chance: number; min_qty: number; max_qty: number }> }>;
      };
      mobsRaw.mobs[0]?.loot_table.push({
        item_id: "non_existent_item_xyz",
        chance: 0.5,
        min_qty: 1,
        max_qty: 1,
      });
      fs.writeFileSync(mobsPath, JSON.stringify(mobsRaw, null, 2), "utf-8");

      expect(() => loadAndValidateAllGameData(tmpDir)).toThrow(/non_existent_item_xyz/);
    } finally {
      fs.rmSync(tmpDir, { recursive: true, force: true });
    }
  });

  it("keeps game_client/data JSON files in exact parity with server/packages/shared/data", () => {
    const sharedData = loadAndValidateAllGameData(SHARED_DATA_DIR);
    const expectedMap: Record<(typeof EXPORTED_CLIENT_FILES)[number], unknown> = {
      "items.json": sharedData.items,
      "mobs.json": sharedData.mobs,
      "skills.json": sharedData.skills,
      "upgrade_table.json": sharedData.upgradeTable,
      "classes.json": sharedData.classes,
      "races.json": sharedData.races,
      "zones.json": sharedData.zones,
      "npcs.json": sharedData.npcs,
      "gates.json": sharedData.gates,
      "xp_table.json": sharedData.xpTable,
      "balance.json": sharedData.balance,
    };

    for (const fileName of EXPORTED_CLIENT_FILES) {
      const clientPath = path.join(CLIENT_DATA_DIR, fileName);
      expect(fs.existsSync(clientPath)).toBe(true);
      const clientJson = JSON.parse(fs.readFileSync(clientPath, "utf-8")) as unknown;
      expect(clientJson).toEqual(expectedMap[fileName]);
    }
  });
});
