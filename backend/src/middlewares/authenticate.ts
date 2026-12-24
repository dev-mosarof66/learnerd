import type { Request, RequestHandler } from 'express';
import { forbidden, unauthorized } from '../utils/errors';
import { verifyAccessToken } from '../utils/tokens';

/**
 * Requires a bearer access token. Guests pass only where `allowGuest` is set
 * (onboarding: profile, level check, plans, notification preferences).
 */
export function authenticate(opts: { allowGuest?: boolean } = {}): RequestHandler {
  return async (req, _res, next) => {
    const header = req.get('authorization') ?? '';
    const [scheme, token] = header.split(' ');
    if (scheme?.toLowerCase() !== 'bearer' || !token || token.length > 2000) throw unauthorized('Missing access token.');
    const claims = await verifyAccessToken(token);
    if (!claims) throw unauthorized('Access token is invalid or expired.');
    if (claims.status === 'disabled') throw forbidden('This account is disabled.');
    if (claims.status === 'guest' && !opts.allowGuest) throw forbidden('Sign in to use this.');
    req.auth = claims;
    next();
  };
}

/**
 * For public routes: reads the bearer token when one is sent (a bad one is
 * still refused), and lets anonymous requests through.
 */
export function optionalAuth(): RequestHandler {
  const required = authenticate({ allowGuest: true });
  return (req, res, next) => (req.get('authorization') ? required(req, res, next) : next());
}

/** The signed-in (or guest) user id; only call behind `authenticate`. */
export function userId(req: Request): string {
  if (!req.auth) throw unauthorized();
  return req.auth.userId;
}
