import type { Job } from 'bullmq';
import { db } from '../../database/data-source';
import { LearningPlan, PlanActivity } from '../../models';
import { logger } from '../../config/logger';
import type { PlanJob } from '../../config/queues';
import { forecast, planTitle, weekOne } from '../../services/plan-generator';

/** Builds week 1 and the forecast, then marks the plan ready. Safe to retry. */
export async function buildPlan(job: Job<PlanJob>): Promise<void> {
  const { planId } = job.data;
  await db.transaction(async (m) => {
    const plan = await m.findOne(LearningPlan, { where: { id: planId }, lock: { mode: 'pessimistic_write' } });
    if (!plan || plan.status !== 'building') {
      logger.info({ planId, status: plan?.status }, 'Plan no longer building; skipped');
      return;
    }
    await m.delete(PlanActivity, { planId });
    await m.insert(
      PlanActivity,
      weekOne(plan.inputs).map((a) => ({ ...a, planId })),
    );
    await m.update(LearningPlan, { id: planId }, { status: 'ready', title: planTitle(plan.mode), forecast: forecast(plan.inputs) });
  });
  logger.info({ planId }, 'Plan ready');
}

/** After the last retry, the app should see "failed" rather than spin forever. */
export async function markPlanFailed(planId: string): Promise<void> {
  await db.getRepository(LearningPlan).update({ id: planId, status: 'building' }, { status: 'failed' });
}
