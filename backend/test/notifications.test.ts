import { describe, expect, it } from 'vitest';
import { generateKeyPairSync } from 'node:crypto';
import { fcmMessage, isGone, readAccount } from '../src/services/push.service';
import { deviceBody, entryParams } from '../src/validators/notification.validator';
import { localDate } from '../src/workers/jobs/send-reminder.job';

describe('push', () => {
  it('reads the three values as pasted from the key file, and stays off for anything else', () => {
    const { privateKey } = generateKeyPairSync('ec', { namedCurve: 'P-256' });
    const pem = privateKey.export({ type: 'pkcs8', format: 'pem' }).toString();
    const want = { projectId: 'p', clientEmail: 'a@p.iam', privateKey: pem.trim() };
    const inFile = JSON.stringify(pem);
    expect(readAccount('p', 'a@p.iam', pem)).toEqual(want);
    expect(readAccount('"p",', '"a@p.iam",', `${inFile},`)).toEqual(want);
    expect(readAccount('p', 'a@p.iam', inFile.slice(1, -1))).toEqual(want);
    expect(readAccount('', '', '')).toBeNull();
    expect(readAccount('p', 'a@p.iam', 'nonsense')).toBeNull();
    expect(readAccount('p', '', pem)).toBeNull();
  });

  it('tags the message so a retry replaces it on the phone', () => {
    const { message } = fcmMessage('device', { id: 'n1', type: 'plan_ready', title: 'T', body: 'B' });
    expect(message).toMatchObject({ token: 'device', notification: { title: 'T', body: 'B' }, data: { notificationId: 'n1', type: 'plan_ready' } });
    expect(message.android.notification.tag).toBe('n1');
    expect(message.apns.headers['apns-collapse-id']).toBe('n1');
  });

  it('forgets only tokens FCM says are gone', () => {
    expect(isGone(404, '')).toBe(true);
    expect(isGone(400, '{"errorCode": "UNREGISTERED"}')).toBe(true);
    expect(isGone(400, '{"errorCode": "INVALID_ARGUMENT"}')).toBe(false);
    expect(isGone(503, '')).toBe(false);
  });
});

describe('reminders', () => {
  it("counts days where the learner is", () => {
    const at = new Date('2026-12-25T19:30:00Z');
    expect(localDate(at, 'UTC')).toBe('2026-12-25');
    expect(localDate(at, 'Asia/Dhaka')).toBe('2026-12-26');
  });
});

describe('input', () => {
  it('needs a real token, a known platform and an entry id', () => {
    expect(deviceBody.safeParse({ token: 'x'.repeat(140), platform: 'android' }).success).toBe(true);
    expect(deviceBody.safeParse({ token: 'short', platform: 'android' }).success).toBe(false);
    expect(deviceBody.safeParse({ token: 'x'.repeat(140), platform: 'web' }).success).toBe(false);
    expect(entryParams.safeParse({ id: 'all' }).success).toBe(false);
  });
});
