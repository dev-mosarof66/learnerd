import { UnrecoverableError, type Job } from 'bullmq';
import { isProd, sms } from '../../config/env';
import { logger } from '../../config/logger';
import type { SmsJob } from '../../config/queues';
import { OTP_TTL_SECONDS } from '../../services/auth.service';
import { codeMessage, sendSmsNetBd, SmsRejected } from '../../services/sms.service';

/** Sends a sign-in code by SMS when an sms.net.bd key is set. env.ts refuses production without one. */
export async function sendSms(job: Job<SmsJob>): Promise<void> {
  const { phone, code } = job.data;
  // Development: the code is printed too, so sign-in works even if the SMS is slow.
  if (!isProd) logger.info(`DEV SMS code for ${phone}: ${code}`);
  if (!sms.real) return;
  try {
    await sendSmsNetBd(phone, codeMessage(code, Math.round(OTP_TTL_SECONDS / 60)));
    logger.info({ phone: mask(phone) }, 'SMS code sent');
  } catch (e) {
    logger.warn({ phone: mask(phone), err: (e as Error).message }, 'SMS code not sent');
    // A refused number or bad credentials won't work on a retry.
    if (e instanceof SmsRejected) throw new UnrecoverableError((e as Error).message);
    throw e;
  }
}

/** Last three digits only, so logs don't hold full numbers. */
const mask = (phone: string) => `${phone.slice(0, 4)}…${phone.slice(-3)}`;
