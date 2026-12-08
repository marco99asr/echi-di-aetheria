import { z } from "zod";

export const SkillTypeSchema = z.enum([
  "attack_single",
  "attack_combo",
  "attack_aoe",
  "buff_self",
  "buff_party",
  "heal",
  "dash",
  "summon",
  "interrupt",
]);

export const SkillSchema = z.object({
  id: z.string().min(1),
  class_id: z.string().min(1),
  spec_id: z.string().optional(),
  slot: z.number().int().min(1).max(8),
  name: z.string().min(1),
  type: SkillTypeSchema,
  damage_school: z.enum(["physical", "magical"]),
  mp_cost: z.number().int().min(0),
  cooldown_sec: z.number().min(0),
  cast_sec: z.number().min(0).default(0),
  multiplier: z.number().min(0),
  hit_count: z.number().int().min(0),
  range_m: z.number().min(0),
  aoe_radius_m: z.number().min(0),
  knockback_m: z.number().min(0),
  duration_sec: z.number().min(0),
  buff_bonuses: z.record(z.string(), z.union([z.number(), z.boolean()])).default({}),
  vfx_color: z.string().regex(/^#[0-9A-Fa-f]{6}$/),
});

export const SkillsFileSchema = z.object({
  version: z.number().int().min(1),
  skills: z.array(SkillSchema).min(1),
});

export type SkillDef = z.infer<typeof SkillSchema>;
export type SkillsFile = z.infer<typeof SkillsFileSchema>;
