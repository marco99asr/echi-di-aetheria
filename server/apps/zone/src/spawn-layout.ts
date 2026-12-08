import type { InitialMobSpawn } from "./zone-server.js";

export interface SpawnLayoutInput {
  mobDefId: string;
  x: number;
  z: number;
  count: number;
  spreadMeters: number;
}

/**
 * Espande gli spawn canonici (pack con count/spread) in posizioni concrete
 * deterministiche per il WorldSim, usando la spirale ad angolo aureo.
 */
export function buildInitialMobsForZone(spawns: readonly SpawnLayoutInput[]): InitialMobSpawn[] {
  const result: InitialMobSpawn[] = [];
  const goldenAngle = Math.PI * (3 - Math.sqrt(5));
  for (const spawn of spawns) {
    for (let i = 0; i < spawn.count; i++) {
      const angle = i * goldenAngle;
      const radius =
        spawn.count === 1 || spawn.spreadMeters === 0
          ? 0
          : Math.sqrt(i / spawn.count) * spawn.spreadMeters;
      result.push({
        mobDefId: spawn.mobDefId,
        x: spawn.x + Math.cos(angle) * radius,
        z: spawn.z + Math.sin(angle) * radius,
      });
    }
  }
  return result;
}
