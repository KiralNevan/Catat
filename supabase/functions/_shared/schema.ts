import { z } from "npm:zod@3";

export const LlmItemSchema = z.object({
  index: z.number().int().min(0).max(9),
  kind: z.enum(["expense", "income"]),
  category_id: z.string().uuid().nullable(),
  wallet_id: z.string().uuid().nullable(),
  note: z.string().max(120),
  occurred_at: z.string().datetime({ offset: true }),
  confidence: z.number().min(0).max(1),
});

export const LlmParseSchema = z.object({
  items: z.array(LlmItemSchema).min(1).max(10),
});

export type LlmItem = z.infer<typeof LlmItemSchema>;
export type LlmParseResult = z.infer<typeof LlmParseSchema>;
