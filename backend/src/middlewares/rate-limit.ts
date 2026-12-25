import type { RequestHandler } from 'express';
import { ipKeyGenerator, MemoryStore, rateLimit, type Options, type Store } from 'express-rate-limit';
import { RedisStore, type RedisReply } from 'rate-limit-redis';
import { env } from '../config/env';
import { logger } from '../config/logger';
import { redis } from '../config/redis';

/** Redis in normal runs, so every API instance shares one count per client. */
function store(prefix: string): Store {
  if (env.RATE_LIMIT_STORE === 'memory') return new MemoryStore();
  return new RedisStore({
    prefix: `rl:${prefix}:`,
    sendCommand: (command: string, ...args: string[]) => redis.call(command, ...args) as Promise<RedisReply>,
  });
}

const LOOPBACK = new Set(['127.0.0.1', '::1', '::ffff:127.0.0.1']);

/**
 * A limiter built on first use, so importing routes never touches Redis.
 * Keyed by user when signed in, else by client IP (an IPv6 /56 counts as one
 * client, so an attacker can't rotate addresses inside their own block).
 */
function limiter(name: string, limit: number, windowMs: number, extra: Partial<Options> = {}): RequestHandler {
  let handler: RequestHandler | undefined;
  const build = () =>
    rateLimit({
      windowMs,
      limit,
      standardHeaders: 'draft-8',
      legacyHeaders: false,
      store: store(name),
      keyGenerator: (req) => req.auth?.userId ?? ipKeyGenerator(req.ip ?? '0.0.0.0'),
      // If Redis is down, serve rather than fail every request; it's logged.
      passOnStoreError: true,
      // Built on the first request on purpose (see above), not per request.
      validate: { creationStack: false },
      handler: (req, res) => {
        logger.warn({ limiter: name, ip: req.ip, path: req.path, requestId: req.id }, 'Rate limit hit');
        res.status(429).json({
          error: { code: 'rate_limited', message: 'Too many requests. Try again in a moment.' },
          meta: { requestId: req.id },
        });
      },
      ...extra,
    });
  return (req, res, next) => (handler ??= build())(req, res, next);
}

/** Every /api/v1 request, per client. */
export const apiLimiter = limiter('api', env.RATE_LIMIT_API_PER_MINUTE, 60_000);

/** Sign-in, refresh and logout: brute force and token guessing. */
export const authLimiter = limiter('auth', env.RATE_LIMIT_AUTH_PER_15_MINUTES, 15 * 60_000);

/** Sending SMS costs money: a tight per-client cap on top of the per-number limits. */
export const otpLimiter = limiter('otp', env.RATE_LIMIT_OTP_PER_HOUR, 60 * 60_000);

/** Starting a level check is public and writes rows: cap it per client. */
export const assessmentStartLimiter = limiter('assessment-start', env.RATE_LIMIT_ASSESSMENTS_PER_HOUR, 60 * 60_000);

/** Sora's spoken greeting calls Gemini on a cache miss. */
export const soraVoiceLimiter = limiter('sora-voice', env.RATE_LIMIT_SORA_VOICE_PER_HOUR, 60 * 60_000);

/** Polishing a message always calls Gemini. Mounted after authenticate, so it counts per learner. */
export const polishLimiter = limiter('polish', env.RATE_LIMIT_POLISH_PER_HOUR, 60 * 60_000);

/** /health touches the database; Docker's own checks (loopback) are exempt. */
export const healthLimiter = limiter('health', env.RATE_LIMIT_HEALTH_PER_MINUTE, 60_000, {
  skip: (req) => LOOPBACK.has(req.socket.remoteAddress ?? ''),
});
