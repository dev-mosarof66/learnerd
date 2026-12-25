import { existsSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { logger } from '../config/logger';
import { AUDIO_DIR } from '../config/paths';
import { listKeys, storage } from '../config/storage';

let listening: Set<string> | undefined;

/** Codes of the listening clips on disk. */
function diskCodes(): string[] {
  const dir = join(AUDIO_DIR, 'listening');
  return existsSync(dir)
    ? readdirSync(dir)
        .filter((f) => f.endsWith('.mp3'))
        .map((f) => f.slice(0, -4))
    : [];
}

/**
 * Reads which listening clips exist: on disk and, when storage is set up, in
 * the bucket. Run once at startup; a storage failure leaves the disk list.
 */
export async function loadListeningAudio(): Promise<void> {
  const codes = new Set(diskCodes());
  if (storage.enabled) {
    try {
      for (const key of await listKeys('audio/listening/')) {
        const m = /^audio\/listening\/([\w-]+)\.mp3$/.exec(key);
        if (m) codes.add(m[1]);
      }
    } catch (err) {
      logger.error({ err }, 'Could not list listening clips in storage');
    }
  }
  listening = codes;
  logger.info({ clips: codes.size }, 'Listening clips found');
}

/** Path of a listening item's recorded clip, or undefined when it has none (the app then uses device speech). */
export const listeningAudioUrl = (code: string | null | undefined): string | undefined => {
  listening ??= new Set(diskCodes());
  return code && listening.has(code) ? `/audio/listening/${code}.mp3` : undefined;
};
