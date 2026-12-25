import { sms } from '../config/env';

/** A send that a retry won't fix, e.g. a bad key or no balance. */
export class SmsRejected extends Error {}

/** sms.net.bd codes worth retrying: unknown server error. Everything else is final. */
const RETRY_CODES = new Set([409]);

/** sms.net.bd wants 8801XXXXXXXXX: no plus sign. */
export const smsNetBdNumber = (phone: string) => phone.replace(/^\+/, '');

/**
 * Sends one SMS through sms.net.bd (https://sms.bd/api). It answers 200 with
 * `error: 0` on success, or a non-zero code and message.
 */
export async function sendSmsNetBd(to: string, msg: string, fetchFn: typeof fetch = fetch): Promise<void> {
  const form = new URLSearchParams({ api_key: sms.apiKey, msg, to: smsNetBdNumber(to) });
  if (sms.senderId) form.set('sender_id', sms.senderId);
  const res = await fetchFn('https://api.sms.net.bd/sendsms', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded', accept: 'application/json' },
    body: form,
    signal: AbortSignal.timeout(10_000),
  });
  if (!res.ok) throw new Error(`sms.net.bd HTTP ${res.status}`);
  const body = (await res.json().catch(() => ({}))) as { error?: number | string; msg?: string };
  // The docs show the code as a number and as a string.
  const code = Number(body.error ?? NaN);
  if (code === 0) return;
  const message = `sms.net.bd ${Number.isNaN(code) ? 'bad response' : code}: ${body.msg ?? 'send failed'}`;
  if (!Number.isNaN(code) && !RETRY_CODES.has(code)) throw new SmsRejected(message);
  throw new Error(message);
}

/** The text a learner gets. */
export const codeMessage = (code: string, minutes: number) => `Your LearNerd code is ${code}. It expires in ${minutes} minutes.`;
