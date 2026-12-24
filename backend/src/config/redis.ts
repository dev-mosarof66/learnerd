import { Redis } from 'ioredis';
import { env } from './env';
import { logger } from './logger';

/**
 * A Redis connection, opened on first use so loading a module never dials
 * Redis. BullMQ workers block on their connection and need
 * `maxRetriesPerRequest: null`; everything else fails fast instead, so a
 * Redis outage can't hang API requests.
 */
export function createRedis(opts: { forWorker?: boolean } = {}): Redis {
  const client = new Redis(env.REDIS_URL, {
    lazyConnect: true,
    maxRetriesPerRequest: opts.forWorker ? null : 2,
    connectTimeout: 5000,
  });
  client.on('error', (err) => logger.warn({ err: err.message }, 'Redis connection error'));
  return client;
}

/** Shared connection for rate limits, counters and queue producers. */
export const redis = createRedis();
