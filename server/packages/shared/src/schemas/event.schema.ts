import { z } from "zod";

export const WorldEventDefSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  cadence: z.enum(["dynamic", "hourly", "daily", "weekly", "monthly", "seasonal"]),
  zones: z.array(z.string().min(1)).min(1),
  durationMinutes: z.number().int().positive(),
  tokenItemId: z.string().optional(),
  modifiers: z.record(z.string(), z.number()).default({}),
  enabled: z.boolean().default(true),
});

export const EventsFileSchema = z.object({
  version: z.number().int().min(1),
  events: z.array(WorldEventDefSchema).min(1),
});

export type WorldEventDef = z.infer<typeof WorldEventDefSchema>;
export type EventsFile = z.infer<typeof EventsFileSchema>;
