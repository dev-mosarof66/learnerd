import 'dotenv/config';
import { z } from 'zod';
import { LANGUAGES } from '../utils/languages';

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
  /** Messages one learner may have Sora polish per hour (each one calls Gemini). */
  RATE_LIMIT_POLISH_PER_HOUR: z.coerce.number().int().positive().default(30),

  /** Connection hardening (slow clients, floods, overload). */
  REQUEST_TIMEOUT_MS: z.coerce.number().int().positive().default(15_000),
  HEADERS_TIMEOUT_MS: z.coerce.number().int().positive().default(10_000),
  KEEP_ALIVE_TIMEOUT_MS: z.coerce.number().int().positive().default(65_000),
  MAX_CONNECTIONS: z.coerce.number().int().positive().default(10_000),
  MAX_BODY_SIZE: z.string().default('100kb'),
  /** Shed load with 503 when the event loop lags more than this. 0 turns it off. */
  MAX_EVENT_LOOP_LAG_MS: z.coerce.number().int().min(0).default(200),

  /** Allow the inbox test route in production, while testing a live server. Turn it off after. */
  ALLOW_TEST_NOTIFICATIONS: z
    .enum(['true', 'false'])
    .default('false')
    .transform((v) => v === 'true'),
  /** Run the queue workers inside the API process, for hosts with no separate worker service. */
  RUN_WORKER_IN_API: z
    .enum(['true', 'false'])
    .default('false')
    .transform((v) => v === 'true'),
  /** Apply migrations and seeds when the API starts, for hosts with no pre-deploy step. */
  MIGRATE_ON_START: z
    .enum(['true', 'false'])
    .default('false')
    .transform((v) => v === 'true'),

  /** Object storage bucket for listening clips and Sora's greeting cache; empty looks for another *BUCKET* name (see config/storage.ts). */
  STORAGE_BUCKET: z.string().default(''),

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

  /** Codes go out by SMS whenever an sms.net.bd key is set (see `sms` below); in development they are also printed. */
  SMS_PROVIDER: z.enum(['log', 'smsnetbd']).default('log'),
  /** sms.net.bd API key, from the panel's API page. */
  SMS_NET_BD_API_KEY: z.string().default(''),
  /** Optional approved sender ID; empty uses the account's default sender. */
  SMS_NET_BD_SENDER_ID: z.string().default(''),

  /** Learners' own languages open now (comma separated), e.g. "bn". */
  AVAILABLE_LANGUAGES: z
    .string()
    .default('bn')
    .transform((s) =>
      s
        .split(',')
        .map((x) => x.trim())
        .filter(Boolean),
    )
    .pipe(z.array(z.enum(LANGUAGES)).min(1)),

  /** From the Firebase service account key file. Empty turns push off (the inbox still works). */
  FCM_PROJECT_ID: z.string().default(''),
  FCM_CLIENT_EMAIL: z.string().default(''),
  FCM_PRIVATE_KEY: z.string().default(''),

  /** Google Gemini. Empty turns off the features that need it. */
  GEMINI_API_KEY: z.string().default(''),
  GEMINI_MODEL: z.string().default('gemini-3.8-flash'),
  GEMINI_TTS_MODEL: z.string().default('gemini-3.8-flash-tts'),
  /** How long a plan build waits for Gemini before using the fixed rules. */
  GEMINI_PLAN_TIMEOUT_MS: z.coerce.number().int().positive().default(30_000),
  /** Polish and situation packs: the learner is waiting, and requests time out at 15 s. */
  GEMINI_PRACTICE_TIMEOUT_MS: z.coerce.number().int().positive().default(12_000),

  /** When the worker pre-computes every learner's daily Resources pick (5-field cron). */
  DAILY_PICKS_CRON: z
    .string()
    .trim()
    .regex(/^\S+(\s+\S+){4}$/, 'Use a 5-field cron, e.g. "0 2 * * *".')
    .default('0 2 * * *'),
  /** The time zone for that cron and for what "today" means. */
  DAILY_PICKS_TZ: z
    .string()
    .refine((tz) => {
      try {
        new Intl.DateTimeFormat('en', { timeZone: tz });
        return true;
      } catch {
        return false;
      }
    }, 'Unknown time zone.')
    .default('Asia/Dhaka'),
});

const parsed = schema.safeParse(process.env);
if (!parsed.success) {
  console.error('Invalid environment:', z.prettifyError(parsed.error));
  process.exit(1);
}

export const env = parsed.data;

/**
 * The sms.net.bd key may be saved under any SMS-ish name (SMS_API_KEY,
 * SMSNETBD_KEY...), so look for one rather than require an exact name.
 * Only names are logged, never values.
 */
const findSms = (named: string, pattern: RegExp) =>
  process.env[named] ? named : Object.keys(process.env).find((k) => /SMS/i.test(k) && pattern.test(k) && process.env[k]);
const smsKeyName = findSms('SMS_NET_BD_API_KEY', /(API_?KEY|KEY|TOKEN|SECRET)$/i);
const smsSenderName = findSms('SMS_NET_BD_SENDER_ID', /SENDER/i);
export const sms = {
  /** Which variable holds the key, for the startup log. */
  keyName: smsKeyName ?? null,
  apiKey: smsKeyName ? process.env[smsKeyName]! : '',
  senderId: smsSenderName ? process.env[smsSenderName]! : '',
  /** Real SMS goes out whenever a key is set; "smsnetbd" without one is a mistake. */
  real: Boolean(smsKeyName),
};
if (env.SMS_PROVIDER === 'smsnetbd' && !sms.real) {
  console.error('Invalid environment: SMS_PROVIDER "smsnetbd" needs an sms.net.bd API key');
  process.exit(1);
}
export const isProd = env.NODE_ENV === 'production';

if (isProd) {
  const problems: string[] = [];
  if (env.JWT_SECRET === DEV_SECRET) problems.push('JWT_SECRET must be set');
  if (env.OTP_SECRET === DEV_SECRET) problems.push('OTP_SECRET must be set');
  if (!sms.real) problems.push('no sms.net.bd API key: codes would only be printed');
  if (problems.length) {
    console.error(`Refusing to start in production: ${problems.join('; ')}`);
    process.exit(1);
  }
}
