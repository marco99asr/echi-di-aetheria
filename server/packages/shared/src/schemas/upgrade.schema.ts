import { z } from "zod";

export const UpgradeMaterialReqSchema = z.object({
  item_id: z.string().min(1),
  qty: z.number().int().min(1),
});

export const UpgradeRuleSchema = z.object({
  from_level: z.number().int().min(0).max(8),
  to_level: z.number().int().min(1).max(9),
  success_rate: z.number().gt(0).lte(1),
  yang_cost: z.number().int().positive(),
  materials: z.array(UpgradeMaterialReqSchema),
  destroy_on_fail: z.boolean(),
  aura_tier: z.number().int().min(0).max(9),
});

export const UpgradeTableFileSchema = z.object({
  version: z.number().int().min(1),
  max_level: z.number().int().min(1).max(9),
  blessed_scroll_id: z.string().min(1),
  rules: z.array(UpgradeRuleSchema).min(1),
});

export type UpgradeRuleDef = z.infer<typeof UpgradeRuleSchema>;
export type UpgradeTableFile = z.infer<typeof UpgradeTableFileSchema>;
