import { describe, expect, it } from "vitest";
import { buildInitialMobsForZone } from "../spawn-layout.js";

describe("Spawn layout expansion (S13 data-driven spawns)", () => {
  it("expands a pack into exactly `count` deterministic positions", () => {
    const mobs = buildInitialMobsForZone([
      { mobDefId: "thorn_boar", x: -20, z: -45, count: 5, spreadMeters: 6 },
    ]);
    expect(mobs).toHaveLength(5);
    expect(mobs.every((m) => m.mobDefId === "thorn_boar")).toBe(true);
    // Determinismo: due espansioni identiche producono lo stesso layout
    expect(buildInitialMobsForZone([
      { mobDefId: "thorn_boar", x: -20, z: -45, count: 5, spreadMeters: 6 },
    ])).toEqual(mobs);
  });

  it("keeps single spawns at the exact anchor position", () => {
    const mobs = buildInitialMobsForZone([
      { mobDefId: "metin_sorrow", x: 38, z: -30, count: 1, spreadMeters: 0 },
    ]);
    expect(mobs).toEqual([{ mobDefId: "metin_sorrow", x: 38, z: -30 }]);
  });

  it("keeps every clone within spreadMeters of the anchor", () => {
    const spread = 7;
    const mobs = buildInitialMobsForZone([
      { mobDefId: "hungry_wolf", x: 10, z: 10, count: 12, spreadMeters: spread },
    ]);
    expect(mobs).toHaveLength(12);
    for (const m of mobs) {
      const dist = Math.hypot(m.x - 10, m.z - 10);
      expect(dist).toBeLessThanOrEqual(spread + 1e-9);
    }
  });

  it("returns an empty list for zones with no spawns", () => {
    expect(buildInitialMobsForZone([])).toEqual([]);
  });
});
