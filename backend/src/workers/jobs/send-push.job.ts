import type { Job } from 'bullmq';
import type { PushJob } from '../../config/queues';
import { db } from '../../database/data-source';
import { Notification } from '../../models';
import { pushToUser } from '../../services/push.service';

/** Pushes one inbox entry, unless the learner has already read or deleted it. */
export async function sendPush(job: Job<PushJob>): Promise<void> {
  const n = await db.getRepository(Notification).findOneBy({ id: job.data.notificationId });
  if (n && !n.readAt && !n.deletedAt) await pushToUser(n);
}
