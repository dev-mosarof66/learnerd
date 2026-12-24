import { GoogleGenAI } from '@google/genai';
import { env } from './env';
import { AppError } from '../utils/errors';

let client: GoogleGenAI | undefined;

/** The shared Gemini client, built on first use. Throws 503 when no key is set. */
export function gemini(): GoogleGenAI {
  if (!env.GEMINI_API_KEY) throw new AppError(503, 'gemini_unavailable', 'Gemini is not configured');
  client ??= new GoogleGenAI({
    apiKey: env.GEMINI_API_KEY,
    apiVersion: 'v1beta',
  });
  return client;
}
