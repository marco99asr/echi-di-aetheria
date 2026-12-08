import { z } from "zod";

export const WeightedLootEntrySchema = z.object({
  item: z.string().min(1),
  weight: z.number().positive(),
  qty: z.tuple([z.number().int().min(1), z.number().int().min(1)]).default([1, 1]),
});

export const LootGroupSchema = z.object({
  rolls: z.number().int().min(1),
  chance: z.number().min(0).max(1),
  entries: z.array(WeightedLootEntrySchema).min(1),
});

export const RarePityEntrySchema = z.object({
  item: z.string().min(1),
  chance: z.number().min(0).max(1),
  pityKey: z.string().min(1),
  pityStep: z.number().min(0).max(1),
  hardPityKills: z.number().int().min(1).optional(),
});

export const LootTableSchema = z.object({
  id: z.string().min(1),
  yang: z.object({
    min: z.number().int().min(0),
    max: z.number().int().min(0),
  }),
  guaranteed: z.array(z.string().min(1)).default([]),
  groups: z.array(LootGroupSchema).default([]),
  rare: z.array(RarePityEntrySchema).default([]),
});

export const LootTablesFileSchema = z.object({
  version: z.number().int().min(1),
  tables: z.array(LootTableSchema).min(1),
});

export type LootTableDef = z.infer<typeof LootTableSchema>;
export type LootTablesFile = z.infer<typeof LootTablesFileSchema>;
