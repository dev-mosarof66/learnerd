import { createPrivateKey } from 'node:crypto';
import { JWT } from 'google-auth-library';
import { env } from '../config/env';
import { logger } from '../config/logger';
import { db } from '../database/data-source';
import { DeviceToken, type Notification } from '../models';

const TIMEOUT_MS = 10_000;

type Account = { projectId: string; clientEmail: string; privateKey: string };

/** People paste these from the key file, so allow its quotes and trailing comma. */
const clean = (v: string) => v.trim().replace(/^["']|["']?,?$/g, '');

/** Null when push is off or the values are unusable. */
export function readAccount(projectId: string, clientEmail: string, privateKey: string): Account | null {
  // The key file writes line breaks as \n; the key needs real ones.
  const a = { projectId: clean(projectId), clientEmail: clean(clientEmail), privateKey: clean(privateKey).replace(/\\n/g, '\n').trim() };
  if (!a.projectId && !a.clientEmail && !a.privateKey) return null;
  try {
    if (!a.projectId || !a.clientEmail) throw new Error('missing value');
    createPrivateKey(a.privateKey);
    return a;
  } catch {
    // Never log the values: one is a private key.
    logger.error('FCM_PROJECT_ID, FCM_CLIENT_EMAIL or FCM_PRIVATE_KEY is missing or wrong; push is off');
    return null;
  }
}

const firebase = readAccount(env.FCM_PROJECT_ID, env.FCM_CLIENT_EMAIL, env.FCM_PRIVATE_KEY);
const auth = firebase
  ? new JWT({ email: firebase.clientEmail, key: firebase.privateKey, scopes: ['https://www.googleapis.com/auth/firebase.messaging'] })
  : null;

export const pushEnabled = () => auth !== null;

/** The FCM HTTP v1 message for one phone. The tag makes a retried send replace the first instead of showing twice. */
export const fcmMessage = (token: string, n: Pick<Notification, 'id' | 'type' | 'title' | 'body'>) => ({
  message: {
    token,
    notification: { title: n.title, body: n.body },
    data: { notificationId: n.id, type: n.type },
    android: { priority: 'high', notification: { channel_id: 'updates', tag: n.id } },
    apns: { headers: { 'apns-collapse-id': n.id }, payload: { aps: { sound: 'default' } } },
  },
});

/** FCM's way of saying the app was removed or the token replaced. */
export const isGone = (status: number, body: string) => status === 404 || body.includes('"UNREGISTERED"');

/** Sends to every phone the learner is signed in on. Throws if any failed, so the job retries. */
export async function pushToUser(n: Notification): Promise<void> {
  if (!auth || !firebase) return;
  const devices = await db.getRepository(DeviceToken).findBy({ userId: n.userId });
  if (devices.length === 0) return;
  const { token: bearer } = await auth.getAccessToken();
  let failed = 0;
  for (const d of devices) {
    try {
      const res = await fetch(`https://fcm.googleapis.com/v1/projects/${firebase.projectId}/messages:send`, {
        method: 'POST',
        headers: { authorization: `Bearer ${bearer}`, 'content-type': 'application/json' },
        body: JSON.stringify(fcmMessage(d.token, n)),
        signal: AbortSignal.timeout(TIMEOUT_MS),
      });
      if (res.ok) continue;
      const body = await res.text();
      if (isGone(res.status, body)) {
        await db.getRepository(DeviceToken).delete({ token: d.token });
      } else {
        failed++;
        logger.warn({ status: res.status, notificationId: n.id }, 'FCM refused a push');
      }
    } catch (err) {
      failed++;
      logger.warn({ err, notificationId: n.id }, 'Push failed');
    }
  }
  if (failed) throw new Error(`${failed} of ${devices.length} pushes failed`);
}
