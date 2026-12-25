import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { TTS_CACHE_DIR } from '../config/paths';
import { levelSpeech, synthesize, toWav } from './tts.service';

/**
 * Sora's voice: the same for the bundled lines in the app and the lines made here.
 * Temperature 0 and a fixed seed keep the delivery (pitch, pace) the same on every
 * request; without them each greeting came out in a slightly different tone.
 */
export const SORA_VOICE = { voice: 'Zephyr', languageCode: 'en-US', temperature: 0, seed: 7 } as const;

export type PartOfDay = 'morning' | 'afternoon' | 'evening';

/** Lines with the learner's name in them, so they can't be bundled with the app. */
export type Greeting = { kind: 'well-done'; name: string } | { kind: 'hello'; name: string; partOfDay: PartOfDay };

/** The exact words; they match the text the app shows. */
export const greetingText = (g: Greeting): string =>
  g.kind === 'hello' ? `Hello ${g.name}, good ${g.partOfDay}! It's a pleasure to meet you.` : `Great work, ${g.name}!`;

/** Generations in progress, so a repeated request waits for the first instead of calling Gemini again. */
const inFlight = new Map<string, Promise<Buffer>>();

/** A greeting in Sora's voice, as WAV. Cached on disk by its text. */
export async function greetingAudio(g: Greeting): Promise<Buffer> {
  const text = greetingText(g);
  const key = createHash('sha256').update(`${SORA_VOICE.voice}|${SORA_VOICE.languageCode}|${SORA_VOICE.seed}|v2|${text}`).digest('hex');
  const file = join(TTS_CACHE_DIR, `${key}.wav`);
  if (existsSync(file)) return readFileSync(file);
  const pending = inFlight.get(key);
  if (pending) return pending;
  const job = (async () => {
    const wav = toWav(levelSpeech(await synthesize({ text, ...SORA_VOICE })));
    mkdirSync(TTS_CACHE_DIR, { recursive: true });
    writeFileSync(`${file}.tmp`, wav);
    renameSync(`${file}.tmp`, file);
    return wav;
  })().finally(() => inFlight.delete(key));
  inFlight.set(key, job);
  return job;
}
