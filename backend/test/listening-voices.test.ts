import { describe, expect, it } from 'vitest';
import { seedItems } from '../src/database/seeds/assessment-items.seed';
import { clipVoices, slotGender } from '../src/database/seeds/listening-voices';

const ROLE = '(?:speaker|lecturer|supervisor|caller|tutor|manager)';
/** Questions where "she"/"he" in the question or options means the person speaking. */
const aboutSpeaker = new RegExp(`\\bthe ${ROLE}(?:'s (?:opinion|view)| feel| think| spell (?:her|his))`, 'i');

const genderOf = (text: string) => {
  const she = /\b(she|her|hers|herself)\b/i.test(text);
  const he = /\b(he|him|his|himself)\b/i.test(text);
  return she && !he ? 'female' : he && !she ? 'male' : undefined;
};

describe('listening voices', () => {
  const listening = seedItems.filter((i) => i.section === 'listening');

  it('gives every listening clip a voice', () => {
    for (const i of listening) expect(clipVoices[i.code], i.code).toBeDefined();
  });

  it('matches the voice to the speaker the question calls "she" or "he"', () => {
    const checked: string[] = [];
    for (const i of listening) {
      const c = i.content as { question: string; options: string[] };
      if (!aboutSpeaker.test(c.question)) continue;
      const said = genderOf([c.question, ...c.options].join(' '));
      if (!said) continue;
      checked.push(i.code);
      expect(slotGender[clipVoices[i.code]], `${i.code}: "${c.question}" / ${c.options.join(' / ')}`).toBe(said);
    }
    // pr-l-10, ac-l-11, ac-l-15 and ie-l-05 at least
    expect(checked.length).toBeGreaterThanOrEqual(4);
  });
});
