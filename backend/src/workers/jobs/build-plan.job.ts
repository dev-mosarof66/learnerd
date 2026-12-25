import type { Job } from 'bullmq';
import { db } from '../../database/data-source';
import { env } from '../../config/env';
import { LearnerProfile, LearningPlan, PlanActivity, User, type PlanSource } from '../../models';
import { logger } from '../../config/logger';
import type { PlanJob } from '../../config/queues';
import { notifyQuietly } from '../../services/notification.service';
import { writePlan, type AiPlan } from '../../services/plan-ai';
import { loadEvidence } from '../../services/plan-evidence';
import { assembleWeek, forecast, lessonCount, planTitle, weekOne } from '../../services/plan-generator';

/** Gemini's week, or null when it is off or fails (the rules take over). */
async function aiWeek(plan: LearningPlan): Promise<AiPlan | null> {
  if (!env.GEMINI_API_KEY) return null;
  const started = Date.now();
  try {
    const [evidence, profile] = await Promise.all([
      loadEvidence(plan.inputs.resultId),
      db.getRepository(LearnerProfile).findOneBy({ userId: plan.userId }),
    ]);
    const week = await writePlan({
      inputs: plan.inputs,
      evidence,
      lessons: lessonCount(plan.inputs),
      displayName: profile?.displayName ?? null,
    });
    logger.info({ planId: plan.id, ms: Date.now() - started, evidence: Boolean(evidence) }, 'Gemini wrote the plan');
    return week;
  } catch (err) {
    logger.warn({ err, planId: plan.id, ms: Date.now() - started }, 'Gemini plan failed; using the starter plan');
    return null;
  }
}

/**
 * Writes week 1 (Gemini first, the fixed rules as fallback) and the forecast,
 * then marks the plan ready. Gemini is called outside the transaction so no
 * row lock is held while it thinks. Safe to retry.
 */
export async function buildPlan(job: Job<PlanJob>): Promise<void> {
  const { planId } = job.data;
  const draft = await db.getRepository(LearningPlan).findOneBy({ id: planId });
  if (!draft || draft.status !== 'building') {
    logger.info({ planId, status: draft?.status }, 'Plan no longer building; skipped');
    return;
  }

  const ai = await aiWeek(draft);
  const source: PlanSource = ai ? 'ai' : 'rules';
  const activities = ai ? assembleWeek(draft.inputs, ai.lessons) : weekOne(draft.inputs);

  const ready = await db.transaction(async (m) => {
    const plan = await m.findOne(LearningPlan, { where: { id: planId }, lock: { mode: 'pessimistic_write' } });
    // A rebuild may have superseded it while Gemini was writing.
    if (!plan || plan.status !== 'building') {
      logger.info({ planId, status: plan?.status }, 'Plan no longer building; skipped');
      return false;
    }
    await m.delete(PlanActivity, { planId });
    await m.insert(
      PlanActivity,
      activities.map((a) => ({ ...a, planId })),
    );
    await m.update(
      LearningPlan,
      { id: planId },
      {
        status: 'ready',
        title: ai?.title ?? planTitle(plan.mode),
        summary: ai?.summary ?? null,
        source,
        forecast: forecast(plan.inputs),
      },
    );
    return true;
  });
  if (!ready) return;
  logger.info({ planId, source }, 'Plan ready');

  // A guest is still in onboarding, watching the build.
  const user = await db.getRepository(User).findOneBy({ id: draft.userId });
  if (user?.status === 'active') {
    await notifyQuietly(user.id, {
      type: 'plan_ready',
      title: 'Your new plan is ready',
      body: ai?.title ? `This week: ${ai.title}` : 'Open your path to see this week.',
      dedupeKey: `plan:${planId}`,
    });
  }
}

/** After the last retry, the app should see "failed" rather than spin forever. */
export async function markPlanFailed(planId: string): Promise<void> {
  await db.getRepository(LearningPlan).update({ id: planId, status: 'building' }, { status: 'failed' });
}
