import type { RequestHandler } from 'express';
import { monitorEventLoopDelay } from 'node:perf_hooks';
import { logger } from '../config/logger';

let lagMs = 0;
let started = false;

function startMonitor(): void {
  if (started) return;
  started = true;
  const h = monitorEventLoopDelay({ resolution: 10 });
  h.enable();
  setInterval(() => {
    lagMs = h.mean / 1e6;
    h.reset();
  }, 500).unref();
}

/** Mean event-loop delay over the last half second, in ms. */
export const eventLoopLag = () => lagMs;

/**
 * When the process is saturated (event loop lagging), answer 503 straight
 * away instead of queueing more work, so the requests already in flight
 * finish and the server recovers. Health checks are never shed.
 */
export function loadShedding(maxLagMs: number): RequestHandler {
  if (maxLagMs <= 0) return (_req, _res, next) => next();
  startMonitor();
  return (req, res, next) => {
    if (lagMs <= maxLagMs || req.path === '/health') return next();
    logger.warn({ lagMs: Math.round(lagMs), path: req.path }, 'Shedding load');
    res
      .status(503)
      .set('Retry-After', '2')
      .json({ error: { code: 'overloaded', message: 'Something went wrong. Please try again in a moment.' }, meta: { requestId: req.id } });
  };
}
