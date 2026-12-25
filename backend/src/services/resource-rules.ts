/**
 * Pure helpers for the Resources tab: topics, ids, the daily pick and how
 * home recommendations turn into resource picks. No database, so easy to test.
 */
import type { Recommendation } from './recommendation-rules';
import type { SituationId } from './situations';

export const RESOURCE_TOPICS = [
  'Meetings',
  'Email',
  'Interviews',
  'Presentations',
  'Phone calls',
  'Small talk',
  'Negotiation',
  'Office life',
] as const;
export type ResourceTopic = (typeof RESOURCE_TOPICS)[number];

export const PHRASE_KINDS = ['daily', 'idioms', 'verbs'] as const;
export type PhraseKind = (typeof PHRASE_KINDS)[number];

export const PHRASE_USAGES = ['casual', 'work', 'both'] as const;
export type PhraseUsage = (typeof PHRASE_USAGES)[number];

/** Public ids: `word:<slug>` or `phrase:<slug>`. */
export const RESOURCE_ID = /^(word|phrase):([a-z0-9]+(?:-[a-z0-9]+)*)$/;
export const MAX_SLUG = 80;

/** A stable slug from English text: "How’s it going?" → "hows-it-going". */
export function slugify(text: string): string {
  return text
    .toLowerCase()
    .replace(/['’]/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
}

/** Splits a public id, or null when it isn't one. */
export function parseResourceId(id: string): { type: 'word' | 'phrase'; slug: string } | null {
  if (id.length > MAX_SLUG + 7) return null;
  const m = RESOURCE_ID.exec(id);
  return m ? { type: m[1] as 'word' | 'phrase', slug: m[2]! } : null;
}

const DAY_MS = 86_400_000;

/** 0-based UTC day of the year. */
export function dayOfYear(now: Date): number {
  return Math.floor((Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()) - Date.UTC(now.getUTCFullYear(), 0, 1)) / DAY_MS);
}

/** Today's item from a sorted list: the same all day, for everyone. */
export function ofTheDay<T>(items: readonly T[], now = new Date()): T | null {
  return items.length ? items[dayOfYear(now) % items.length]! : null;
}

export type PickTarget = 'words' | 'phrases';

export interface ResourcePick {
  id: string;
  title: string;
  reason: string;
  topic: ResourceTopic;
  target: PickTarget;
}

export const MAX_PICKS = 3;
export const FILL_REASON = 'Useful at work every day';

const SITUATION_TOPICS: Record<SituationId, ResourceTopic> = {
  meeting: 'Meetings',
  interview: 'Interviews',
  client_email: 'Email',
  presentation: 'Presentations',
  phone_call: 'Phone calls',
  small_talk: 'Small talk',
};

/** Lower-case nouns for titles, e.g. "Words for emails". */
const TOPIC_NOUNS: Record<ResourceTopic, string> = {
  Meetings: 'meetings',
  Email: 'emails',
  Interviews: 'interviews',
  Presentations: 'presentations',
  'Phone calls': 'phone calls',
  'Small talk': 'small talk',
  Negotiation: 'negotiation',
  'Office life': 'office life',
};

/** Writing topics lean on words; spoken ones on ready-made phrases. */
const WORD_TOPICS: ReadonlySet<ResourceTopic> = new Set(['Email', 'Office life']);

function topicOf(r: Recommendation): ResourceTopic | null {
  if (r.kind === 'polish') return 'Email';
  if ((r.kind === 'situation' || r.kind === 'phrase') && r.situation) return SITUATION_TOPICS[r.situation];
  return null;
}

function pick(topic: ResourceTopic, reason: string): ResourcePick {
  const target: PickTarget = WORD_TOPICS.has(topic) ? 'words' : 'phrases';
  return {
    id: `pick:${slugify(topic)}`,
    title: `${target === 'words' ? 'Words' : 'Phrases'} for ${TOPIC_NOUNS[topic]}`,
    reason,
    topic,
    target,
  };
}

/**
 * Up to three picks from the home recommendations, in their order, one per
 * topic. Checks and lessons have no resource. Short lists are filled from
 * unused topics.
 */
export function resourcePicks(items: readonly Recommendation[], max = MAX_PICKS): ResourcePick[] {
  const out: ResourcePick[] = [];
  const used = new Set<ResourceTopic>();
  for (const r of items) {
    const topic = topicOf(r);
    if (!topic || used.has(topic)) continue;
    used.add(topic);
    out.push(pick(topic, r.reason));
    if (out.length >= max) return out;
  }
  for (const topic of RESOURCE_TOPICS) {
    if (out.length >= max) break;
    if (used.has(topic)) continue;
    used.add(topic);
    out.push(pick(topic, FILL_REASON));
  }
  return out;
}

export type TodayPickType = 'word' | 'phrase' | 'mistake';

/**
 * What the top card shows today. A stand-in until the suggestion engine lands:
 * it rotates word, phrase, then a past mistake (a word when there are none yet).
 */
export function todayPickType(now: Date, hasMistakes: boolean): TodayPickType {
  const turn = (['word', 'phrase', 'mistake'] as const)[dayOfYear(now) % 3]!;
  return turn === 'mistake' && !hasMistakes ? 'word' : turn;
}

/** The calendar day (YYYY-MM-DD) in a time zone, so "today" turns at local midnight. */
export function dayIn(timeZone: string, now = new Date()): string {
  // en-CA formats as YYYY-MM-DD.
  return new Intl.DateTimeFormat('en-CA', { timeZone, year: 'numeric', month: '2-digit', day: '2-digit' }).format(now);
}

/** A YYYY-MM-DD day as a Date at UTC midnight, for the day-based rotations. */
export const dayDate = (day: string): Date => new Date(`${day}T00:00:00Z`);

export interface DailyPickChoice {
  type: TodayPickType;
  /** `word:<slug>` or `phrase:<slug>`; null for a mistake. */
  resourceId: string | null;
  mistakeId: string | null;
}

/**
 * The stand-in daily pick: rotate word, phrase and mistake by day, each list
 * indexed by day. Inputs are ids in display order (mistakes newest first).
 * Null only when there is no content at all.
 */
export function chooseDailyPick(
  day: string,
  c: { wordIds: readonly string[]; phraseIds: readonly string[]; mistakeIds: readonly string[] },
): DailyPickChoice | null {
  const at = dayDate(day);
  const type = todayPickType(at, c.mistakeIds.length > 0);
  const mistake = type === 'mistake' ? ofTheDay(c.mistakeIds, at) : null;
  if (mistake) return { type: 'mistake', resourceId: null, mistakeId: mistake };
  const phrase = type === 'phrase' ? ofTheDay(c.phraseIds, at) : null;
  if (phrase) return { type: 'phrase', resourceId: `phrase:${phrase}`, mistakeId: null };
  const word = ofTheDay(c.wordIds, at);
  return word ? { type: 'word', resourceId: `word:${word}`, mistakeId: null } : null;
}
