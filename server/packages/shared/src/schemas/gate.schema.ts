import { z } from "zod";

// Contratto docs/VISUAL_CONTRACTS_GATE_SHADOW.md §1 (Server → Client → GatePortalBuilder.gd)
export const GateRankSchema = z.enum(["E", "D", "C", "B", "A", "S", "S+"]);
export const GateVariantSchema = z.enum([
  "BLUE_NORMAL",
  "RED_CHAOS",
  "PURPLE_MONARCH",
]);

export const GateDefinitionSchema = z.object({
  id: z.string().min(1),
  rank: GateRankSchema,
  variant: GateVariantSchema,
  seed: z.number().int().min(0),
  stabilityTimer: z.number().positive(),
  biomeTag: z.string().min(1),
  position: z.tuple([z.number(), z.number(), z.number()]),
});

export const GatesFileSchema = z.object({
  version: z.number().int().min(1),
  gates: z.array(GateDefinitionSchema),
});

export type GateRank = z.infer<typeof GateRankSchema>;
export type GateVariant = z.infer<typeof GateVariantSchema>;
export type GateDefinition = z.infer<typeof GateDefinitionSchema>;
export type GatesFile = z.infer<typeof GatesFileSchema>;
