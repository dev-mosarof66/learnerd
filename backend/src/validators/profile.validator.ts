import { z } from 'zod';
import { availableLanguage, availableMode, hhmm, tag, timezone } from './common';

export const profilePatch = z
  .object({
    displayName: z.string().trim().min(1).max(40).nullable(),
    timezone,
    explanationLanguage: availableLanguage,
  })
  .partial()
  .strict();

export const preferencesPatch = z
  .object({
    interests: z.array(tag).max(30),
    learningStyles: z.array(tag).max(10),
    daysPerWeek: z.number().int().min(1).max(7),
    minutesPerDay: z.number().int().min(5).max(120),
    reminderTime: hhmm.nullable(),
    remindersEnabled: z.boolean(),
    referralSource: tag.nullable(),
  })
  .partial()
  .strict();

export const modeBody = z.object({ mode: availableMode }).strict();

export const notificationPrefsPatch = z.object({ remindersEnabled: z.boolean(), reminderTime: hhmm.nullable() }).partial().strict();
