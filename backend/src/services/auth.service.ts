import type { EntityManager } from 'typeorm';
import { env } from '../config/env';
import { db } from '../database/data-source';
import { LinkedAccount, PhoneVerification, User, type Provider } from '../models';
import { hmac, otpCode, sameHex } from '../utils/crypto';
import { AppError, badRequest, forbidden, notFound, tooMany, unauthorized } from '../utils/errors';
import { logger } from '../config/logger';
import { smsQueue } from '../config/queues';
import { redis } from '../config/redis';
import { verifyAccessToken } from '../utils/tokens';
import { notifyQuietly } from './notification.service';
import { dropReminder, syncReminder } from './reminder.service';
import { createUser, issueTokens, publicPair, type TokenPair } from './token.service';

export const OTP_TTL_SECONDS = 5 * 60;
const OTP_MAX_ATTEMPTS = 5;
const OTP_COOLDOWN_SECONDS = 30;
const OTP_PER_HOUR = 5;

/** Starts a guest: the app gets tokens on the first onboarding screen. */
export async function startGuest(
  input: { displayName?: string; timezone?: string; explanationLanguage?: string },
  userAgent?: string,
): Promise<TokenPair> {
  return db.transaction(async (m) => {
    const user = await createUser(m, 'guest', {
      displayName: input.displayName ?? null,
      timezone: input.timezone ?? 'UTC',
      ...(input.explanationLanguage ? { explanationLanguage: input.explanationLanguage } : {}),
    });
    return publicPair(await issueTokens(user, userAgent, m));
  });
}

/** Resolves the optional guest token sent with a sign-in to a guest user id. */
async function guestFrom(guestToken: string | undefined): Promise<string | null> {
  if (!guestToken) return null;
  const claims = await verifyAccessToken(guestToken);
  if (!claims || claims.status !== 'guest') throw badRequest('guest_token_invalid', 'The guest session is invalid or expired.');
  return claims.userId;
}

/**
 * Signs in with a verified identity. A new identity turns the guest into the
 * account; a known one moves the guest's onboarding work into that account.
 */
export async function signIn(
  provider: Provider,
  subject: string,
  email: string | null,
  guestToken: string | undefined,
  userAgent: string | undefined,
): Promise<TokenPair & { isNew: boolean }> {
  const guestId = await guestFrom(guestToken);

  const { pair, userId, merged, isNew } = await db.transaction(async (m) => {
    const linked = await m.findOneBy(LinkedAccount, { provider, subject });
    let user: User;
    let merged: string | null = null;
    let isNew = false;

    if (linked) {
      const found = await m.findOneBy(User, { id: linked.userId });
      if (!found) throw unauthorized();
      user = found;
      if (guestId && guestId !== user.id) {
        await mergeGuest(m, guestId, user.id);
        merged = guestId;
      }
      if (email && email !== linked.email) await m.update(LinkedAccount, { id: linked.id }, { email });
    } else {
      isNew = true;
      const guest = guestId ? await m.findOneBy(User, { id: guestId, status: 'guest' }) : null;
      if (guest) {
        await m.update(User, { id: guest.id }, { status: 'active' });
        user = { ...guest, status: 'active' };
      } else {
        user = await createUser(m, 'active');
      }
      await m.save(m.create(LinkedAccount, { userId: user.id, provider, subject, email }));
    }

    if (user.status === 'disabled') throw forbidden('This account is disabled.');
    await m.update(User, { id: user.id }, { lastSeenAt: new Date() });
    return { pair: publicPair(await issueTokens(user, userAgent, m)), userId: user.id, merged, isNew };
  });

  if (merged) await dropReminder(merged).catch((err) => logger.warn({ err }, 'Could not drop guest reminder'));
  await syncReminder(userId).catch((err) => logger.warn({ err, userId }, 'Could not sync reminder'));
  if (isNew) {
    await notifyQuietly(userId, {
      type: 'welcome',
      title: 'Welcome to LearNerd!',
      body: 'Your account is ready. Plan updates and reminders from Sora will show up here.',
      dedupeKey: 'welcome',
    });
  }
  return { ...pair, isNew };
}

/**
 * Moves a guest's onboarding work into an existing account, then deletes the
 * guest. Level checks and plans move over; modes and display name fill only
 * what the account doesn't have yet; language and preferences take the guest's.
 */
async function mergeGuest(m: EntityManager, guestId: string, targetId: string): Promise<void> {
  const p = [guestId, targetId];
  await m.query(`UPDATE assessment_sessions SET user_id = $2 WHERE user_id = $1`, p);
  await m.query(`UPDATE assessment_results SET user_id = $2 WHERE user_id = $1`, p);

  // Plans go after the account's own versions, and the newest active plan per mode wins.
  await m.query(
    `UPDATE learning_plans g
        SET user_id = $2,
            version = g.version + COALESCE((SELECT max(t.version) FROM learning_plans t WHERE t.user_id = $2 AND t.mode = g.mode), 0)
      WHERE g.user_id = $1`,
    p,
  );
  await m.query(
    `UPDATE learning_plans SET status = 'superseded', updated_at = now()
      WHERE user_id = $1 AND status = 'active'
        AND id NOT IN (SELECT DISTINCT ON (mode) id FROM learning_plans
                        WHERE user_id = $1 AND status = 'active' ORDER BY mode, version DESC)`,
    [targetId],
  );

  await m.query(
    `INSERT INTO learner_modes (user_id, mode, is_active, level_score, level_label, assessed_at)
     SELECT $2, g.mode, false, g.level_score, g.level_label, g.assessed_at FROM learner_modes g
      WHERE g.user_id = $1 AND NOT EXISTS (SELECT 1 FROM learner_modes t WHERE t.user_id = $2 AND t.mode = g.mode)`,
    p,
  );
  // The account keeps its active mode; if it had none, take the guest's.
  await m.query(
    `UPDATE learner_modes t SET is_active = true
      WHERE t.user_id = $2
        AND NOT EXISTS (SELECT 1 FROM learner_modes a WHERE a.user_id = $2 AND a.is_active)
        AND t.mode = (SELECT g.mode FROM learner_modes g WHERE g.user_id = $1 AND g.is_active)`,
    p,
  );

  await m.query(
    `UPDATE learner_profiles t SET display_name = g.display_name, updated_at = now()
       FROM learner_profiles g
      WHERE t.user_id = $2 AND g.user_id = $1 AND t.display_name IS NULL`,
    p,
  );
  // The guest just chose their language, so it wins.
  await m.query(
    `UPDATE learner_profiles t SET explanation_language = g.explanation_language, updated_at = now()
       FROM learner_profiles g
      WHERE t.user_id = $2 AND g.user_id = $1`,
    p,
  );
  // Preferences: the guest just answered them, so they are the freshest.
  await m.query(
    `DELETE FROM learning_preferences WHERE user_id = $2 AND EXISTS (SELECT 1 FROM learning_preferences WHERE user_id = $1)`,
    p,
  );
  await m.query(`UPDATE learning_preferences SET user_id = $2 WHERE user_id = $1`, p);

  // Saves and past mistakes join the account's; duplicates stay with the guest and go with it.
  await m.query(
    `INSERT INTO saved_resources (user_id, resource_id, created_at)
     SELECT $2, resource_id, created_at FROM saved_resources WHERE user_id = $1 ON CONFLICT DO NOTHING`,
    p,
  );
  await m.query(
    `INSERT INTO learner_mistakes (user_id, source, before, after, why, created_at)
     SELECT $2, source, before, after, why, created_at FROM learner_mistakes WHERE user_id = $1 ON CONFLICT DO NOTHING`,
    p,
  );

  await m.delete(User, { id: guestId });
  logger.info({ guestId, userId: targetId }, 'Merged guest into account');
}

const otpHash = (phone: string, code: string) => hmac(env.OTP_SECRET, `${phone}:${code}`);

/** Sends a one-time code by SMS (through the worker). */
export async function startPhone(phone: string): Promise<{ expiresIn: number; resendIn: number }> {
  const cool = await redis.set(`otp:cool:${phone}`, '1', 'EX', OTP_COOLDOWN_SECONDS, 'NX');
  if (cool === null) throw tooMany(`Wait ${OTP_COOLDOWN_SECONDS} seconds before asking for another code.`);
  const hourKey = `otp:hour:${phone}`;
  const sent = await redis.incr(hourKey);
  if (sent === 1) await redis.expire(hourKey, 3600);
  if (sent > OTP_PER_HOUR) throw tooMany('Too many codes for this number. Try again later.');

  const code = otpCode();
  await db.transaction(async (m) => {
    await m
      .createQueryBuilder()
      .update(PhoneVerification)
      .set({ consumedAt: () => 'now()' })
      .where('phone = :phone AND consumed_at IS NULL', { phone })
      .execute();
    await m.save(
      m.create(PhoneVerification, { phone, codeHash: otpHash(phone, code), expiresAt: new Date(Date.now() + OTP_TTL_SECONDS * 1000) }),
    );
  });
  await smsQueue().add('otp', { phone, code });
  return { expiresIn: OTP_TTL_SECONDS, resendIn: OTP_COOLDOWN_SECONDS };
}

/** Checks the code; at most five tries per code. */
export async function verifyPhone(phone: string, code: string): Promise<void> {
  const ok = await db.transaction(async (m) => {
    const v = await m
      .createQueryBuilder(PhoneVerification, 'v')
      .setLock('pessimistic_write')
      .where('v.phone = :phone AND v.consumed_at IS NULL AND v.expires_at > now()', { phone })
      .orderBy('v.created_at', 'DESC')
      .getOne();
    if (!v) throw badRequest('code_expired', 'This code has expired. Ask for a new one.');
    if (v.attempts >= OTP_MAX_ATTEMPTS) throw tooMany('Too many wrong codes. Ask for a new one.');
    const match = sameHex(v.codeHash, otpHash(phone, code));
    await m.update(PhoneVerification, { id: v.id }, match ? { consumedAt: new Date() } : { attempts: v.attempts + 1 });
    return match ? true : OTP_MAX_ATTEMPTS - v.attempts - 1;
  });
  if (ok !== true) throw new AppError(400, 'code_invalid', 'That code is not right.', { attemptsLeft: ok });
}

/** The user and their sign-in methods. */
export async function getAccount(userId: string): Promise<{ user: User; accounts: LinkedAccount[] }> {
  const user = await db.getRepository(User).findOneBy({ id: userId });
  if (!user) throw notFound('User');
  const accounts = await db.getRepository(LinkedAccount).find({ where: { userId }, order: { createdAt: 'ASC' } });
  return { user, accounts };
}
