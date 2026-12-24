import { randomUUID } from 'node:crypto';
import type { RequestHandler } from 'express';

const SAFE = /^[A-Za-z0-9._-]{8,64}$/;

/** Uses the caller's X-Request-Id when it looks sane, otherwise makes one. */
export const requestId: RequestHandler = (req, res, next) => {
  const given = req.get('x-request-id');
  req.id = given && SAFE.test(given) ? given : randomUUID();
  res.setHeader('X-Request-Id', req.id);
  next();
};
