import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadAndValidateAllGameData } from "../packages/shared/src/schemas/index.js";

export const GODOT_EXPORT_FILES = [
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

export interface ExportResult {
  exportedFiles: string[];
  targetDir: string;
}

export function exportGodotData(sourceDir: string, targetDir: string): ExportResult {
  // 1. Validate every canonical file and all cross-references via Zod
  const validated = loadAndValidateAllGameData(sourceDir);

  const payloadMap: Record<(typeof GODOT_EXPORT_FILES)[number], unknown> = {
    "items.json": validated.items,
    "mobs.json": validated.mobs,
    "skills.json": validated.skills,
    "upgrade_table.json": validated.upgradeTable,
    "classes.json": validated.classes,
    "races.json": validated.races,
    "zones.json": validated.zones,
    "npcs.json": validated.npcs,
    "gates.json": validated.gates,
    "xp_table.json": validated.xpTable,
    "balance.json": validated.balance,
  };

  fs.mkdirSync(targetDir, { recursive: true });

  const exportedFiles: string[] = [];
  for (const fileName of GODOT_EXPORT_FILES) {
    const outPath = path.join(targetDir, fileName);
    const formatted = `${JSON.stringify(payloadMap[fileName], null, 2)}\n`;
    fs.writeFileSync(outPath, formatted, "utf-8");
    exportedFiles.push(fileName);
  }

  return { exportedFiles, targetDir };
}

function main(): void {
  const __filename = fileURLToPath(import.meta.url);
  const __dirname = path.dirname(__filename);
  const serverRoot = path.resolve(__dirname, "..");
  const repoRoot = path.resolve(serverRoot, "..");
  const sourceDir = path.join(serverRoot, "packages", "shared", "data");
  const targetDir = path.join(repoRoot, "game_client", "data");

  const result = exportGodotData(sourceDir, targetDir);
  process.stdout.write(
    `[export:godot] Validated canonical schemas and exported ${result.exportedFiles.length} files to ${result.targetDir}\n`
  );
}

const isDirectRun =
  process.argv[1] !== undefined &&
  path.resolve(process.argv[1]) === path.resolve(fileURLToPath(import.meta.url));

if (isDirectRun) {
  main();
}
