import './setup/security.env';
import type { Server } from 'node:http';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { close, json, listen } from './helpers';
import { createApp } from '../src/app';
import { createHttpServer } from '../src/http-server';
import { listeningAudioUrl } from '../src/services/audio.service';
import { greetingText } from '../src/services/sora-voice.service';
import { availableLanguage, availableMode } from '../src/validators/common';
import { profilePatch } from '../src/validators/profile.validator';
import { guestBody } from '../src/validators/auth.validator';

let server: Server;
let base: string;

beforeAll(async () => {
  server = createHttpServer(createApp());
  base = await listen(server);
});
afterAll(() => close(server));

describe('recorded audio', () => {
  it('serves listening clips as cacheable MP3', async () => {
    const r = await fetch(`${base}/audio/listening/pr-l-01.mp3`);
    expect(r.status).toBe(200);
    expect(r.headers.get('content-type')).toBe('audio/mpeg');
    expect(r.headers.get('cache-control')).toContain('immutable');
    expect((await r.arrayBuffer()).byteLength).toBeGreaterThan(10_000);
  });

  it('404s unknown files and refuses path tricks', async () => {
    expect((await fetch(`${base}/audio/listening/nope.mp3`)).status).toBe(404);
    expect((await fetch(`${base}/audio/..%2F..%2Fpackage.json`)).status).toBe(404);
    expect((await fetch(`${base}/audio/`)).status).toBe(404);
  });

  it('links a listening item to its clip only when the file exists', () => {
    expect(listeningAudioUrl('pr-l-01')).toBe('/audio/listening/pr-l-01.mp3');
    expect(listeningAudioUrl('pr-l-99')).toBeUndefined();
    expect(listeningAudioUrl(null)).toBeUndefined();
  });
});

describe('Sora greeting', () => {
  it('accepts only a first name', async () => {
    for (const name of ['', '<script>', 'a'.repeat(30), 'Rafi; drop table', '12345']) {
      const r = await fetch(`${base}/api/v1/sora/greeting`, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ name }),
      });
      expect(r.status, name).toBe(422);
      expect((await json(r)).error.code).toBe('validation_failed');
    }
  });
});

describe('Sora greeting kinds', () => {
  const post = (body: unknown) =>
    fetch(`${base}/api/v1/sora/greeting`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });

  it('needs a valid part of day for "hello" and rejects unknown kinds', async () => {
    expect((await post({ kind: 'hello', name: 'Rafi' })).status).toBe(422);
    expect((await post({ kind: 'hello', name: 'Rafi', partOfDay: 'night' })).status).toBe(422);
    expect((await post({ kind: 'shout', name: 'Rafi' })).status).toBe(422);
    expect((await post({ kind: 'well-done', name: 'Rafi', extra: 1 })).status).toBe(422);
  });

  it('builds the same words the app shows', () => {
    expect(greetingText({ kind: 'hello', name: 'Rafi', partOfDay: 'evening' })).toBe(
      "Hello Rafi, good evening! It's a pleasure to meet you.",
    );
    expect(greetingText({ kind: 'well-done', name: 'Rafi' })).toBe('Great work, Rafi!');
  });
});

describe('modes and languages', () => {
  it('has only Professional', () => {
    expect(availableMode.safeParse('professional').success).toBe(true);
    for (const m of ['everyday', 'academic', 'ielts']) expect(availableMode.safeParse(m).success).toBe(false);
  });

  it('opens Bangla only by default', () => {
    expect(availableLanguage.safeParse('bn').success).toBe(true);
    expect(availableLanguage.safeParse('en').success).toBe(false);
    expect(availableLanguage.safeParse('hi').success).toBe(false);
    expect(profilePatch.safeParse({ explanationLanguage: 'bn' }).success).toBe(true);
    expect(profilePatch.safeParse({ explanationLanguage: 'en' }).success).toBe(false);
    expect(guestBody.safeParse({ explanationLanguage: 'bn' }).success).toBe(true);
    expect(guestBody.safeParse({ explanationLanguage: 'xx' }).success).toBe(false);
  });
});
