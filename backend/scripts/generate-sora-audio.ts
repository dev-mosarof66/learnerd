/**
 * Generates Sora's fixed lines for the app (bundled assets, so they play
 * offline and instantly). Lines live in mobile/assets/audio/sora/lines.json;
 * each becomes <key>.mp3 next to it. Every clip is transcribed back and must
 * say its line and nothing else.
 *
 *   npm run audio:sora                 # lines with no file yet
 *   npm run audio:sora -- --force      # regenerate all
 *   npm run audio:sora -- drumroll     # just these keys
 */
import { existsSync, readFileSync, rmSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { SORA_VOICE } from '../src/services/sora-voice.service';
import { levelSpeech, synthesize } from '../src/services/tts.service';
import { durationOf, encodeMp3, transcribe, withBackoff } from './lib/clip-tools';

const DIGITS = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine'];

/** Letters only, digits as words: "You're B1" and "your B one" match; so do "Drumroll" and "Drum roll". */
const letters = (s: string) =>
  s
    .toLowerCase()
    .replace(/[0-9]/g, (d) => DIGITS[Number(d)])
    .replace(/[^a-z]/g, '');

/** Character-level match for short lines, where word spelling differences dominate. */
function compareLetters(text: string, heard: string) {
  const a = letters(text);
  const b = letters(heard);
  const dp = Array.from({ length: a.length + 1 }, () => new Array<number>(b.length + 1).fill(0));
  for (let i = 1; i <= a.length; i++)
    for (let j = 1; j <= b.length; j++) dp[i][j] = a[i - 1] === b[j - 1] ? dp[i - 1][j - 1] + 1 : Math.max(dp[i - 1][j], dp[i][j - 1]);
  return { match: dp[a.length][b.length] / a.length, ratio: b.length / a.length };
}

const DIR = resolve(__dirname, '../../mobile/assets/audio/sora');
const ATTEMPTS = 4;

async function main() {
  const args = process.argv.slice(2);
  const force = args.includes('--force');
  const only = new Set(args.filter((a) => !a.startsWith('--')));
  const lines = JSON.parse(readFileSync(join(DIR, 'lines.json'), 'utf8')) as Record<string, string>;
  const todo = Object.entries(lines).filter(([k]) => (only.size === 0 || only.has(k)) && (force || !existsSync(join(DIR, `${k}.mp3`))));
  console.log(`${todo.length} of ${Object.keys(lines).length} Sora lines to generate (${SORA_VOICE.voice}, ${SORA_VOICE.languageCode})`);
  const failed: string[] = [];
  for (const [key, text] of todo) {
    const file = join(DIR, `${key}.mp3`);
    let note = '';
    let done = false;
    for (let attempt = 1; attempt <= ATTEMPTS && !done; attempt++) {
      const speech = await withBackoff(() => synthesize({ text, ...SORA_VOICE }));
      // Levelled the same way as the live greetings, so bundled and live lines sound alike.
      encodeMp3(levelSpeech(speech), file, 1, false);
      const heard = await withBackoff(() => transcribe(readFileSync(file)));
      const { match, ratio } = compareLetters(text, heard);
      if (match >= 0.9 && ratio <= 1.2) {
        console.log(`ok   ${key.padEnd(11)} ${durationOf(file).toFixed(1)}s${attempt > 1 ? `  (try ${attempt})` : ''}`);
        done = true;
      } else note = `match ${match.toFixed(2)}, length ${ratio.toFixed(2)}: "${heard}"`;
    }
    if (!done) {
      rmSync(file, { force: true });
      failed.push(key);
      console.log(`FAIL ${key}: ${note}`);
    }
  }
  console.log(failed.length ? `\n${failed.length} failed: ${failed.join(' ')}` : '\nAll lines done.');
  process.exit(failed.length ? 1 : 0);
}

void main();
