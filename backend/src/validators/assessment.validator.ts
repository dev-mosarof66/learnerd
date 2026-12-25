import { z } from 'zod';
import { availableMode } from './common';

export const startBody = z.object({ mode: availableMode, beginner: z.boolean().default(false) }).strict();

export const sessionParams = z.object({ sessionId: z.uuid() });

const answer = z.union([
  z.object({ choice: z.number().int().min(0).max(9) }).strict(),
  z.object({ notSure: z.literal(true) }).strict(),
  z.object({ seconds: z.number().min(0).max(300) }).strict(),
  z.object({ skip: z.literal(true) }).strict(),
  z.object({ text: z.string().max(4000) }).strict(),
]);

/** The token returned when the check started; sent as the X-Assessment-Token header. */
export const assessmentToken = z.string().min(20).max(200);

export const claimBody = z.object({ token: assessmentToken }).strict();

export const responseBody = z.object({ itemId: z.uuid(), answer }).strict();
