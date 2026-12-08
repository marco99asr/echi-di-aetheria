import { z } from "zod";

export const Vec3Schema = z.object({
  x: z.number(),
  y: z.number(),
  z: z.number(),
});

export const ZoneSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  world: z.enum(["aetheria", "crystal_underworld", "ember_archipelago", "eclipse_realm", "rift"]),
  minLevel: z.number().int().min(1).max(150),
  maxLevel: z.number().int().min(1).max(150),
  kingdom: z.enum(["solaris", "kharun", "lunaris", "neutral"]),
  pvpMode: z.enum(["SAFE", "OPT_IN", "FACTION_WAR"]),
  channels: z.number().int().min(1).max(12).default(2),
  sizeMeters: z.number().positive(),
  safeSpawn: Vec3Schema,
  monolithSpawns: z.array(Vec3Schema).default([]),
  travelStones: z.array(z.object({ id: z.string().min(1), name: z.string().min(1), pos: Vec3Schema })).default([]),
});

export const ZonesFileSchema = z.object({
  version: z.number().int().min(1),
  zones: z.array(ZoneSchema).min(1),
});

export type ZoneDef = z.infer<typeof ZoneSchema>;
export type ZonesFile = z.infer<typeof ZonesFileSchema>;
