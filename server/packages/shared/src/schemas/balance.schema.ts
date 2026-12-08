import { z } from "zod";

export const BalanceConfigSchema = z.object({
  version: z.number().int().min(1),
  controls: z.object({
    primaryMovement: z.literal("CLICK_TO_MOVE"),
    allowWasdMovement: z.boolean(),
    allowArrowKeys: z.boolean(),
    skillHotkeys: z.array(z.string().min(1)).min(4),
    quickbarHotkeys: z.array(z.string().min(1)).min(4),
    cameraOrbitButton: z.enum(["RIGHT_MOUSE"]),
  }),
  combat: z.object({
    tickHz: z.number().int().min(10).max(60),
    gcdSec: z.number().positive(),
    inputQueueMs: z.number().int().min(0).max(1000),
    comboMultipliers: z.array(z.number().positive()).length(4),
    finisherKnockbackM: z.number().min(0),
    finisherStaggerSec: z.number().min(0),
    maxActiveAttackersPerPlayer: z.number().int().min(1),
    pvpDamageMultiplier: z.number().gt(0).lte(1),
    pvpHealMultiplier: z.number().gt(0).lte(1),
  }),
  progression: z.object({
    maxLevel: z.number().int().min(50).max(150),
    fastPhaseCap: z.number().int().min(1).max(150),
    maxXpBonusMultiplier: z.number().min(1),
    statPointsByTier: z.object({
      lvl1to50: z.number().int().min(1),
      lvl51to100: z.number().int().min(1),
      lvl101to150: z.number().int().min(1),
    }),
  }),
  economy: z.object({
    marketSaleTaxRate: z.number().min(0).max(0.5),
    premiumTradeTaxRate: z.number().min(0).max(0.5),
    lootOwnershipSec: z.number().int().min(1),
    shopAllowsCombatStats: z.literal(false),
  }),
});

export type BalanceConfig = z.infer<typeof BalanceConfigSchema>;
