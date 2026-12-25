import { z } from 'zod';
import { env } from '../config/env';
import { LANGUAGES } from '../utils/languages';
import { MODES } from '../utils/levels';

export const hhmm = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Use 24-hour HH:MM.');

export const tag = z.string().trim().min(1).max(40);

export const timezone = z
  .string()
  .max(64)
  .refine((tz) => {
    try {
      new Intl.DateTimeFormat('en', { timeZone: tz });
      return true;
    } catch {
      return false;
    }
  }, 'Unknown time zone.');

/** The learning mode. Only Professional English exists. */
export const availableMode = z.enum(MODES);

/** The learner's own language, if it is open now (AVAILABLE_LANGUAGES). */
export const availableLanguage = z
  .enum(LANGUAGES)
  .refine((l) => env.AVAILABLE_LANGUAGES.includes(l), { message: 'This language is not available yet.' });
