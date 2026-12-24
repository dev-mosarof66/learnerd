import { z } from 'zod';

/** A first name only: letters, with an inner space, hyphen or apostrophe. */
const firstName = z
  .string()
  .trim()
  .regex(/^\p{L}[\p{L}\p{M}' -]{0,23}$/u, 'Use a first name.');

/** "well-done" ends the level check (the default); "hello" greets the learner on the Name step. */
export const greetingBody = z.discriminatedUnion('kind', [
  z.object({ kind: z.literal('well-done'), name: firstName }).strict(),
  z.object({ kind: z.literal('hello'), name: firstName, partOfDay: z.enum(['morning', 'afternoon', 'evening']) }).strict(),
]);

/** Older app builds send only `{ name }`; that means "well-done". */
export const greetingInput = z.preprocess(
  (b) => (b && typeof b === 'object' && !('kind' in b) ? { ...b, kind: 'well-done' } : b),
  greetingBody,
);
