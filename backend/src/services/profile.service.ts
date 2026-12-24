import { db } from '../database/data-source';
import { LearnerMode, LearnerProfile, LearningPreferences } from '../models';
import { notFound } from '../utils/errors';
import { logger } from '../config/logger';
import { syncReminder } from './reminder.service';
import type { Mode } from '../utils/levels';

/** Profile row, made on demand for users created before it existed. */
export async function getProfile(userId: string): Promise<LearnerProfile> {
  const repo = db.getRepository(LearnerProfile);
  return (await repo.findOneBy({ userId })) ?? repo.save(repo.create({ userId }));
}

export async function getPreferences(userId: string): Promise<LearningPreferences> {
  const repo = db.getRepository(LearningPreferences);
  return (await repo.findOneBy({ userId })) ?? repo.save(repo.create({ userId }));
}

export async function activeMode(userId: string): Promise<LearnerMode | null> {
  return db.getRepository(LearnerMode).findOneBy({ userId, isActive: true });
}

/** Makes `mode` the one active mode, starting it if it's new. */
export async function switchMode(userId: string, mode: Mode): Promise<LearnerMode> {
  return db.transaction(async (m) => {
    // Deactivate first: a partial unique index allows one active row per user.
    await m.update(LearnerMode, { userId, isActive: true }, { isActive: false });
    const existing = await m.findOneBy(LearnerMode, { userId, mode });
    if (existing) {
      await m.update(LearnerMode, { id: existing.id }, { isActive: true });
      return { ...existing, isActive: true };
    }
    return m.save(m.create(LearnerMode, { userId, mode, isActive: true }));
  });
}

export async function requireActiveMode(userId: string): Promise<LearnerMode> {
  const mode = await activeMode(userId);
  if (!mode) throw notFound('Active mode');
  return mode;
}

export type ProfilePatch = Partial<Pick<LearnerProfile, 'displayName' | 'timezone' | 'explanationLanguage'>>;
export type PreferencesPatch = Partial<
  Pick<LearningPreferences, 'interests' | 'learningStyles' | 'daysPerWeek' | 'minutesPerDay' | 'reminderTime' | 'remindersEnabled' | 'referralSource'>
>;

const resync = (userId: string) => syncReminder(userId).catch((err) => logger.warn({ err, userId }, 'Could not sync reminder'));

export async function updateProfile(userId: string, patch: ProfilePatch): Promise<LearnerProfile> {
  await getProfile(userId);
  await db.getRepository(LearnerProfile).update({ userId }, patch);
  if (patch.timezone) await resync(userId);
  return getProfile(userId);
}

/** Saves preferences; reminder changes reschedule the daily job. */
export async function updatePreferences(userId: string, patch: PreferencesPatch): Promise<LearningPreferences> {
  await getPreferences(userId);
  await db.getRepository(LearningPreferences).update({ userId }, patch);
  if (patch.reminderTime !== undefined || patch.remindersEnabled !== undefined) await resync(userId);
  return getPreferences(userId);
}

export async function listModes(userId: string): Promise<LearnerMode[]> {
  return db.getRepository(LearnerMode).find({ where: { userId }, order: { createdAt: 'ASC' } });
}
