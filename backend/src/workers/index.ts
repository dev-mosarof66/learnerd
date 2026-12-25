import 'reflect-metadata';
import { Worker, type Job } from 'bullmq';
import { db } from '../database/data-source';
import { sms } from '../config/env';
import { logger } from '../config/logger';
import { closeQueues, QueueName, type DailyPicksJob, type PlanJob, type PushJob, type ReminderJob, type SmsJob } from '../config/queues';
import { createRedis } from '../config/redis';
import { buildPlan, markPlanFailed } from './jobs/build-plan.job';
import { runDailyPicks, scheduleDailyPicks } from './jobs/daily-picks.job';
import { sendPush } from './jobs/send-push.job';
import { sendReminder } from './jobs/send-reminder.job';
import { sendSms } from './jobs/send-sms.job';

async function main() {
  await db.initialize();

  // Each worker blocks on its own connection.
  const workers = [
    new Worker<PlanJob>(QueueName.plans, buildPlan, { connection: createRedis({ forWorker: true }), concurrency: 5 }),
    new Worker<SmsJob>(QueueName.sms, sendSms, { connection: createRedis({ forWorker: true }), concurrency: 10 }),
    new Worker<ReminderJob>(QueueName.reminders, sendReminder, { connection: createRedis({ forWorker: true }), concurrency: 10 }),
    new Worker<PushJob>(QueueName.push, sendPush, { connection: createRedis({ forWorker: true }), concurrency: 10 }),
    // One run at a time: it walks every learner itself.
    new Worker<DailyPicksJob>(QueueName.dailyPicks, runDailyPicks, { connection: createRedis({ forWorker: true }), concurrency: 1 }),
  ];

  for (const w of workers) {
    w.on('failed', (job: Job | undefined, err) => {
      logger.error({ err, queue: w.name, jobId: job?.id, attempt: job?.attemptsMade }, 'Job failed');
      const final = job && job.attemptsMade >= (job.opts.attempts ?? 1);
      if (final && w.name === QueueName.plans) void markPlanFailed((job.data as PlanJob).planId).catch(() => undefined);
    });
    w.on('error', (err) => logger.error({ err, queue: w.name }, 'Worker error'));
  }
  logger.info({ queues: workers.map((w) => w.name) }, 'Worker running');

  // A failed registration is logged, not fatal: the other queues keep working, and requests fill picks in.
  await scheduleDailyPicks()
    .then(() => logger.info({ scheduler: 'daily-picks' }, 'Daily picks scheduled'))
    .catch((err) => logger.error({ err }, 'Could not schedule daily picks'));
  // Names only, never values.
  logger.info(
    sms.real ? { smsKey: sms.keyName } : {},
    sms.real ? 'SMS codes go out through sms.net.bd' : 'No sms.net.bd key: SMS codes are only printed',
  );

  let closing = false;
  const shutdown = async (signal: string) => {
    if (closing) return;
    closing = true;
    logger.info({ signal }, 'Worker shutting down');
    const force = setTimeout(() => process.exit(1), 15_000);
    force.unref();
    await Promise.allSettled(workers.map((w) => w.close()));
    await closeQueues();
    await db.destroy().catch(() => undefined);
    process.exit(0);
  };
  process.on('SIGTERM', () => void shutdown('SIGTERM'));
  process.on('SIGINT', () => void shutdown('SIGINT'));
}

main().catch((err) => {
  logger.fatal({ err }, 'Worker failed to start');
  process.exit(1);
});
