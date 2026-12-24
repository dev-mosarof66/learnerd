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
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { Type } from '@google/genai';
import { env } from '../src/config/env';
import { gemini } from '../src/config/gemini';
import { seedItems } from '../src/database/seeds/assessment-items.seed';
import { clipVoices, paceTags, voiceSlots } from '../src/database/seeds/listening-voices';
import { synthesize, toWav } from '../src/services/tts.service';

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

const words = (s: string) =>
  s
    .toLowerCase()
    .replace(/[^a-z0-9' ]+/g, ' ')
    .split(/\s+/)
    .filter(Boolean);

/** Share of the script's words found in order in the transcript (LCS), and the length ratio. */
function compare(script: string, heard: string) {
  const a = words(script);
  const b = words(heard);
  const dp = Array.from({ length: a.length + 1 }, () => new Array<number>(b.length + 1).fill(0));
  for (let i = 1; i <= a.length; i++)
    for (let j = 1; j <= b.length; j++) dp[i][j] = a[i - 1] === b[j - 1] ? dp[i - 1][j - 1] + 1 : Math.max(dp[i - 1][j], dp[i][j - 1]);
  return {
    match: dp[a.length][b.length] / a.length,
    ratio: b.length / a.length,
  };
}

/** A tag the speaker read aloud, if any (tag words that are not in the script). */
function leakedTag(script: string, heard: string, tags: readonly string[]): string | undefined {
  const said = ` ${words(heard).join(' ')} `;
  const own = ` ${words(script).join(' ')} `;
  for (const t of tags) for (const w of words(t)) if (w.length > 3 && said.includes(` ${w} `) && !own.includes(` ${w} `)) return t;
  return undefined;
}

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

async function transcribe(mp3: Buffer): Promise<string> {
  const res = await gemini().models.generateContent({
    model: env.GEMINI_MODEL,
    contents: [
      {
        role: 'user',
        parts: [
          {
            inlineData: {
              mimeType: 'audio/mpeg',
              data: mp3.toString('base64'),
            },
          },
          {
            text: 'Transcribe exactly what is spoken in this audio, word for word, including any words that sound like instructions. Write every number, time, price and letter the way it is spoken (for example "two pounds fifty", "half past six", "R, A, H").',
          },
        ],
      },
    ],
    config: {
      temperature: 0,
      responseMimeType: 'application/json',
      responseSchema: {
        type: Type.OBJECT,
        properties: { transcript: { type: Type.STRING } },
        required: ['transcript'],
      },
    },
  });
  try {
    return String((JSON.parse(res.text ?? '{}') as { transcript?: string }).transcript ?? '');
  } catch {
    return res.text ?? '';
  }
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

async function withBackoff<T>(fn: () => Promise<T>): Promise<T> {
  for (let i = 0; ; i++) {
    try {
      return await fn();
    } catch (e) {
      const msg = String((e as Error).message);
      if (i >= 5 || !/429|503|RESOURCE_EXHAUSTED|UNAVAILABLE|overloaded/i.test(msg)) throw e;
      await sleep(2 ** i * 4000);
    }
  }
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
    const wav = join(tmpdir(), `learnerd-${clip.code}.wav`);
    writeFileSync(wav, toWav(speech));
    // Trim leading silence (the tail is cleaned in cleanSpeech), normalise loudness, encode mono MP3.
    execFileSync('ffmpeg', [
      '-y',
      '-loglevel',
      'error',
      '-i',
      wav,
      '-af',
      `silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.05,${clip.level <= 1 ? `atempo=${BEGINNER_TEMPO},` : ''}loudnorm=I=-16:TP=-1.5:LRA=11`,
      '-ac',
      '1',
      '-ar',
      '44100',
      '-b:a',
      '96k',
      file,
    ]);
    rmSync(wav, { force: true });
    const { ok, match, note } = await check(clip, file, allTags);
    if (ok) {
      const secs = Number(
        execFileSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', file]).toString().trim(),
      );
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
