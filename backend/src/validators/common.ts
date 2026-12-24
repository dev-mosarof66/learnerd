import { z } from 'zod';
import { env } from '../config/env';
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

/** A mode learners can use now; the others are upcoming (AVAILABLE_MODES). */
export const availableMode = z.enum(MODES).refine((m) => env.AVAILABLE_MODES.includes(m), { message: 'This mode is coming soon' });
