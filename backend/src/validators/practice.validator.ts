import { z } from 'zod';

/** A work message for Sora to polish. */
export const polishBody = z
  .object({
    text: z.string().trim().min(1, 'Write a message first.').max(1500, 'Keep it under 1,500 characters.'),
    tone: z.enum(['polite', 'direct', 'friendly']).default('polite'),
  })
  .strict();

export const situationParams = z.object({ id: z.string().max(40) });
