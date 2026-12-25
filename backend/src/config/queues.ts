import { Queue } from 'bullmq';
import { redis } from './redis';

/** Queue names, shared by the API (producers) and the worker (consumers). */
export const QueueName = {
  plans: 'plans',
  sms: 'sms',
  reminders: 'reminders',
  push: 'push',
  dailyPicks: 'daily-picks',
} as const;

export type PlanJob = { planId: string };
export type SmsJob = { phone: string; code: string };
export type ReminderJob = { userId: string };
export type PushJob = { notificationId: string };
/** Empty: the job works out the day itself when it runs. */
export type DailyPicksJob = Record<string, never>;

const defaults = {
  attempts: 3,
  backoff: { type: 'exponential' as const, delay: 2000 },
  removeOnComplete: { age: 24 * 3600, count: 1000 },
  removeOnFail: { age: 7 * 24 * 3600 },
};

/** Queues are made on first use, so importing this never touches Redis. */
const opened = new Set<Queue>();

function lazy<T>(make: () => Queue<T>): () => Queue<T> {
  let q: Queue<T> | undefined;
  return () => {
    if (!q) {
      q = make();
      opened.add(q as Queue);
    }
    return q;
  };
}

export const plansQueue = lazy(() => new Queue<PlanJob>(QueueName.plans, { connection: redis, defaultJobOptions: defaults }));

// One-time codes must not linger in Redis.
export const smsQueue = lazy(
  () =>
    new Queue<SmsJob>(QueueName.sms, {
      connection: redis,
      defaultJobOptions: { ...defaults, removeOnComplete: true, removeOnFail: { age: 3600 } },
    }),
);

export const remindersQueue = lazy(() => new Queue<ReminderJob>(QueueName.reminders, { connection: redis, defaultJobOptions: defaults }));

export const pushQueue = lazy(() => new Queue<PushJob>(QueueName.push, { connection: redis, defaultJobOptions: defaults }));

export const dailyPicksQueue = lazy(
  () =>
    new Queue<DailyPicksJob>(QueueName.dailyPicks, {
      connection: redis,
      defaultJobOptions: { ...defaults, removeOnComplete: { count: 30 } },
    }),
);

/** Closes the queues that were opened. */
export async function closeQueues(): Promise<void> {
  await Promise.allSettled([...opened].map((q) => q.close()));
}
