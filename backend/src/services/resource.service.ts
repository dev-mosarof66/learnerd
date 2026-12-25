import { db } from '../database/data-source';
import { logger } from '../config/logger';
import { LearnerMistake, ResourcePhrase, ResourceWord, type DailyPick, type MistakeSource } from '../models';
import { ensureDailyPick, today } from './daily-pick.service';
import { notFound } from '../utils/errors';
import { homeRecommendations } from './recommendation.service';
import {
  ofTheDay,
  parseResourceId,
  RESOURCE_TOPICS,
  resourcePicks,
  dayDate,
  type PhraseKind,
  type ResourcePick,
  type TodayPickType,
} from './resource-rules';

export type Word = ResourceWord & { saved: boolean };
export type PhraseItem = ResourcePhrase & { saved: boolean };

export interface TodayPick {
  type: TodayPickType;
  word?: Word;
  phrase?: PhraseItem;
  mistake?: LearnerMistake;
}

export interface ResourcesOverview {
  wordOfTheDay: Word | null;
  phraseOfTheDay: PhraseItem | null;
  /** The top card: one word, phrase or past mistake for today. */
  todayPick: TodayPick | null;
  picks: ResourcePick[];
  counts: { words: number; daily: number; idioms: number; verbs: number; mistakes: number; saved: number };
  topics: string[];
}

export interface ListFilter {
  topic?: string;
  q?: string;
  saved?: boolean;
}

export const MAX_MISTAKES = 100;

const wordId = (slug: string) => `word:${slug}`;
const phraseId = (slug: string) => `phrase:${slug}`;

async function savedIds(userId: string): Promise<Set<string>> {
  const rows = (await db.query(`SELECT resource_id FROM saved_resources WHERE user_id = $1`, [userId])) as { resource_id: string }[];
  return new Set(rows.map((r) => r.resource_id));
}

const like = (q: string) => `%${q.replace(/[\\%_]/g, (c) => `\\${c}`)}%`;

const markWords = (rows: ResourceWord[], saved: Set<string>): Word[] => rows.map((w) => ({ ...w, saved: saved.has(wordId(w.id)) }));
const markPhrases = (rows: ResourcePhrase[], saved: Set<string>): PhraseItem[] =>
  rows.map((p) => ({ ...p, saved: saved.has(phraseId(p.id)) }));

/** Turns a stored pick into full content; null when what it points at is gone. */
async function resolvePick(userId: string, pick: DailyPick | null, words: ResourceWord[], saved: Set<string>): Promise<TodayPick | null> {
  if (!pick) return null;
  if (pick.type === 'mistake') {
    const mistake = pick.mistakeId ? await db.getRepository(LearnerMistake).findOneBy({ id: pick.mistakeId, userId }) : null;
    return mistake && { type: 'mistake', mistake };
  }
  const ref = pick.resourceId ? parseResourceId(pick.resourceId) : null;
  if (ref?.type === 'word') {
    const w = words.find((x) => x.id === ref.slug);
    return w ? { type: 'word', word: { ...w, saved: saved.has(wordId(w.id)) } } : null;
  }
  if (ref?.type === 'phrase') {
    const p = await db.getRepository(ResourcePhrase).findOneBy({ id: ref.slug });
    return p ? { type: 'phrase', phrase: { ...p, saved: saved.has(phraseId(p.id)) } } : null;
  }
  return null;
}

/** The Resources home: today's pick, word and phrase, the engine's picks, and counts. */
export async function resourcesOverview(userId: string, now = new Date()): Promise<ResourcesOverview> {
  const [words, daily, kinds, saved, mistakes, recs] = await Promise.all([
    db.getRepository(ResourceWord).find({ order: { sort: 'ASC' } }),
    db.getRepository(ResourcePhrase).find({ where: { kind: 'daily' }, order: { sort: 'ASC' } }),
    db.query(`SELECT kind, count(*)::int AS n FROM resource_phrases GROUP BY kind`) as Promise<{ kind: PhraseKind; n: number }[]>,
    savedIds(userId),
    db.getRepository(LearnerMistake).count({ where: { userId } }),
    homeRecommendations(userId),
  ]);
  // Word and phrase of the day turn at local midnight, like the daily pick.
  const day = today(now);
  const word = ofTheDay(words, dayDate(day));
  const phrase = ofTheDay(daily, dayDate(day));
  const markedWord = word ? { ...word, saved: saved.has(wordId(word.id)) } : null;
  const markedPhrase = phrase ? { ...phrase, saved: saved.has(phraseId(phrase.id)) } : null;
  const fallback = markedWord ? { type: 'word' as const, word: markedWord } : null;
  const todayPick = (await resolvePick(userId, await ensureDailyPick(userId, day), words, saved)) ?? fallback;
  const byKind = Object.fromEntries(kinds.map((k) => [k.kind, k.n])) as Partial<Record<PhraseKind, number>>;
  // Only saves that still point at content count.
  const known = await db.query(
    `SELECT count(*)::int AS n FROM saved_resources s
      WHERE s.user_id = $1
        AND (s.resource_id IN (SELECT 'word:' || id FROM resource_words) OR s.resource_id IN (SELECT 'phrase:' || id FROM resource_phrases))`,
    [userId],
  );
  return {
    wordOfTheDay: markedWord,
    phraseOfTheDay: markedPhrase,
    todayPick,
    picks: resourcePicks(recs.items),
    counts: {
      words: words.length,
      daily: byKind.daily ?? 0,
      idioms: byKind.idioms ?? 0,
      verbs: byKind.verbs ?? 0,
      mistakes,
      saved: (known as { n: number }[])[0]?.n ?? 0,
    },
    topics: [...RESOURCE_TOPICS],
  };
}

export async function listWords(userId: string, f: ListFilter): Promise<Word[]> {
  const qb = db.getRepository(ResourceWord).createQueryBuilder('w').orderBy('w.sort', 'ASC');
  if (f.topic) qb.andWhere('w.topic = :topic', { topic: f.topic });
  if (f.q) qb.andWhere(`(w.word ILIKE :q ESCAPE '\\' OR w.meaning ILIKE :q ESCAPE '\\')`, { q: like(f.q) });
  if (f.saved) {
    qb.andWhere(`('word:' || w.id) IN (SELECT resource_id FROM saved_resources WHERE user_id = :userId)`, { userId });
  }
  const [rows, saved] = await Promise.all([qb.getMany(), savedIds(userId)]);
  return markWords(rows, saved);
}

export async function listPhrases(userId: string, f: ListFilter & { kind?: PhraseKind }): Promise<PhraseItem[]> {
  const qb = db.getRepository(ResourcePhrase).createQueryBuilder('p').orderBy('p.sort', 'ASC');
  if (f.kind) qb.andWhere('p.kind = :kind', { kind: f.kind });
  if (f.topic) qb.andWhere('p.topic = :topic', { topic: f.topic });
  if (f.q) qb.andWhere(`(p.phrase ILIKE :q ESCAPE '\\' OR p.meaning ILIKE :q ESCAPE '\\')`, { q: like(f.q) });
  if (f.saved) {
    qb.andWhere(`('phrase:' || p.id) IN (SELECT resource_id FROM saved_resources WHERE user_id = :userId)`, { userId });
  }
  const [rows, saved] = await Promise.all([qb.getMany(), savedIds(userId)]);
  return markPhrases(rows, saved);
}

/** Saves or unsaves a word or phrase. Both are safe to repeat. Unknown ids are 404. */
export async function setSaved(userId: string, id: string, saved: boolean): Promise<void> {
  const ref = parseResourceId(id);
  if (!ref) throw notFound('Resource');
  const repo = ref.type === 'word' ? db.getRepository(ResourceWord) : db.getRepository(ResourcePhrase);
  if (!(await repo.exists({ where: { id: ref.slug } }))) throw notFound('Resource');
  if (saved) {
    await db.query(`INSERT INTO saved_resources (user_id, resource_id) VALUES ($1, $2) ON CONFLICT DO NOTHING`, [userId, id]);
  } else {
    await db.query(`DELETE FROM saved_resources WHERE user_id = $1 AND resource_id = $2`, [userId, id]);
  }
}

export async function listMistakes(userId: string): Promise<LearnerMistake[]> {
  return db.getRepository(LearnerMistake).find({ where: { userId }, order: { createdAt: 'DESC' }, take: MAX_MISTAKES });
}

/**
 * Keeps corrections for Review mistakes. Repeats are skipped by the unique key.
 * Never throws: a failed write must not break the answer the learner is waiting for.
 */
export async function recordMistakes(
  userId: string,
  source: MistakeSource,
  changes: readonly { before: string; after: string; why: string }[],
): Promise<void> {
  const rows = changes.filter((c) => c.before.trim() && c.before.trim() !== c.after.trim());
  if (!rows.length) return;
  try {
    for (const c of rows) {
      await db.query(
        `INSERT INTO learner_mistakes (user_id, source, before, after, why) VALUES ($1, $2, $3, $4, $5)
         ON CONFLICT (user_id, before, after) DO NOTHING`,
        [userId, source, c.before, c.after, c.why],
      );
    }
  } catch (err) {
    logger.warn({ err: err instanceof Error ? err.message : String(err) }, 'Could not record mistakes');
  }
}
