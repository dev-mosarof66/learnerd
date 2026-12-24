import { randomUUID } from 'node:crypto';
import type { EntityManager } from 'typeorm';
import { env } from '../config/env';
import { db } from '../database/data-source';
import { LearnerProfile, LearningPreferences, User, UserSession } from '../models';
import { randomToken, sha256 } from '../utils/crypto';
import { forbidden, unauthorized } from '../utils/errors';
import { logger } from '../config/logger';
import { signAccessToken, type UserStatus } from '../utils/tokens';

export interface TokenPair {
  accessToken: string;
  refreshToken: string;
  /** Access token lifetime in seconds. */
  expiresIn: number;
  user: { id: string; status: UserStatus };
}

/** A new learner with an empty profile and default preferences. */
export async function createUser(m: EntityManager, status: UserStatus, profile: Partial<LearnerProfile> = {}): Promise<User> {
  const user = await m.save(m.create(User, { status }));
  await m.save(m.create(LearnerProfile, { ...profile, userId: user.id }));
  await m.save(m.create(LearningPreferences, { userId: user.id }));
  return user;
}

/** Starts a refresh-token family (or continues one) and signs an access token. */
export async function issueTokens(
  user: Pick<User, 'id' | 'status'>,
  userAgent: string | undefined,
  m: EntityManager = db.manager,
  familyId: string = randomUUID(),
): Promise<TokenPair & { sessionId: string }> {
  const refreshToken = randomToken();
  const session = await m.save(
    m.create(UserSession, {
      userId: user.id,
      refreshHash: sha256(refreshToken),
      familyId,
      expiresAt: new Date(Date.now() + env.REFRESH_TOKEN_TTL_DAYS * 86_400_000),
      userAgent: userAgent?.slice(0, 200) ?? null,
    }),
  );
  return {
    accessToken: await signAccessToken({ userId: user.id, status: user.status }),
    refreshToken,
    expiresIn: env.ACCESS_TOKEN_TTL_SECONDS,
    user: { id: user.id, status: user.status },
    sessionId: session.id,
  };
}

const strip = ({ sessionId: _s, ...pair }: TokenPair & { sessionId: string }): TokenPair => pair;

/**
 * Swaps a refresh token for a new pair. Presenting a token that was already
 * swapped means it leaked: the whole family is revoked.
 */
export async function refresh(refreshToken: string, userAgent?: string): Promise<TokenPair> {
  return db.transaction(async (m) => {
    const old = await m.findOne(UserSession, { where: { refreshHash: sha256(refreshToken) }, lock: { mode: 'pessimistic_write' } });
    if (!old) throw unauthorized('Refresh token is not recognised.');
    if (old.revokedAt) {
      if (old.replacedBy) {
        await m
          .createQueryBuilder()
          .update(UserSession)
          .set({ revokedAt: () => 'now()' })
          .where('family_id = :f AND revoked_at IS NULL', { f: old.familyId })
          .execute();
        logger.warn({ userId: old.userId, familyId: old.familyId }, 'Refresh token reuse: family revoked');
      }
      throw unauthorized('Refresh token was revoked. Sign in again.');
    }
    if (old.expiresAt.getTime() <= Date.now()) throw unauthorized('Refresh token expired. Sign in again.');

    const user = await m.findOneBy(User, { id: old.userId });
    if (!user) throw unauthorized();
    if (user.status === 'disabled') throw forbidden('This account is disabled.');

    const next = await issueTokens(user, userAgent, m, old.familyId);
    await m.update(UserSession, { id: old.id }, { revokedAt: new Date(), replacedBy: next.sessionId });
    await m.update(User, { id: user.id }, { lastSeenAt: new Date() });
    return strip(next);
  });
}

/** Revokes the family the refresh token belongs to. Unknown tokens are ignored. */
export async function logout(refreshToken: string): Promise<void> {
  const s = await db.getRepository(UserSession).findOneBy({ refreshHash: sha256(refreshToken) });
  if (!s) return;
  await db
    .createQueryBuilder()
    .update(UserSession)
    .set({ revokedAt: () => 'now()' })
    .where('family_id = :f AND revoked_at IS NULL', { f: s.familyId })
    .execute();
}

export { strip as publicPair };
