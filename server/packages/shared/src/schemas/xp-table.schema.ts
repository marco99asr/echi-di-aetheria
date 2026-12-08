import { z } from "zod";

export const XpAnchorSchema = z.object({
  level: z.number().int().min(1).max(149),
  ttlMinutes: z.number().positive(),
  kpm: z.number().positive(),
});

export const XpTableEntrySchema = z.object({
  level: z.number().int().min(1).max(149),
  xpRequired: z.number().int().positive(),
  expectedMobXp: z.number().int().positive(),
  ttlMinutes: z.number().positive(),
});

export const XpTableFileSchema = z.object({
  version: z.number().int().min(1),
  maxLevel: z.number().int().min(50).max(150),
  fastCapLevel: z.number().int().min(1).max(150),
  anchors: z.array(XpAnchorSchema).min(2),
  entries: z.array(XpTableEntrySchema).optional(),
});

export type XpAnchor = z.infer<typeof XpAnchorSchema>;
export type XpTableFile = z.infer<typeof XpTableFileSchema>;
