import { z } from "zod";

export const QuestObjectiveTypeSchema = z.enum([
  "KILL_MOB",
  "DESTROY_MONOLITH",
  "COLLECT_ITEM",
]);

export const QuestDefSchema = z.object({
  id: z.string().min(1),
  title: z.string().min(1),
  minLevel: z.number().int().min(1).max(150),
  objectiveType: QuestObjectiveTypeSchema,
  targetId: z.string().min(1),
  requiredCount: z.number().int().min(1).max(999),
  rewardXp: z.number().int().min(0),
  rewardYang: z.number().int().min(0),
  rewardItemDefId: z.string().min(1).optional(),
});

export const QuestsFileSchema = z.object({
  version: z.number().int().min(1),
  quests: z.array(QuestDefSchema).min(1),
});

export type QuestObjectiveType = z.infer<typeof QuestObjectiveTypeSchema>;
export type QuestDefData = z.infer<typeof QuestDefSchema>;
export type QuestsFile = z.infer<typeof QuestsFileSchema>;
