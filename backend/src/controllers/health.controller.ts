import type { Request, Response } from 'express';
import { redis } from '../config/redis';
import { db } from '../database/data-source';
import { eventLoopLag } from '../middlewares/load-shedding';

type Health = { status: 'ok' | 'degraded'; db: boolean; redis: boolean };

let cached: { at: number; value: Health } | null = null;
let inFlight: Promise<Health> | null = null;

/** Resolves false if the check doesn't answer within 1.5 s. */
const within = (p: Promise<boolean>) => Promise.race([p, new Promise<boolean>((r) => setTimeout(() => r(false), 1500).unref())]);

const probe = async (): Promise<Health> => {
  const [dbOk, redisOk] = await Promise.all([
    within(
      db.isInitialized
        ? db.query('SELECT 1').then(
            () => true,
            () => false,
          )
        : Promise.resolve(false),
    ),
    within(
      redis.ping().then(
        (r) => r === 'PONG',
        () => false,
      ),
    ),
  ]);
  return { status: dbOk && redisOk ? 'ok' : 'degraded', db: dbOk, redis: redisOk };
};

/**
 * Liveness and dependencies, for Docker and the load balancer. The probe is
 * cached for 2 s and shared by concurrent callers, so hammering /health
 * can't hammer the database.
 */
export async function health(_req: Request, res: Response) {
  if (!cached || Date.now() - cached.at > 2000) {
    inFlight ??= probe().finally(() => (inFlight = null));
    cached = { at: Date.now(), value: await inFlight };
  }
  const h = cached.value;
  res.status(h.status === 'ok' ? 200 : 503).json({ ...h, eventLoopLagMs: Math.round(eventLoopLag()) });
}
