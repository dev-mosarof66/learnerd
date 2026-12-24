import { jwtVerify, SignJWT } from 'jose';
import { env } from '../config/env';

const key = new TextEncoder().encode(env.JWT_SECRET);
const ISSUER = 'learnerd';

export type UserStatus = 'guest' | 'active' | 'disabled';

export interface AccessClaims {
  userId: string;
  status: UserStatus;
}

/** Short-lived access token. Guests get one too, with status "guest". */
export async function signAccessToken(c: AccessClaims): Promise<string> {
  return new SignJWT({ st: c.status })
    .setProtectedHeader({ alg: 'HS256', typ: 'JWT' })
    .setSubject(c.userId)
    .setIssuer(ISSUER)
    .setIssuedAt()
    .setExpirationTime(`${env.ACCESS_TOKEN_TTL_SECONDS}s`)
    .sign(key);
}

/** Verifies an access token; null when invalid or expired. */
export async function verifyAccessToken(token: string): Promise<AccessClaims | null> {
  try {
    const { payload } = await jwtVerify(token, key, { issuer: ISSUER, algorithms: ['HS256'] });
    if (typeof payload.sub !== 'string') return null;
    const st = payload.st;
    if (st !== 'guest' && st !== 'active' && st !== 'disabled') return null;
    return { userId: payload.sub, status: st };
  } catch {
    return null;
  }
}
