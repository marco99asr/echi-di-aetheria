import { z } from "zod";

export const ZoneSpawnEntrySchema = z.object({
  id: z.string().min(1),
  zoneId: z.string().min(1),
  mobDefId: z.string().min(1),
  x: z.number(),
  z: z.number(),
  count: z.number().int().min(1).max(50).default(1),
  // Spaziatura minima tra i cloni dello stesso pack (metri)
  spreadMeters: z.number().min(0).max(30).default(3),
});

export const ZoneSpawnsFileSchema = z.object({
  version: z.number().int().min(1),
  spawns: z.array(ZoneSpawnEntrySchema).min(1),
});

export type ZoneSpawnEntry = z.infer<typeof ZoneSpawnEntrySchema>;
export type ZoneSpawnsFile = z.infer<typeof ZoneSpawnsFileSchema>;
