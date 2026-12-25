/**
 * Uploads the recorded clips in public/audio to the storage bucket, under the
 * same paths (audio/listening/<code>.mp3). Existing objects are overwritten.
 *   npm run storage:upload-audio
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join, relative, sep } from 'node:path';
import { AUDIO_DIR } from '../src/config/paths';
import { putObject, storage } from '../src/config/storage';

function files(dir: string): string[] {
  return readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    return statSync(path).isDirectory() ? files(path) : path.endsWith('.mp3') ? [path] : [];
  });
}

async function main() {
  if (!storage.enabled) throw new Error('No storage keys set (see .env.example).');
  const all = files(AUDIO_DIR);
  for (const path of all) {
    const key = `audio/${relative(AUDIO_DIR, path).split(sep).join('/')}`;
    await putObject(key, readFileSync(path), 'audio/mpeg');
    console.log(`uploaded ${key}`);
  }
  console.log(`${all.length} clips in bucket "${storage.bucket}"`);
}

main().catch((err) => {
  console.error(err instanceof Error ? err.message : err);
  process.exit(1);
});
