import { createHash, createHmac, randomBytes, randomInt, timingSafeEqual } from 'node:crypto';

export const sha256 = (s: string) => createHash('sha256').update(s).digest('hex');

export const hmac = (secret: string, s: string) => createHmac('sha256', secret).update(s).digest('hex');

/** URL-safe random token (refresh tokens). */
export const randomToken = (bytes = 32) => randomBytes(bytes).toString('base64url');

/** A 6-digit one-time code. */
export const otpCode = () => randomInt(0, 1_000_000).toString().padStart(6, '0');

/** Constant-time comparison of two hex digests. */
export function sameHex(a: string, b: string): boolean {
  const x = Buffer.from(a, 'hex');
  const y = Buffer.from(b, 'hex');
  return x.length === y.length && timingSafeEqual(x, y);
}
