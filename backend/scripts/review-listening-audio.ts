/**
 * Listens to every listening clip with Gemini and checks the voice matches
 * its slot (gender, accent, age), the pace suits the level, and the audio is
 * clean. Writes a report to the path given with --out (default: stdout only).
 *
 *   npm run audio:review
 *   npm run audio:review -- ev-l-01 ie-l-05
 */
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { Type } from '@google/genai';
import { gemini } from '../src/config/gemini';
import { seedItems } from '../src/database/seeds/assessment-items.seed';
import { clipVoices, voiceSlots, type VoiceSlot } from '../src/database/seeds/listening-voices';

const MODEL = process.env.GEMINI_REVIEW_MODEL ?? 'gemini-pro-latest';
const DIR = resolve(__dirname, '../public/audio/listening');
const ACCENTS = ['British', 'American', 'Australian', 'Indian/South Asian', 'Irish', 'Scottish', 'Other'] as const;

/** What each slot should sound like. */
const expected: Record<VoiceSlot, { gender: 'female' | 'male'; accent: (typeof ACCENTS)[number]; age: string }> = {
  V1: { gender: 'female', accent: 'British', age: '30s' },
  V2: { gender: 'male', accent: 'British', age: '40s' },
  V3: { gender: 'female', accent: 'American', age: '20s' },
  V4: { gender: 'male', accent: 'American', age: '30s' },
  V5: { gender: 'female', accent: 'Indian/South Asian', age: '30s' },
  V6: { gender: 'male', accent: 'Indian/South Asian', age: '30s' },
  V7: { gender: 'female', accent: 'Australian', age: '30s' },
  V8: { gender: 'male', accent: 'British', age: 'adult announcer' },
  V9: { gender: 'male', accent: 'British', age: '60s' },
  V10: { gender: 'female', accent: 'American', age: '40s' },
  V11: { gender: 'male', accent: 'Irish', age: '40s' },
};

const schema = {
  type: Type.OBJECT,
  properties: {
    gender: { type: Type.STRING, enum: ['female', 'male', 'unclear'] },
    accent: { type: Type.STRING, enum: [...ACCENTS] },
    accentConfidence: { type: Type.STRING, enum: ['high', 'medium', 'low'] },
    accentEvidence: { type: Type.STRING },
    age: { type: Type.STRING, enum: ['20s', '30s', '40s', '50s', '60s+'] },
    pace: { type: Type.STRING, enum: ['slow', 'natural', 'fast'] },
    naturalness: { type: Type.INTEGER, description: '1 = robotic, 5 = indistinguishable from a human' },
    glitches: {
      type: Type.ARRAY,
      items: { type: Type.STRING },
      description: 'Clicks, distortion, cut-off words, odd stress, mispronunciations, cut-off ending. Empty if none.',
    },
    extraSpeech: { type: Type.STRING, description: 'Any words spoken that are not in the script, or "" if none.' },
    missingWords: { type: Type.STRING, description: 'Script words that were not spoken, or "" if none.' },
  },
  required: [
    'gender',
    'accent',
    'accentConfidence',
    'accentEvidence',
    'age',
    'pace',
    'naturalness',
    'glitches',
    'extraSpeech',
    'missingWords',
  ],
};

type Review = {
  gender: string;
  accent: string;
  accentConfidence: string;
  accentEvidence: string;
  age: string;
  pace: string;
  naturalness: number;
  glitches: string[];
  extraSpeech: string;
  missingWords: string;
};

async function review(file: string, script: string): Promise<Review> {
  for (let i = 0; ; i++) {
    try {
      const res = await gemini().models.generateContent({
        model: MODEL,
        contents: [
          {
            role: 'user',
            parts: [
              { inlineData: { mimeType: 'audio/mpeg', data: readFileSync(file).toString('base64') } },
              {
                text:
                  'You are a phonetician reviewing a recorded clip for an English listening test.\n' +
                  `The script is: "${script}"\n\n` +
                  'Judge the accent from the vowels and consonants, not from the words. Do not default to British: ' +
                  'American has rhotic r and flapped t; Australian has raised, gliding vowels and rising endings; ' +
                  'Indian/South Asian has retroflex t and d and syllable-timed rhythm; Irish has a soft rhotic r and dental t and d; ' +
                  'British (southern) is non-rhotic with a broad "a" in words like "bath". ' +
                  'Report anything that sounds wrong, and any words spoken that are not in the script.',
              },
            ],
          },
        ],
        config: { temperature: 0, responseMimeType: 'application/json', responseSchema: schema },
      });
      return JSON.parse(res.text ?? '{}') as Review;
    } catch (e) {
      if (i >= 5 || !/429|503|RESOURCE_EXHAUSTED|UNAVAILABLE|overloaded/i.test(String((e as Error).message))) throw e;
      await new Promise((r) => setTimeout(r, 2 ** i * 4000));
    }
  }
}

async function main() {
  const args = process.argv.slice(2);
  const outIdx = args.indexOf('--out');
  const out = outIdx >= 0 ? args[outIdx + 1] : undefined;
  const only = new Set(args.filter((a, i) => !a.startsWith('--') && i !== outIdx + 1));
  const clips = seedItems.filter((i) => i.section === 'listening' && (only.size === 0 || only.has(i.code)));
  const rows: string[] = [];
  const issues: string[] = [];
  let next = 0;
  const results: { code: string; line: string; problems: string[] }[] = [];
  await Promise.all(
    Array.from({ length: 3 }, async () => {
      while (next < clips.length) {
        const item = clips[next++];
        const file = join(DIR, `${item.code}.mp3`);
        if (!existsSync(file)) {
          results.push({ code: item.code, line: `| ${item.code} | missing file |`, problems: ['missing file'] });
          continue;
        }
        const slot = clipVoices[item.code];
        const want = expected[slot];
        const r = await review(file, (item.content as { script: string }).script);
        const problems: string[] = [];
        if (r.gender !== want.gender) problems.push(`gender ${r.gender}, want ${want.gender}`);
        if (r.accent !== want.accent) problems.push(`accent ${r.accent} (${r.accentConfidence}), want ${want.accent}`);
        if (item.level <= 1 && r.pace === 'fast') problems.push('too fast for A1/A2');
        if (r.naturalness < 3) problems.push(`naturalness ${r.naturalness}/5`);
        if (r.glitches.length) problems.push(`glitches: ${r.glitches.join('; ')}`);
        if (r.extraSpeech.trim()) problems.push(`extra: ${r.extraSpeech}`);
        if (r.missingWords.trim()) problems.push(`missing: ${r.missingWords}`);
        const line = `| ${item.code} | ${slot} ${voiceSlots[slot].voice} | ${want.gender} ${want.accent} | ${r.gender} ${r.accent} (${r.accentConfidence}) ${r.age} | ${r.pace} | ${r.naturalness} | ${problems.length ? problems.join('<br>') : 'ok'} |`;
        results.push({ code: item.code, line, problems });
        console.log(`${problems.length ? 'ISSUE' : 'ok   '} ${item.code}  ${problems.join(' | ')}`);
      }
    }),
  );
  results.sort((a, b) => a.code.localeCompare(b.code));
  rows.push(
    '| Clip | Voice | Expected | Heard | Pace | Natural | Result |',
    '| --- | --- | --- | --- | --- | --- | --- |',
    ...results.map((r) => r.line),
  );
  for (const r of results) if (r.problems.length) issues.push(r.code);
  const report = `# Listening audio review (${MODEL})\n\n${clips.length - issues.length} of ${clips.length} clips clean.\n\n${rows.join('\n')}\n`;
  if (out) writeFileSync(out, report);
  console.log(`\n${clips.length - issues.length} of ${clips.length} clean${issues.length ? `; issues: ${issues.join(' ')}` : ''}`);
}

void main();
