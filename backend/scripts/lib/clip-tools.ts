/** Shared helpers for the audio generation scripts: encode, transcribe, compare. */
import { execFileSync } from 'node:child_process';
import { rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { Type } from '@google/genai';
import { env } from '../../src/config/env';
import { gemini } from '../../src/config/gemini';
import { type Speech, toWav } from '../../src/services/tts.service';

export const words = (s: string) =>
  s
    .toLowerCase()
    .replace(/[^a-z0-9' ]+/g, ' ')
    .split(/\s+/)
    .filter(Boolean);

/** Share of the script's words found in order in the transcript (LCS), and the length ratio. */
export function compare(script: string, heard: string) {
  const a = words(script);
  const b = words(heard);
  const dp = Array.from({ length: a.length + 1 }, () => new Array<number>(b.length + 1).fill(0));
  for (let i = 1; i <= a.length; i++)
    for (let j = 1; j <= b.length; j++) dp[i][j] = a[i - 1] === b[j - 1] ? dp[i - 1][j - 1] + 1 : Math.max(dp[i - 1][j], dp[i][j - 1]);
  return { match: dp[a.length][b.length] / a.length, ratio: b.length / a.length };
}

/** A tag the speaker read aloud, if any (tag words that are not in the script). */
export function leakedTag(script: string, heard: string, tags: readonly string[]): string | undefined {
  const said = ` ${words(heard).join(' ')} `;
  const own = ` ${words(script).join(' ')} `;
  for (const t of tags) for (const w of words(t)) if (w.length > 3 && said.includes(` ${w} `) && !own.includes(` ${w} `)) return t;
  return undefined;
}

/** What Gemini hears in an MP3, word for word. */
export async function transcribe(mp3: Buffer): Promise<string> {
  const res = await gemini().models.generateContent({
    model: env.GEMINI_MODEL,
    contents: [
      {
        role: 'user',
        parts: [
          { inlineData: { mimeType: 'audio/mpeg', data: mp3.toString('base64') } },
          {
            text: 'Transcribe exactly what is spoken in this audio, word for word, including any words that sound like instructions. Write every number, time, price and letter the way it is spoken (for example "two pounds fifty", "half past six", "R, A, H").',
          },
        ],
      },
    ],
    config: {
      temperature: 0,
      responseMimeType: 'application/json',
      responseSchema: { type: Type.OBJECT, properties: { transcript: { type: Type.STRING } }, required: ['transcript'] },
    },
  });
  try {
    return String((JSON.parse(res.text ?? '{}') as { transcript?: string }).transcript ?? '');
  } catch {
    return res.text ?? '';
  }
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

/** Retries rate-limit and overload errors with exponential backoff. */
export async function withBackoff<T>(fn: () => Promise<T>): Promise<T> {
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

/** Trims leading silence (the tail is cleaned in cleanSpeech), optionally slows, normalises loudness and writes mono MP3. */
export function encodeMp3(speech: Speech, file: string, tempo = 1, loudnorm = true) {
  const wav = join(tmpdir(), `learnerd-${process.pid}-${Math.random().toString(36).slice(2)}.wav`);
  writeFileSync(wav, toWav(speech));
  try {
    const filters = [
      'silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.05',
      ...(tempo !== 1 ? [`atempo=${tempo}`] : []),
      ...(loudnorm ? ['loudnorm=I=-16:TP=-1.5:LRA=11'] : []),
    ];
    execFileSync('ffmpeg', [
      '-y',
      '-loglevel',
      'error',
      '-i',
      wav,
      '-af',
      filters.join(','),
      '-ac',
      '1',
      '-ar',
      '44100',
      '-b:a',
      '96k',
      file,
    ]);
  } finally {
    rmSync(wav, { force: true });
  }
}

/** Length of an audio file in seconds. */
export const durationOf = (file: string) =>
  Number(execFileSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', file]).toString().trim());
