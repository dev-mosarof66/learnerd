import type { Job } from 'bullmq';
import { db } from '../../database/data-source';
import { LearnerProfile, User } from '../../models';
import { logger } from '../../config/logger';
import type { ReminderJob } from '../../config/queues';

/**
 * The daily practice reminder. Push delivery isn't wired yet, so this logs
 * what would be sent. TODO(push): register device tokens and send via FCM/APNs.
 */
export async function sendReminder(job: Job<ReminderJob>): Promise<void> {
  const { userId } = job.data;
  const user = await db.getRepository(User).findOneBy({ id: userId });
  if (!user || user.status !== 'active') return;
  const profile = await db.getRepository(LearnerProfile).findOneBy({ userId });
  const name = profile?.displayName ?? 'there';
  logger.info({ userId }, `Reminder: "Hi ${name}, Sora saved your spot. Ready for today's lesson?"`);
}
