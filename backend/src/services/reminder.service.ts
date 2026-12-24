import { db } from '../database/data-source';
import { LearnerProfile, LearningPreferences, User } from '../models';
import { remindersQueue } from '../config/queues';

const schedulerId = (userId: string) => `reminder:${userId}`;

/**
 * Keeps the learner's daily reminder job in step with their preferences.
 * Signed-in learners only: a guest has nowhere to receive a push yet.
 */
export async function syncReminder(userId: string): Promise<void> {
  const [user, prefs, profile] = await Promise.all([
    db.getRepository(User).findOneBy({ id: userId }),
    db.getRepository(LearningPreferences).findOneBy({ userId }),
    db.getRepository(LearnerProfile).findOneBy({ userId }),
  ]);
  if (!user || user.status !== 'active' || !prefs?.remindersEnabled || !prefs.reminderTime) {
    await remindersQueue().removeJobScheduler(schedulerId(userId));
    return;
  }
  const [h, m] = prefs.reminderTime.split(':').map(Number);
  await remindersQueue().upsertJobScheduler(
    schedulerId(userId),
    { pattern: `${m} ${h} * * *`, tz: profile?.timezone ?? 'UTC' },
    { name: 'daily-reminder', data: { userId } },
  );
}

export const dropReminder = (userId: string) => remindersQueue().removeJobScheduler(schedulerId(userId));
