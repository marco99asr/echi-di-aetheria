import { z } from "zod";
import { Vec3Schema } from "./zone.schema.js";

export const NPC_ROLES = [
  "blacksmith",
  "alchemist",
  "instructor",
  "guard",
  "merchant",
] as const;

export const NpcDialogueNodeSchema = z.object({
  id: z.string().min(1),
  // Cap. 06 §5.2: dialoghi a nodi, max 300 caratteri
  text: z.string().min(1).max(300),
  options: z
    .array(
      z.object({
        label: z.string().min(1),
        nextId: z.string().min(1),
      })
    )
    .default([]),
});

export const NpcSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  role: z.enum(NPC_ROLES),
  zoneId: z.string().min(1),
  pos: Vec3Schema,
  description: z.string().min(1),
  baseStats: z.object({
    hp: z.number().int().positive(),
    mp: z.number().int().nonnegative(),
    defense: z.number().int().nonnegative(),
  }),
  interactable: z.boolean().default(true),
  dialogueNodes: z.array(NpcDialogueNodeSchema).min(1),
});

export const NpcsFileSchema = z.object({
  version: z.number().int().min(1),
  npcs: z.array(NpcSchema).min(1),
});

export type NpcDialogueNode = z.infer<typeof NpcDialogueNodeSchema>;
export type NpcDef = z.infer<typeof NpcSchema>;
export type NpcsFile = z.infer<typeof NpcsFileSchema>;
