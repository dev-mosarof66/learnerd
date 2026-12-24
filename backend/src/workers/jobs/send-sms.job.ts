import type { Job } from 'bullmq';
import { env } from '../../config/env';
import { logger } from '../../config/logger';
import type { SmsJob } from '../../config/queues';

/**
 * Sends a sign-in code. Only the development "log" provider exists so far;
 * env.ts refuses to start production with it.
 * TODO(sms): add a real SMS provider.
 */
export async function sendSms(job: Job<SmsJob>): Promise<void> {
  const { phone, code } = job.data;
  if (env.SMS_PROVIDER === 'log') {
    // Development only: the code is printed so you can sign in locally.
    logger.info(`DEV SMS code for ${phone}: ${code}`);
  }
}
