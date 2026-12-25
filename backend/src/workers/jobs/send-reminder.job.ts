import type { Job } from 'bullmq';
import { db } from '../../database/data-source';
import { LearnerProfile, LearningPreferences, User } from '../../models';
import type { ReminderJob } from '../../config/queues';
import { notify } from '../../services/notification.service';

/** "2026-12-25" where the learner is. */
export const localDate = (at: Date, timeZone: string) => new Intl.DateTimeFormat('en-CA', { timeZone }).format(at);

/** The daily practice reminder: an inbox entry, pushed to the learner's phones. One a day at most. */
export async function sendReminder(job: Job<ReminderJob>): Promise<void> {
  const { userId } = job.data;
  const [user, profile, prefs] = await Promise.all([
    db.getRepository(User).findOneBy({ id: userId }),
    db.getRepository(LearnerProfile).findOneBy({ userId }),
    db.getRepository(LearningPreferences).findOneBy({ userId }),
  ]);
  if (user?.status !== 'active' || !prefs?.remindersEnabled) return;
  const lesson = `our ${prefs.minutesPerDay}-minute lesson is ready`;
  await notify(userId, {
    type: 'daily_reminder',
    title: profile?.displayName ? `${profile.displayName}, y${lesson}` : `Y${lesson}`,
    body: 'Sora saved you a spot.',
    // Now, not job.timestamp: a scheduled job is created when the previous one runs, a day early.
    dedupeKey: `reminder:${localDate(new Date(), profile?.timezone ?? 'UTC')}`,
  });
}
