import { z } from "zod";

export const ItemTypeSchema = z.enum([
  "weapon",
  "armor",
  "consumable",
  "material",
  "skill_book",
  "spirit_stone",
  "scroll",
]);

export const ItemRaritySchema = z.enum([
  "common",
  "uncommon",
  "rare",
  "epic",
  "legendary",
  "mythic",
]);

export const ItemSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  type: ItemTypeSchema,
  equip_slot: z.string(),
  rarity: ItemRaritySchema,
  grid_w: z.number().int().min(1).max(2),
  grid_h: z.number().int().min(1).max(3),
  stackable: z.boolean(),
  max_stack: z.number().int().min(1),
  base_atk_min: z.number().int().min(0).default(0),
  base_atk_max: z.number().int().min(0).default(0),
  base_mag_atk_min: z.number().int().min(0).default(0),
  base_mag_atk_max: z.number().int().min(0).default(0),
  base_def: z.number().int().min(0).default(0),
  attack_speed_mod: z.number().int().default(0),
  bonuses: z.record(z.string(), z.number()).default({}),
  heal_hp: z.number().int().min(0).default(0),
  heal_mp: z.number().int().min(0).default(0),
  sell_value: z.number().int().min(0),
  icon_style: z.string().min(1),
});

export const ItemsFileSchema = z.object({
  version: z.number().int().min(1),
  items: z.array(ItemSchema).min(1),
});

export type ItemDef = z.infer<typeof ItemSchema>;
export type ItemsFile = z.infer<typeof ItemsFileSchema>;
