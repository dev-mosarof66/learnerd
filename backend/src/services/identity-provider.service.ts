import { OAuth2Client } from 'google-auth-library';
import { createRemoteJWKSet, jwtVerify } from 'jose';
import { env } from '../config/env';
import { unauthorized, unavailable } from '../utils/errors';

export interface VerifiedIdentity {
  subject: string;
  email: string | null;
}

const google = new OAuth2Client();

/** Checks a Google ID token from the app's Google sign-in. */
export async function verifyGoogle(idToken: string): Promise<VerifiedIdentity> {
  if (env.GOOGLE_CLIENT_IDS.length === 0) throw unavailable('google_not_configured', 'Google sign-in is not set up on this server.');
  try {
    const ticket = await google.verifyIdToken({ idToken, audience: env.GOOGLE_CLIENT_IDS });
    const p = ticket.getPayload();
    if (!p?.sub) throw new Error('no subject');
    return { subject: p.sub, email: p.email && p.email_verified ? p.email : null };
  } catch {
    throw unauthorized('Google sign-in could not be verified.');
  }
}

const appleKeys = createRemoteJWKSet(new URL('https://appleid.apple.com/auth/keys'));

/** Checks an Apple identity token from Sign in with Apple. */
export async function verifyApple(idToken: string): Promise<VerifiedIdentity> {
  if (env.APPLE_CLIENT_IDS.length === 0) throw unavailable('apple_not_configured', 'Apple sign-in is not set up on this server.');
  try {
    const { payload } = await jwtVerify(idToken, appleKeys, { issuer: 'https://appleid.apple.com', audience: env.APPLE_CLIENT_IDS });
    if (typeof payload.sub !== 'string') throw new Error('no subject');
    const verified = payload.email_verified === true || payload.email_verified === 'true';
    return { subject: payload.sub, email: typeof payload.email === 'string' && verified ? payload.email : null };
  } catch {
    throw unauthorized('Apple sign-in could not be verified.');
  }
}
