import { existsSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { AUDIO_DIR } from '../config/paths';

let listening: Set<string> | undefined;

/** Codes of the listening clips on disk, read once. */
function listeningCodes(): Set<string> {
  if (!listening) {
    const dir = join(AUDIO_DIR, 'listening');
    listening = new Set(
      existsSync(dir)
        ? readdirSync(dir)
            .filter((f) => f.endsWith('.mp3'))
            .map((f) => f.slice(0, -4))
        : [],
    );
  }
  return listening;
}

/** Path of a listening item's recorded clip, or undefined when it has none (the app then uses device speech). */
export const listeningAudioUrl = (code: string | null | undefined): string | undefined =>
  code && listeningCodes().has(code) ? `/audio/listening/${code}.mp3` : undefined;
