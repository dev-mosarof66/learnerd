/**
 * Generates the level check's listening clips with Gemini text-to-speech.
 *
 *   npm run audio:listening                 # every clip that has no file yet
 *   npm run audio:listening -- --force      # regenerate all
 *   npm run audio:listening -- ev-l-01 ac-l-04
 *   npm run audio:listening -- --verify     # re-check the files on disk
 *
 * Each clip is transcribed back and compared with its script, so a clip with
 * spoken directions, missing words or extra words is retried.
 * Needs GEMINI_API_KEY in .env and ffmpeg on the PATH.
 */
import { existsSync, mkdirSync, readFileSync, rmSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { env } from '../src/config/env';
import { seedItems } from '../src/database/seeds/assessment-items.seed';
import { clipVoices, paceTags, voiceSlots } from '../src/database/seeds/listening-voices';
import { synthesize } from '../src/services/tts.service';
import { compare, durationOf, encodeMp3, leakedTag, transcribe, withBackoff } from './lib/clip-tools';

const OUT = resolve(__dirname, '../public/audio/listening');
const ATTEMPTS = 3;
const CONCURRENCY = 3;
/** A1 and A2 clips are slowed by this (pitch kept); the TTS pace tag alone is not enough. */
const BEGINNER_TEMPO = 0.88;

const args = process.argv.slice(2);
const force = args.includes('--force');
const verifyOnly = args.includes('--verify');
const only = new Set(args.filter((a) => !a.startsWith('--')));

const clips = seedItems
  .filter((i) => i.section === 'listening' && (only.size === 0 || only.has(i.code)))
  .map((i) => ({
    code: i.code,
    level: i.level,
    script: (i.content as { script: string }).script,
  }));

/** Transcribes a clip and checks it says the script, only the script. */
async function check(clip: (typeof clips)[number], file: string, tags: readonly string[]) {
  const heard = await withBackoff(() => transcribe(readFileSync(file)));
  const { match, ratio } = compare(clip.script, heard);
  const leak = leakedTag(clip.script, heard, tags);
  const ok = match >= 0.85 && ratio <= 1.15 && !leak;
  return {
    ok,
    match,
    note: `match ${match.toFixed(2)}, length ${ratio.toFixed(2)}${leak ? `, said tag "${leak}"` : ''}: "${heard.slice(0, 120)}"`,
  };
}

async function make(clip: (typeof clips)[number]) {
  const slot = clipVoices[clip.code];
  if (!slot) throw new Error(`${clip.code} has no voice slot`);
  const { voice, lang, tags } = voiceSlots[slot];
  const file = join(OUT, `${clip.code}.mp3`);
  let last = '';
  const allTags = [...tags, ...paceTags(clip.level)];
  for (let attempt = 1; attempt <= ATTEMPTS; attempt++) {
    // Last try drops the tags; the language code still sets the accent.
    const useTags = attempt < ATTEMPTS ? allTags : [];
    const speech = await withBackoff(() =>
      synthesize({
        text: clip.script,
        voice,
        languageCode: lang,
        tags: useTags,
      }),
    );
    encodeMp3(speech, file, clip.level <= 1 ? BEGINNER_TEMPO : 1);
    const { ok, match, note } = await check(clip, file, allTags);
    if (ok) {
      const secs = durationOf(file);
      return {
        code: clip.code,
        slot,
        voice,
        attempt,
        match: +match.toFixed(2),
        seconds: +secs.toFixed(1),
      };
    }
    last = note;
  }
  rmSync(file, { force: true });
  throw new Error(`${clip.code} failed after ${ATTEMPTS} tries (${last})`);
}

async function main() {
  mkdirSync(OUT, { recursive: true });
  if (verifyOnly) return verifyAll();
  const todo = clips.filter((c) => force || !existsSync(join(OUT, `${c.code}.mp3`)));
  console.log(`${todo.length} of ${clips.length} clips to generate with ${env.GEMINI_TTS_MODEL}`);
  const failed: string[] = [];
  let next = 0;
  await Promise.all(
    Array.from({ length: CONCURRENCY }, async () => {
      while (next < todo.length) {
        const clip = todo[next++];
        try {
          const r = await make(clip);
          console.log(
            `ok   ${r.code}  ${r.slot}/${r.voice}  ${r.seconds}s  match ${r.match}${r.attempt > 1 ? `  (try ${r.attempt})` : ''}`,
          );
        } catch (e) {
          failed.push(clip.code);
          console.log(`FAIL ${(e as Error).message}`);
        }
      }
    }),
  );
  console.log(failed.length ? `\n${failed.length} failed: ${failed.join(' ')}` : '\nAll clips done.');
  process.exit(failed.length ? 1 : 0);
}

/** Re-checks the clips already on disk without generating anything. */
async function verifyAll() {
  const bad: string[] = [];
  let next = 0;
  const have = clips.filter((c) => existsSync(join(OUT, `${c.code}.mp3`)));
  await Promise.all(
    Array.from({ length: CONCURRENCY }, async () => {
      while (next < have.length) {
        const clip = have[next++];
        const slot = voiceSlots[clipVoices[clip.code]];
        const r = await check(clip, join(OUT, `${clip.code}.mp3`), [...slot.tags, ...paceTags(clip.level)]);
        if (!r.ok) {
          bad.push(clip.code);
          console.log(`BAD  ${clip.code}  ${r.note}`);
        }
      }
    }),
  );
  console.log(`${have.length} checked, ${bad.length} bad${bad.length ? `: ${bad.join(' ')}` : ''}`);
  process.exit(bad.length ? 1 : 0);
}

void main();
