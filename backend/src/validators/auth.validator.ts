import { z } from 'zod';
import { availableLanguage, timezone } from './common';

const e164 = z.string().regex(/^\+[1-9]\d{7,14}$/, 'Use the international format, e.g. +8801712345678.');
const guestToken = z.string().min(10).max(2000).optional();
const idToken = z.string().min(10).max(5000);

export const guestBody = z
  .object({
    displayName: z.string().trim().min(1).max(40).optional(),
    timezone: timezone.optional(),
    explanationLanguage: availableLanguage.optional(),
  })
  .strict();
export const ssoBody = z.object({ idToken, guestToken }).strict();
export const phoneStartBody = z.object({ phone: e164 }).strict();
export const phoneVerifyBody = z.object({ phone: e164, code: z.string().regex(/^\d{6}$/, 'Enter the 6-digit code.'), guestToken }).strict();
export const refreshBody = z.object({ refreshToken: z.string().min(10).max(200) }).strict();
