import type { EntityManager } from 'typeorm';
import { db } from '../database/data-source';
import {
  AssessmentItem,
  AssessmentResponse,
  AssessmentResult,
  AssessmentSession,
  type Section,
} from '../models';
import { randomToken, sameHex, sha256 } from '../utils/crypto';
import { AppError, conflict, notFound } from '../utils/errors';
import { levelLabel, type Mode } from '../utils/levels';
import { switchMode } from './profile.service';
import {
  BLUEPRINT,
  SECTIONS,
  START_THETA,
  isAdaptive,
  levelRange,
  overallScore,
  pickItem,
  speakingScore,
  thetaToScore,
  updateTheta,
  writingScore,
} from './assessment-engine';

export type Answer =
  | { choice: number }
  | { notSure: true }
  | { seconds: number }
  | { skip: true }
  | { text: string };

/**
 * Who is asking: a signed-in learner, the holder of the check's token, or
 * both. A check taken before login is reachable with its token only.
 */
export interface Actor {
  userId?: string;
  token?: string;
}

function canAccess(s: AssessmentSession, actor: Actor): boolean {
  if (actor.userId && s.userId === actor.userId) return true;
  return Boolean(actor.token && s.tokenHash && sameHex(s.tokenHash, sha256(actor.token)));
}

async function lockSession(m: EntityManager, actor: Actor, id: string): Promise<AssessmentSession> {
  const s = await m.findOne(AssessmentSession, { where: { id }, lock: { mode: 'pessimistic_write' } });
  // Same answer for "missing" and "not yours", so ids can't be probed.
  if (!s || !canAccess(s, actor)) throw notFound('Level check');
  return s;
}

export async function getSession(actor: Actor, id: string): Promise<AssessmentSession> {
  const s = await db.getRepository(AssessmentSession).findOneBy({ id });
  if (!s || !canAccess(s, actor)) throw notFound('Level check');
  return s;
}

/**
 * Starts a check for a mode. Anyone may start one (it runs before login);
 * the returned token is the only way back into it. A signed-in learner's
 * unfinished check is resumed instead, and the mode becomes active.
 * `beginner` records the "complete beginner" skip as an A1 result.
 */
export async function startAssessment(
  userId: string | null,
  mode: Mode,
  beginner: boolean,
): Promise<{ session: AssessmentSession; token: string | null }> {
  if (userId) await switchMode(userId, mode);
  return db.transaction(async (m) => {
    if (userId) {
      const open = await m.findOne(AssessmentSession, {
        where: [
          { userId, mode, status: 'in_progress' },
          { userId, mode, status: 'paused' },
        ],
        order: { startedAt: 'DESC' },
      });
      if (open && !beginner) return { session: open, token: null };
      if (open) await m.update(AssessmentSession, { id: open.id }, { status: 'skipped', completedAt: new Date() });
    }

    const token = randomToken();
    const base = { userId, mode, tokenHash: sha256(token) };
    if (beginner) {
      const session = await m.save(
        m.create(AssessmentSession, { ...base, status: 'skipped', section: null, thetas: {}, completedAt: new Date() }),
      );
      await saveResult(m, session, { grammar: 0, listening: 0, speaking: null, writing: null });
      return { session, token };
    }
    const session = await m.save(m.create(AssessmentSession, { ...base, section: 'grammar', thetas: { grammar: START_THETA } }));
    return { session, token };
  });
}

/** Items a section can still offer this learner, for this mode. */
async function candidates(m: EntityManager, s: AssessmentSession, section: Section): Promise<AssessmentItem[]> {
  return m
    .createQueryBuilder(AssessmentItem, 'i')
    .where('i.section = :section AND i.active', { section })
    .andWhere("(cardinality(i.modes) = 0 OR :mode = ANY(i.modes))", { mode: s.mode })
    .andWhere('i.id NOT IN (SELECT r.item_id FROM assessment_responses r WHERE r.session_id = :sid AND r.item_id IS NOT NULL)', { sid: s.id })
    .getMany();
}

/** Moves to the next section (or finishes), seeding listening θ from grammar. */
function advance(s: AssessmentSession, from: Section | null = s.section): void {
  let i = from ? SECTIONS.indexOf(from) + 1 : SECTIONS.length;
  let next = SECTIONS[i] ?? null;
  if (next === 'speaking' && s.speakingSkipped) next = SECTIONS[++i] ?? null;
  s.section = next;
  s.sectionIndex = 0;
  s.currentItemId = null;
  if (next === 'listening') s.thetas = { ...s.thetas, listening: s.thetas.grammar ?? START_THETA };
}

export type NextItem = { done: true } | { section: Section; index: number; total: number; item: AssessmentItem };

/**
 * The server decides the path. Asking again before answering returns the
 * same item, so a dropped connection can't skip or reroll a question.
 */
export async function nextItem(actor: Actor, id: string): Promise<NextItem> {
  return db.transaction(async (m) => {
    const s = await lockSession(m, actor, id);
    if (s.status !== 'in_progress') throw conflict('not_in_progress', 'This level check is not in progress.');

    if (s.currentItemId && s.section) {
      const item = await m.findOneByOrFail(AssessmentItem, { id: s.currentItemId });
      return { section: s.section, index: s.sectionIndex + 1, total: BLUEPRINT[s.section], item };
    }

    while (s.section) {
      const section = s.section;
      const pool = await candidates(m, s, section);
      const theta = s.thetas[section] ?? s.thetas.grammar ?? START_THETA;
      const item = pickItem(theta, pool);
      if (!item) {
        advance(s); // the bank ran out for this section: move on
        continue;
      }
      s.currentItemId = item.id;
      await m.save(s);
      await m.increment(AssessmentItem, { id: item.id }, 'exposureCount', 1);
      return { section, index: s.sectionIndex + 1, total: BLUEPRINT[section], item };
    }
    await m.save(s);
    return { done: true };
  });
}

/** Records the answer to the item on screen and moves the check on. */
export async function respond(actor: Actor, id: string, itemId: string, answer: Answer) {
  return db.transaction(async (m) => {
    const s = await lockSession(m, actor, id);
    if (s.status !== 'in_progress') throw conflict('not_in_progress', 'This level check is not in progress.');
    if (!s.section || s.currentItemId !== itemId) throw conflict('stale_item', 'That item is not the current one. Ask for the next item.');
    const section = s.section;
    const item = await m.findOneByOrFail(AssessmentItem, { id: itemId });

    let correct: boolean | null = null;
    let score: number | null = null;
    let thetaBefore: number | null = null;
    let thetaAfter: number | null = null;

    const bad = (msg: string) => new AppError(422, 'validation_failed', msg);
    if (isAdaptive(section)) {
      if ('choice' in answer) correct = answer.choice === item.answerKey?.answer;
      else if ('notSure' in answer) correct = false;
      else throw bad('Answer with a choice, or "not sure".');
      thetaBefore = s.thetas[section] ?? START_THETA;
      thetaAfter = updateTheta(thetaBefore, item.level, correct, s.sectionIndex);
      s.thetas = { ...s.thetas, [section]: thetaAfter };
    } else if (section === 'speaking') {
      if ('skip' in answer) s.speakingSkipped = true;
      else if ('seconds' in answer) score = speakingScore(answer.seconds);
      else throw bad('Answer with the recording length, or skip.');
    } else {
      if (!('text' in answer)) throw bad('Answer with your text.');
      score = writingScore(answer.text, item.answerKey?.keywords);
    }

    await m.save(
      m.create(AssessmentResponse, {
        sessionId: s.id,
        itemId,
        section,
        position: s.sectionIndex + 1,
        answer,
        correct,
        score,
        thetaBefore,
        thetaAfter,
      }),
    );

    s.currentItemId = null;
    s.sectionIndex += 1;
    if (s.speakingSkipped && section === 'speaking') advance(s, 'speaking');
    else if (s.sectionIndex >= BLUEPRINT[section]) advance(s);
    await m.save(s);

    return { accepted: true, section: s.section, index: s.sectionIndex, total: s.section ? BLUEPRINT[s.section] : null, done: s.section === null };
  });
}

export async function setPaused(actor: Actor, id: string, paused: boolean): Promise<AssessmentSession> {
  return db.transaction(async (m) => {
    const s = await lockSession(m, actor, id);
    const from = paused ? 'in_progress' : 'paused';
    if (s.status !== from) throw conflict('bad_state', `Only a check that is ${from.replace('_', ' ')} can be ${paused ? 'paused' : 'resumed'}.`);
    s.status = paused ? 'paused' : 'in_progress';
    return m.save(s);
  });
}

/** Stores the learner's level for a mode. */
async function recordLevel(m: EntityManager, userId: string, mode: Mode, score: number, label: string): Promise<void> {
  await m.query(
    `INSERT INTO learner_modes (user_id, mode, is_active, level_score, level_label, assessed_at)
     VALUES ($1, $2, false, $3, $4, now())
     ON CONFLICT (user_id, mode) DO UPDATE SET level_score = EXCLUDED.level_score, level_label = EXCLUDED.level_label, assessed_at = now()`,
    [userId, mode, score, label],
  );
}

/** Turns the answers into section scores, a level and a range. */
async function saveResult(
  m: EntityManager,
  s: AssessmentSession,
  scores: { grammar: number | null; listening: number | null; speaking: number | null; writing: number | null },
): Promise<AssessmentResult> {
  const overall = overallScore(scores);
  const range = levelRange(s.mode, overall);
  const label = levelLabel(s.mode, overall);
  const result = await m.save(
    m.create(AssessmentResult, {
      sessionId: s.id,
      userId: s.userId,
      mode: s.mode,
      ...scores,
      overall,
      levelLabel: label,
      rangeLow: range.low,
      rangeHigh: range.high,
    }),
  );
  if (s.userId) await recordLevel(m, s.userId, s.mode, overall, label);
  return result;
}

/** Finishes the check. Safe to call twice: the second call returns the same result. */
export async function complete(actor: Actor, id: string): Promise<AssessmentResult> {
  return db.transaction(async (m) => {
    const s = await lockSession(m, actor, id);
    const existing = await m.findOneBy(AssessmentResult, { sessionId: s.id });
    if (existing) return existing;
    if (s.status !== 'in_progress' || s.section !== null) throw conflict('not_finished', 'Answer every section before finishing.');

    const responses = await m.findBy(AssessmentResponse, { sessionId: s.id });
    const avg = (section: Section) => {
      const v = responses.filter((r) => r.section === section && r.score !== null).map((r) => r.score!);
      return v.length ? Math.round(v.reduce((a, b) => a + b, 0) / v.length) : null;
    };
    const answered = (section: Section) => responses.some((r) => r.section === section);
    const scores = {
      grammar: answered('grammar') ? thetaToScore(s.thetas.grammar ?? START_THETA) : null,
      listening: answered('listening') ? thetaToScore(s.thetas.listening ?? START_THETA) : null,
      speaking: s.speakingSkipped ? null : avg('speaking'),
      writing: avg('writing'),
    };

    s.status = 'completed';
    s.completedAt = new Date();
    await m.save(s);
    return saveResult(m, s, scores);
  });
}

export async function getResult(actor: Actor, id: string): Promise<AssessmentResult> {
  await getSession(actor, id);
  const r = await db.getRepository(AssessmentResult).findOneBy({ sessionId: id });
  if (!r) throw notFound('Result');
  return r;
}

/**
 * Gives a check taken before login to the signed-in learner: the session and
 * result move to them, and the mode gets its level (and becomes active if
 * they have none). Claiming your own check again is a no-op.
 */
export async function claim(userId: string, id: string, token: string): Promise<AssessmentResult> {
  const result = await db.transaction(async (m) => {
    const s = await lockSession(m, { token }, id);
    if (s.userId && s.userId !== userId) throw conflict('already_claimed', 'This level check belongs to another account.');
    const r = await m.findOneBy(AssessmentResult, { sessionId: s.id });
    if (!r) throw conflict('not_finished', 'Finish the level check before saving it.');
    await m.update(AssessmentSession, { id: s.id }, { userId });
    await m.update(AssessmentResult, { id: r.id }, { userId });
    await recordLevel(m, userId, s.mode, r.overall, r.levelLabel);
    await m.query(
      `UPDATE learner_modes SET is_active = true WHERE user_id = $1 AND mode = $2
         AND NOT EXISTS (SELECT 1 FROM learner_modes WHERE user_id = $1 AND is_active)`,
      [userId, s.mode],
    );
    return { ...r, userId };
  });
  return result;
}

export async function history(userId: string): Promise<AssessmentResult[]> {
  return db.getRepository(AssessmentResult).find({ where: { userId }, order: { createdAt: 'DESC' }, take: 50 });
}
