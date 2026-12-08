import { z } from "zod";

export const RaceSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  heightScale: z.number().positive(),
  shoulderScale: z.number().positive(),
  passiveId: z.string().min(1),
  passiveDesc: z.string().min(1),
  passiveBonus: z.record(z.string(), z.number()),
  releasePhase: z.enum(["launch", "expansion"]).default("launch"),
});

export const RacesFileSchema = z.object({
  version: z.number().int().min(1),
  races: z.array(RaceSchema).min(1),
});

export const SpecSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  role: z.string().min(1),
});

export const ClassSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  armorClass: z.enum(["light", "medium", "heavy"]),
  weaponTypes: z.array(z.string().min(1)).min(1),
  secondaryResource: z.string().min(1),
  baseStats: z.object({
    vit: z.number().int().min(1),
    intel: z.number().int().min(1),
    str: z.number().int().min(1),
    dex: z.number().int().min(1),
    baseHp: z.number().int().min(100),
    baseMp: z.number().int().min(50),
  }),
  specs: z.array(SpecSchema).min(1),
  releasePhase: z.enum(["launch", "expansion"]).default("launch"),
});

export const ClassesFileSchema = z.object({
  version: z.number().int().min(1),
  classes: z.array(ClassSchema).min(1),
});

export type RaceDef = z.infer<typeof RaceSchema>;
export type RacesFile = z.infer<typeof RacesFileSchema>;
export type ClassDef = z.infer<typeof ClassSchema>;
export type ClassesFile = z.infer<typeof ClassesFileSchema>;
