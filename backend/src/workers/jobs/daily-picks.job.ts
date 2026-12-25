import type { Job } from 'bullmq';
import { env } from '../../config/env';
import { logger } from '../../config/logger';
import { dailyPicksQueue, type DailyPicksJob } from '../../config/queues';
import { precomputeDailyPicks, today } from '../../services/daily-pick.service';

const SCHEDULER_ID = 'daily-picks';

/** Registers the nightly run. Upserting on every start picks up a changed cron or zone. */
export async function scheduleDailyPicks(): Promise<void> {
  await dailyPicksQueue().upsertJobScheduler(
    SCHEDULER_ID,
    { pattern: env.DAILY_PICKS_CRON, tz: env.DAILY_PICKS_TZ },
    { name: 'daily-picks', data: {} },
  );
}

/** Safe to retry: learners who already have today's pick are skipped. */
export async function runDailyPicks(_job: Job<DailyPicksJob>): Promise<void> {
  const day = today();
  const started = Date.now();
  const { created, failed } = await precomputeDailyPicks(day);
  logger.info({ day, created, failed, ms: Date.now() - started }, 'Daily picks computed');
}
