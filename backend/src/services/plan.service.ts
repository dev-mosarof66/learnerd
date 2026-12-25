import { In } from 'typeorm';
import { db } from '../database/data-source';
import { AssessmentResult, LearningPlan, PlanActivity, type PlanInputs } from '../models';
import { conflict, notFound } from '../utils/errors';
import type { Mode } from '../utils/levels';
import { plansQueue } from '../config/queues';
import { getPreferences, requireActiveMode } from './profile.service';

/** The latest level check in this mode, and its two weakest skills. */
async function latestCheck(userId: string, mode: Mode): Promise<{ resultId: string | null; focus: string[] }> {
  const r = await db.getRepository(AssessmentResult).findOne({ where: { userId, mode }, order: { createdAt: 'DESC' } });
  if (!r) return { resultId: null, focus: [] };
  const skills: [string, number | null][] = [
    ['Grammar', r.grammar],
    ['Listening', r.listening],
    ['Speaking', r.speaking],
    ['Writing', r.writing],
  ];
  const focus = skills
    .filter((s): s is [string, number] => s[1] !== null)
    .sort((a, b) => a[1] - b[1])
    .slice(0, 2)
    .map((s) => s[0]);
  return { resultId: r.id, focus };
}

/**
 * Snapshots the learner's level and preferences into a new plan version and
 * hands the build to the worker. Unconfirmed drafts of the mode are retired.
 */
export async function requestPlan(userId: string): Promise<LearningPlan> {
  const mode = await requireActiveMode(userId);
  if (mode.levelScore === null) throw conflict('no_level', 'Take the level check (or choose beginner) before building a plan.');
  const prefs = await getPreferences(userId);
  const check = await latestCheck(userId, mode.mode);
  const inputs: PlanInputs = {
    mode: mode.mode,
    levelScore: mode.levelScore,
    daysPerWeek: prefs.daysPerWeek,
    minutesPerDay: prefs.minutesPerDay,
    interests: prefs.interests,
    focus: check.focus,
    resultId: check.resultId,
  };

  const plan = await db.transaction(async (m) => {
    // Serialise version numbers per learner.
    await m.query('SELECT pg_advisory_xact_lock(hashtext($1))', [`plan:${userId}`]);
    await m.update(LearningPlan, { userId, mode: mode.mode, status: In(['building', 'ready']) }, { status: 'superseded' });
    const [{ max }] = (await m.query('SELECT COALESCE(max(version), 0) AS max FROM learning_plans WHERE user_id = $1 AND mode = $2', [
      userId,
      mode.mode,
    ])) as [{ max: number }];
    return m.save(m.create(LearningPlan, { userId, mode: mode.mode, version: Number(max) + 1, status: 'building', inputs }));
  });

  await plansQueue().add('build', { planId: plan.id }, { jobId: plan.id });
  return plan;
}

export async function getPlan(userId: string, id: string): Promise<LearningPlan> {
  const p = await db.getRepository(LearningPlan).findOneBy({ id, userId });
  if (!p) throw notFound('Plan');
  return p;
}

/** The active plan for the active mode, else the newest draft (so the app can poll a build). */
export async function currentPlan(userId: string): Promise<LearningPlan | null> {
  const mode = await requireActiveMode(userId);
  const repo = db.getRepository(LearningPlan);
  return (
    (await repo.findOne({ where: { userId, mode: mode.mode, status: 'active' }, order: { version: 'DESC' } })) ??
    (await repo.findOne({ where: { userId, mode: mode.mode, status: In(['building', 'ready', 'failed']) }, order: { version: 'DESC' } }))
  );
}

export async function activities(userId: string, id: string): Promise<PlanActivity[]> {
  await getPlan(userId, id);
  return db.getRepository(PlanActivity).find({ where: { planId: id }, order: { dayIndex: 'ASC' } });
}

/** Makes a ready plan the active one for its mode. Confirming twice is fine. */
export async function confirm(userId: string, id: string): Promise<LearningPlan> {
  return db.transaction(async (m) => {
    const p = await m.findOne(LearningPlan, { where: { id, userId }, lock: { mode: 'pessimistic_write' } });
    if (!p) throw notFound('Plan');
    if (p.status === 'active') return p;
    if (p.status !== 'ready') throw conflict('plan_not_ready', p.status === 'building' ? 'The plan is still being built.' : `A ${p.status} plan can't be confirmed.`);
    await m.update(LearningPlan, { userId, mode: p.mode, status: 'active' }, { status: 'superseded' });
    p.status = 'active';
    p.confirmedAt = new Date();
    return m.save(p);
  });
}

export async function planHistory(userId: string): Promise<LearningPlan[]> {
  return db.getRepository(LearningPlan).find({ where: { userId }, order: { createdAt: 'DESC' }, take: 50 });
}
