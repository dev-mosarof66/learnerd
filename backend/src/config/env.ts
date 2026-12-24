import 'dotenv/config';
import { z } from 'zod';
import { MODES } from '../utils/levels';

const DEV_SECRET = 'dev-only-secret-change-me-0123456789abcdef';

const csv = z
  .string()
  .default('')
  .transform((s) =>
    s
      .split(',')
      .map((x) => x.trim())
      .filter(Boolean),
  );

const schema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(3000),
  LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),
  LOG_PRETTY: z
    .enum(['true', 'false'])
    .default('false')
    .transform((v) => v === 'true'),
  CORS_ORIGINS: csv,
  /** Proxy hops in front of the API (load balancer = 1). 0 trusts none, so X-Forwarded-For is ignored. */
  TRUST_PROXY: z.coerce.number().int().min(0).max(5).default(0),

  /** Abuse protection. "memory" is for tests and single-instance runs only. */
  RATE_LIMIT_STORE: z.enum(['redis', 'memory']).default('redis'),
  RATE_LIMIT_API_PER_MINUTE: z.coerce.number().int().positive().default(300),
  RATE_LIMIT_AUTH_PER_15_MINUTES: z.coerce.number().int().positive().default(60),
  RATE_LIMIT_OTP_PER_HOUR: z.coerce.number().int().positive().default(10),
  RATE_LIMIT_HEALTH_PER_MINUTE: z.coerce.number().int().positive().default(60),
  /** Level checks one client may start per hour (the route is public). */
  RATE_LIMIT_ASSESSMENTS_PER_HOUR: z.coerce.number().int().positive().default(20),
  /** Spoken greetings one client may request per hour (the route is public and may call Gemini). */
  RATE_LIMIT_SORA_VOICE_PER_HOUR: z.coerce.number().int().positive().default(20),

  /** Connection hardening (slow clients, floods, overload). */
  REQUEST_TIMEOUT_MS: z.coerce.number().int().positive().default(15_000),
  HEADERS_TIMEOUT_MS: z.coerce.number().int().positive().default(10_000),
  KEEP_ALIVE_TIMEOUT_MS: z.coerce.number().int().positive().default(65_000),
  MAX_CONNECTIONS: z.coerce.number().int().positive().default(10_000),
  MAX_BODY_SIZE: z.string().default('100kb'),
  /** Shed load with 503 when the event loop lags more than this. 0 turns it off. */
  MAX_EVENT_LOOP_LAG_MS: z.coerce.number().int().min(0).default(200),

  DATABASE_URL: z.string().url().default('postgres://learnerd:learnerd@localhost:5433/learnerd'),
  REDIS_URL: z.string().default('redis://localhost:6380'),

  /** Signs access tokens (HS256). At least 32 characters. */
  JWT_SECRET: z.string().min(32).default(DEV_SECRET),
  ACCESS_TOKEN_TTL_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .default(15 * 60),
  REFRESH_TOKEN_TTL_DAYS: z.coerce.number().int().positive().default(30),
  /** Peppers one-time-code hashes. At least 32 characters. */
  OTP_SECRET: z.string().min(32).default(DEV_SECRET),

  /** Accepted audiences for Google and Apple ID tokens (comma separated). */
  GOOGLE_CLIENT_IDS: csv,
  APPLE_CLIENT_IDS: csv,

  /** "log" prints codes to the worker log; development only. */
  SMS_PROVIDER: z.enum(['log']).default('log'),

  /** Learning modes open to learners (comma separated). The others are "upcoming". */
  AVAILABLE_MODES: z
    .string()
    .default('professional')
    .transform((s) =>
      s
        .split(',')
        .map((x) => x.trim())
        .filter(Boolean),
    )
    .pipe(z.array(z.enum(MODES)).min(1)),

  /** Google Gemini. Empty turns off the features that need it. */
  GEMINI_API_KEY: z.string().default(''),
  GEMINI_MODEL: z.string().default('gemini-3.8-flash'),
  GEMINI_TTS_MODEL: z.string().default('gemini-3.8-flash-tts'),
});

const parsed = schema.safeParse(process.env);
if (!parsed.success) {
  console.error('Invalid environment:', z.prettifyError(parsed.error));
  process.exit(1);
}

export const env = parsed.data;
export const isProd = env.NODE_ENV === 'production';

if (isProd) {
  const problems: string[] = [];
  if (env.JWT_SECRET === DEV_SECRET) problems.push('JWT_SECRET must be set');
  if (env.OTP_SECRET === DEV_SECRET) problems.push('OTP_SECRET must be set');
  if (env.SMS_PROVIDER === 'log') problems.push('SMS_PROVIDER "log" prints codes and is for development only');
  if (problems.length) {
    console.error(`Refusing to start in production: ${problems.join('; ')}`);
    process.exit(1);
  }
}
