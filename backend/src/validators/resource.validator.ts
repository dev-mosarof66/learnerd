import { z } from 'zod';
import { MAX_SLUG, PHRASE_KINDS, RESOURCE_ID, RESOURCE_TOPICS } from '../services/resource-rules';

/** `saved=1` (or `true`) lists only what the learner saved. */
const savedFlag = z
  .enum(['1', '0', 'true', 'false'])
  .optional()
  .transform((v) => v === '1' || v === 'true');

const common = {
  topic: z.enum(RESOURCE_TOPICS).optional(),
  q: z
    .string()
    .trim()
    .max(60)
    .optional()
    .transform((v) => v || undefined),
  saved: savedFlag,
};

export const wordsQuery = z.object(common);

export const phrasesQuery = z.object({ ...common, kind: z.enum(PHRASE_KINDS).optional() });

export const savedParams = z.object({
  id: z
    .string()
    .max(MAX_SLUG + 7)
    .regex(RESOURCE_ID, 'Use word:<id> or phrase:<id>.'),
});
