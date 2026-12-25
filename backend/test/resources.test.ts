import { describe, expect, it } from 'vitest';
import { phraseRows, wordRows } from '../src/database/seeds/resources';
import type { Recommendation } from '../src/services/recommendation-rules';
import {
  chooseDailyPick,
  dayIn,
  dayOfYear,
  FILL_REASON,
  ofTheDay,
  parseResourceId,
  RESOURCE_TOPICS,
  resourcePicks,
  slugify,
  todayPickType,
} from '../src/services/resource-rules';
import { phrasesQuery, savedParams, wordsQuery } from '../src/validators/resource.validator';

const rec = (r: Partial<Recommendation>): Recommendation => ({
  id: 'x',
  kind: 'situation',
  title: 't',
  reason: 'r',
  situation: null,
  route: null,
  ...r,
});

describe('resource picks', () => {
  it('maps recommendations to topics, keeping the engine reason', () => {
    const picks = resourcePicks([
      rec({ kind: 'situation', situation: 'phone_call', reason: 'Listening is your lowest skill' }),
      rec({ kind: 'polish', reason: 'Sora makes your message clear and polite' }),
      rec({ kind: 'phrase', situation: 'meeting', reason: 'Useful lines for your next meeting' }),
    ]);
    expect(picks).toEqual([
      {
        id: 'pick:phone-calls',
        title: 'Phrases for phone calls',
        reason: 'Listening is your lowest skill',
        topic: 'Phone calls',
        target: 'phrases',
      },
      { id: 'pick:email', title: 'Words for emails', reason: 'Sora makes your message clear and polite', topic: 'Email', target: 'words' },
      {
        id: 'pick:meetings',
        title: 'Phrases for meetings',
        reason: 'Useful lines for your next meeting',
        topic: 'Meetings',
        target: 'phrases',
      },
    ]);
  });

  it('skips checks and lessons, dedupes topics, and fills in topic order', () => {
    const picks = resourcePicks([
      rec({ kind: 'check', reason: 'See where your English is today' }),
      rec({ kind: 'lesson', reason: 'A plan gives you one short lesson a day' }),
      rec({ kind: 'situation', situation: 'client_email', reason: 'Writing is your lowest skill' }),
      rec({ kind: 'polish', reason: 'dup' }),
    ]);
    expect(picks.map((p) => [p.topic, p.reason])).toEqual([
      ['Email', 'Writing is your lowest skill'],
      ['Meetings', FILL_REASON],
      ['Interviews', FILL_REASON],
    ]);
  });

  it('gives three fillers when nothing maps, and never more than three', () => {
    expect(resourcePicks([]).map((p) => p.topic)).toEqual(['Meetings', 'Email', 'Interviews']);
    const many = (['meeting', 'interview', 'presentation', 'small_talk'] as const).map((s) => rec({ situation: s }));
    expect(resourcePicks(many)).toHaveLength(3);
  });
});

describe('of the day', () => {
  it('is the same all day and moves on the next UTC day', () => {
    const list = ['a', 'b', 'c'];
    expect(dayOfYear(new Date('2026-01-01T00:00:00Z'))).toBe(0);
    expect(dayOfYear(new Date('2026-12-25T23:59:59Z'))).toBe(358);
    expect(ofTheDay(list, new Date('2026-12-25T00:00:01Z'))).toBe(ofTheDay(list, new Date('2026-12-25T23:59:59Z')));
    expect(ofTheDay(list, new Date('2026-12-25T12:00:00Z'))).toBe('b');
    expect(ofTheDay(list, new Date('2026-12-26T12:00:00Z'))).toBe('c');
    expect(ofTheDay([], new Date())).toBeNull();
  });
});

describe('ids and validators', () => {
  it('slugs and parses public ids', () => {
    expect(slugify('How’s it going?')).toBe('hows-it-going');
    expect(slugify('Just to be clear, …')).toBe('just-to-be-clear');
    expect(parseResourceId('word:follow-up')).toEqual({ type: 'word', slug: 'follow-up' });
    expect(parseResourceId('phrase:put-off')).toEqual({ type: 'phrase', slug: 'put-off' });
    for (const bad of ['word:', 'rule:x', 'word:Bad', 'word:a--b', `word:${'a'.repeat(100)}`]) expect(parseResourceId(bad)).toBeNull();
  });

  it('checks list queries', () => {
    expect(wordsQuery.parse({ topic: 'Email', q: '  dead ', saved: '1' })).toEqual({ topic: 'Email', q: 'dead', saved: true });
    expect(wordsQuery.parse({})).toEqual({ saved: false });
    expect(wordsQuery.parse({ q: '   ' }).q).toBeUndefined();
    expect(wordsQuery.safeParse({ topic: 'Emails' }).success).toBe(false);
    expect(wordsQuery.safeParse({ q: 'x'.repeat(61) }).success).toBe(false);
    expect(phrasesQuery.parse({ kind: 'idioms' }).kind).toBe('idioms');
    expect(phrasesQuery.safeParse({ kind: 'rules' }).success).toBe(false);
    expect(savedParams.safeParse({ id: 'word:deadline' }).success).toBe(true);
    expect(savedParams.safeParse({ id: 'deadline' }).success).toBe(false);
  });
});

describe('seed content', () => {
  it('has unique ids, valid topics and the planned counts', () => {
    expect(new Set(wordRows.map((w) => w.id)).size).toBe(wordRows.length);
    expect(new Set(phraseRows.map((p) => p.id)).size).toBe(phraseRows.length);
    for (const r of [...wordRows, ...phraseRows]) {
      expect(RESOURCE_TOPICS).toContain(r.topic);
      expect(parseResourceId(`word:${r.id}`)).not.toBeNull();
      expect(r.bangla).toMatch(/[\u0980-\u09FF]/);
    }
    for (const t of RESOURCE_TOPICS) {
      expect(wordRows.filter((w) => w.topic === t)).toHaveLength(6);
      expect(phraseRows.filter((p) => p.kind === 'daily' && p.topic === t)).toHaveLength(5);
    }
    expect(wordRows).toHaveLength(48);
    expect(phraseRows.filter((p) => p.kind === 'idioms')).toHaveLength(12);
    expect(phraseRows.filter((p) => p.kind === 'verbs')).toHaveLength(12);
  });
});

describe('todayPickType', () => {
  const day = (n: number) => new Date(Date.UTC(2026, 0, 1) + n * 86_400_000);
  it('rotates word, phrase and mistake by day', () => {
    const types = [0, 1, 2].map((n) => todayPickType(day(n), true));
    expect(new Set(types)).toEqual(new Set(['word', 'phrase', 'mistake']));
  });
  it('shows a word instead of a mistake when there are none', () => {
    const types = [0, 1, 2].map((n) => todayPickType(day(n), false));
    expect(types).not.toContain('mistake');
  });
});

describe('daily pick', () => {
  it('uses the calendar day in the pick time zone', () => {
    // 20:30 UTC on the 25th is already the 26th in Dhaka (UTC+6).
    const t = new Date('2026-12-25T20:30:00Z');
    expect(dayIn('Asia/Dhaka', t)).toBe('2026-12-26');
    expect(dayIn('UTC', t)).toBe('2026-12-25');
    expect(dayIn('America/New_York', new Date('2027-01-01T03:00:00Z'))).toBe('2026-12-31');
  });

  const content = { wordIds: ['agenda', 'deadline'], phraseIds: ['no-worries', 'im-on-it'], mistakeIds: ['m1', 'm2'] };
  // 2026-01-01 is day 0 (word), the 2nd is day 1 (phrase), the 3rd day 2 (mistake).
  it('rotates word, phrase and mistake, each indexed by day', () => {
    expect(chooseDailyPick('2026-01-01', content)).toEqual({ type: 'word', resourceId: 'word:agenda', mistakeId: null });
    expect(chooseDailyPick('2026-01-02', content)).toEqual({ type: 'phrase', resourceId: 'phrase:im-on-it', mistakeId: null });
    expect(chooseDailyPick('2026-01-03', content)).toEqual({ type: 'mistake', resourceId: null, mistakeId: 'm1' });
    expect(chooseDailyPick('2026-01-01', content)).toEqual(chooseDailyPick('2026-01-01', content));
  });

  it('falls back to a word when the turn has nothing to show', () => {
    expect(chooseDailyPick('2026-01-03', { ...content, mistakeIds: [] })?.type).toBe('word');
    expect(chooseDailyPick('2026-01-02', { ...content, phraseIds: [] })?.type).toBe('word');
    expect(chooseDailyPick('2026-01-01', { wordIds: [], phraseIds: [], mistakeIds: [] })).toBeNull();
  });
});
