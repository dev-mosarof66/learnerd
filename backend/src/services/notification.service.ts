import { randomUUID } from 'node:crypto';
import { IsNull } from 'typeorm';
import { logger } from '../config/logger';
import { pushQueue } from '../config/queues';
import { db } from '../database/data-source';
import { DeviceToken, Notification, type DevicePlatform, type NotificationType } from '../models';
import { pushEnabled } from './push.service';

const INBOX_SIZE = 50;

interface NewNotification {
  type: NotificationType;
  title: string;
  body: string;
  dedupeKey: string;
}

/** Adds an inbox entry and pushes it to the learner's phones. A repeated `dedupeKey` adds nothing. */
export async function notify(userId: string, n: NewNotification): Promise<void> {
  await db.getRepository(Notification).createQueryBuilder().insert().values({ ...n, userId }).orIgnore().execute();
  if (!pushEnabled()) return;
  // Looked up rather than returned, so a retry after a failed enqueue still pushes. The job id stops a second push.
  const saved = await db.getRepository(Notification).findOneBy({ userId, dedupeKey: n.dedupeKey });
  if (saved) await pushQueue().add('push', { notificationId: saved.id }, { jobId: `push-${saved.id}` });
}

/** For places where a missing notification must not fail the real work. */
export const notifyQuietly = (userId: string, n: NewNotification) =>
  notify(userId, n).catch((err) => logger.warn({ err, userId, type: n.type }, 'Could not notify'));

/** TODO(remove): a test entry, not served in production. True when it is also on its way to a phone. */
export async function sendTest(userId: string): Promise<boolean> {
  const n = { type: 'daily_reminder' as const, title: 'Test notification', body: 'It works! Sora can reach this phone.' };
  await notify(userId, { ...n, dedupeKey: `test-${randomUUID()}` });
  return pushEnabled() && (await db.getRepository(DeviceToken).existsBy({ userId }));
}

/** The newest entries, and how many are unread. */
export async function inbox(userId: string): Promise<{ items: Notification[]; unread: number }> {
  const repo = db.getRepository(Notification);
  const [items, unread] = await Promise.all([
    repo.find({ where: { userId, deletedAt: IsNull() }, order: { createdAt: 'DESC' }, take: INBOX_SIZE }),
    repo.countBy({ userId, readAt: IsNull(), deletedAt: IsNull() }),
  ]);
  return { items, unread };
}

export async function markRead(userId: string, id: string): Promise<void> {
  await db.getRepository(Notification).update({ id, userId, readAt: IsNull() }, { readAt: new Date() });
}

/** Hides an entry. The row stays: its dedupe key stops the same entry being added again. */
export async function remove(userId: string, id: string): Promise<void> {
  await db.getRepository(Notification).update({ id, userId, deletedAt: IsNull() }, { deletedAt: new Date() });
}

export async function registerDevice(userId: string, token: string, platform: DevicePlatform): Promise<void> {
  await db.getRepository(DeviceToken).upsert({ token, userId, platform, updatedAt: new Date() }, ['token']);
}

export async function removeDevice(userId: string, token: string): Promise<void> {
  await db.getRepository(DeviceToken).delete({ token, userId });
}
