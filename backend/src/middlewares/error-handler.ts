import type { ErrorRequestHandler } from 'express';
import { logger } from '../config/logger';
import { AppError } from '../utils/errors';

/** Body-parser errors, mapped to stable codes. */
const PARSER_ERRORS: Record<string, [number, string, string]> = {
  'entity.parse.failed': [400, 'bad_json', 'The request body is not valid JSON.'],
  'entity.too.large': [413, 'too_large', 'The request body is too large.'],
  'encoding.unsupported': [415, 'unsupported_encoding', 'That content encoding is not supported.'],
  'charset.unsupported': [415, 'unsupported_charset', 'Send the body as UTF-8.'],
  'request.aborted': [400, 'aborted', 'The request was aborted.'],
};

/** Turns any error into `{ error: { code, message, details }, meta }`. Internals never leak. */
export const errorHandler: ErrorRequestHandler = (err, req, res, _next) => {
  let e: AppError;
  const parser = typeof err?.type === 'string' ? PARSER_ERRORS[err.type] : undefined;
  if (err instanceof AppError) e = err;
  else if (parser) e = new AppError(...parser);
  else {
    logger.error({ err, requestId: req.id }, 'Unhandled error');
    e = new AppError(500, 'internal', 'Something went wrong. Please try again in a moment.');
  }
  if (res.headersSent) return;
  res.status(e.status).json({
    error: { code: e.code, message: e.message, ...(e.details === undefined ? {} : { details: e.details }) },
    meta: { requestId: req.id },
  });
};
