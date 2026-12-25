import type { RequestHandler } from 'express';
import { logger } from '../config/logger';

/**
 * Answers 503 when a request takes longer than `ms`, so slow queries or a
 * stuck dependency can't pile up open requests. A late response is dropped.
 */
export function requestTimeout(ms: number): RequestHandler {
  return (req, res, next) => {
    const timer = setTimeout(() => {
      if (res.headersSent) return;
      logger.warn({ path: req.path, method: req.method, requestId: req.id, ms }, 'Request timed out');
      res
        .status(503)
        .set('Retry-After', '5')
        .json({ error: { code: 'timeout', message: 'Something went wrong. Please try again in a moment.' }, meta: { requestId: req.id } });
    }, ms);
    timer.unref();
    const clear = () => clearTimeout(timer);
    res.on('finish', clear);
    res.on('close', clear);
    next();
  };
}
