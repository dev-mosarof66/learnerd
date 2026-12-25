import type { Request, Response } from 'express';

/**
 * Renders `{ data, meta: { requestId } }`. Every controller responds through
 * this. If a timeout already answered, the late response is dropped.
 */
export function send(req: Request, res: Response, data: unknown, status = 200, meta: Record<string, unknown> = {}): void {
  if (res.headersSent) return;
  res.status(status).json({ data, meta: { ...meta, requestId: req.id } });
}

/** 204 with no body. */
export function noContent(res: Response): void {
  if (!res.headersSent) res.status(204).end();
}
