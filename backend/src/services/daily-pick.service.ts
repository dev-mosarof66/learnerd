/**
 * The Resources top card: one word, phrase or past mistake per learner per day.
 * The worker writes it each night; requests read it, and fill it in when the
 * job hasn't reached a learner yet (new learners, guests, before the first run).
 */
import { env } from '../config/env';
import { logger } from '../config/logger';
import { db } from '../database/data-source';
import { DailyPick } from '../models';
import { chooseDailyPick, dayIn, type DailyPickChoice } from './resource-rules';

/** Today in DAILY_PICKS_TZ, as YYYY-MM-DD. */
export const today = (now = new Date()) => dayIn(env.DAILY_PICKS_TZ, now);

/** Days of picks kept; older rows are pruned by the nightly job. */
export const KEEP_DAYS = 30;
const BATCH = 500;
/** Same window as Review mistakes. */
const RECENT_MISTAKES = 100;

export interface PickContent {
  wordIds: string[];
  phraseIds: string[];
}

/** Content every learner chooses from: loaded once per job run. */
export async function loadPickContent(): Promise<PickContent> {
  const [words, phrases] = await Promise.all([
    db.query(`SELECT id FROM resource_words ORDER BY sort`) as Promise<{ id: string }[]>,
    db.query(`SELECT id FROM resource_phrases WHERE kind = 'daily' ORDER BY sort`) as Promise<{ id: string }[]>,
  ]);
  return { wordIds: words.map((w) => w.id), phraseIds: phrases.map((p) => p.id) };
}

/**
 * Decides a learner's pick for a day. This is the one place to swap in the
 * real suggestion engine; today it is the rotation in `chooseDailyPick`.
 */
export async function decideDailyPick(userId: string, day: string, content?: PickContent): Promise<DailyPickChoice | null> {
  const [c, mistakes] = await Promise.all([
    content ?? loadPickContent(),
    db.query(`SELECT id FROM learner_mistakes WHERE user_id = $1 ORDER BY created_at DESC LIMIT $2`, [userId, RECENT_MISTAKES]) as Promise<
      { id: string }[]
    >,
  ]);
  return chooseDailyPick(day, { ...c, mistakeIds: mistakes.map((m) => m.id) });
}

const findPick = (userId: string, day: string) => db.getRepository(DailyPick).findOneBy({ userId, day });

/** The stored pick, or a new one decided and stored now. Concurrent callers end up with the same row. */
export async function ensureDailyPick(userId: string, day: string, content?: PickContent): Promise<DailyPick | null> {
  const found = await findPick(userId, day);
  if (found) return found;
  const choice = await decideDailyPick(userId, day, content);
  if (!choice) return null;
  await db.query(
    `INSERT INTO daily_picks (user_id, day, type, resource_id, mistake_id) VALUES ($1, $2, $3, $4, $5)
     ON CONFLICT (user_id, day) DO NOTHING`,
    [userId, day, choice.type, choice.resourceId, choice.mistakeId],
  );
  return findPick(userId, day);
}

/**
 * The nightly job: today's pick for every signed-in learner who has none yet,
 * in batches. Guests get theirs on their next visit. Safe to re-run.
 */
export async function precomputeDailyPicks(day = today()): Promise<{ created: number; failed: number }> {
  const content = await loadPickContent();
  let created = 0;
  let failed = 0;
  let after = '00000000-0000-0000-0000-000000000000';
  for (;;) {
    const users = (await db.query(
      `SELECT u.id FROM users u
        WHERE u.status = 'active' AND u.id > $1
          AND NOT EXISTS (SELECT 1 FROM daily_picks d WHERE d.user_id = u.id AND d.day = $2)
        ORDER BY u.id LIMIT $3`,
      [after, day, BATCH],
    )) as { id: string }[];
    if (!users.length) break;
    for (const { id } of users) {
      try {
        if (await ensureDailyPick(id, day, content)) created++;
      } catch (err) {
        failed++;
        logger.warn({ err: err instanceof Error ? err.message : String(err), userId: id }, 'Daily pick failed');
      }
    }
    after = users[users.length - 1]!.id;
  }
  await db.query(`DELETE FROM daily_picks WHERE day < $1::date - $2::int`, [day, KEEP_DAYS]);
  return { created, failed };
}
