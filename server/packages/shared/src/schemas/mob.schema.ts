import { z } from "zod";

export const MobLootDropSchema = z.object({
  item_id: z.string().min(1),
  chance: z.number().min(0).max(1),
  min_qty: z.number().int().min(1),
  max_qty: z.number().int().min(1),
});

export const MobArchetypeSchema = z.enum(["mob", "elite", "boss", "world_boss", "metin_stone"]);

export const MobSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  archetype: MobArchetypeSchema,
  level: z.number().int().min(1).max(150),
  max_hp: z.number().int().min(1),
  phys_atk: z.number().int().min(0),
  phys_def: z.number().int().min(0),
  mag_def: z.number().int().min(0),
  move_speed: z.number().min(0),
  aggro_range: z.number().min(0),
  attack_range: z.number().min(0),
  attack_cooldown_sec: z.number().min(0),
  exp_reward: z.number().int().min(0),
  yang_min: z.number().int().min(0),
  yang_max: z.number().int().min(0),
  respawn_sec: z.number().min(0),
  wave_thresholds: z.array(z.number().min(0).max(1)).optional(),
  wave_mobs: z.array(z.string().min(1)).optional(),
  wave_count: z.number().int().min(1).optional(),
  tint_color: z.string().regex(/^#[0-9A-Fa-f]{6}$/),
  scale: z.number().positive(),
  loot_table: z.array(MobLootDropSchema),
});

export const MobsFileSchema = z.object({
  version: z.number().int().min(1),
  mobs: z.array(MobSchema).min(1),
});

export type MobDef = z.infer<typeof MobSchema>;
export type MobsFile = z.infer<typeof MobsFileSchema>;
