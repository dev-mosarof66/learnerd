import type { NextFunction, Request, Response } from 'express';
import { logger } from '../config/logger';
import { getObjectStream, storage } from '../config/storage';

/**
 * Recorded clips from the bucket, for those not on disk (the static files run
 * first). Byte ranges pass through so players can seek. Clips never change
 * under a name, so they cache for a week.
 */
export async function audioFromStorage(req: Request, res: Response, next: NextFunction) {
  if (!storage.enabled || (req.method !== 'GET' && req.method !== 'HEAD')) return next();
  if (!/^\/[\w-]+(\/[\w-]+)*\.mp3$/.test(req.path)) return next();
  const range = typeof req.headers.range === 'string' ? req.headers.range : undefined;
  try {
    const obj = await getObjectStream(`audio${req.path}`, range);
    if (!obj) return next();
    res.status(obj.contentRange ? 206 : 200);
    res.set({
      'Content-Type': obj.contentType ?? 'audio/mpeg',
      'Cache-Control': 'public, max-age=604800, immutable',
      'Accept-Ranges': 'bytes',
      ...(obj.contentLength !== undefined ? { 'Content-Length': String(obj.contentLength) } : {}),
      ...(obj.contentRange ? { 'Content-Range': obj.contentRange } : {}),
    });
    if (req.method === 'HEAD') {
      obj.body.destroy();
      return res.end();
    }
    obj.body.on('error', (err) => {
      logger.warn({ err, path: req.path }, 'Clip stream failed');
      res.destroy(err);
    });
    obj.body.pipe(res);
  } catch (err) {
    if ((err as { name?: string }).name === 'InvalidRange') return res.status(416).end();
    next(err);
  }
}
