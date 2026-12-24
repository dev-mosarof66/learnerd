import './setup/rate-limit.env';
import type { Server } from 'node:http';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { close, json, listen } from './helpers';
import { createApp } from '../src/app';
import { createHttpServer } from '../src/http-server';

let server: Server;
let base: string;

beforeAll(async () => {
  server = createHttpServer(createApp());
  base = await listen(server);
});
afterAll(() => close(server));

const refresh = (headers: Record<string, string> = {}) =>
  fetch(`${base}/api/v1/auth/refresh`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...headers },
    body: JSON.stringify({ refreshToken: 'not-a-real-token-123' }),
  });

describe('rate limits', () => {
  it('caps brute force on sign-in endpoints, then answers 429 with headers', async () => {
    // Under the limit these fail validation-free but unauthenticated; no DB is needed to reach the limiter.
    const statuses: number[] = [];
    for (let i = 0; i < 8; i++) statuses.push((await refresh()).status);
    expect(statuses.slice(5).every((s) => s === 429)).toBe(true);
    const r = await refresh();
    expect(r.status).toBe(429);
    expect(r.headers.get('ratelimit-policy')).toBeTruthy();
    expect((await json(r)).error.code).toBe('rate_limited');
  });

  it("can't be dodged by faking X-Forwarded-For", async () => {
    const r = await refresh({ 'x-forwarded-for': '203.0.113.7' });
    expect(r.status).toBe(429);
  });

  it('caps a flood of API requests from one client', async () => {
    // 50 concurrent requests against a limit of 40 per minute (5 auth requests above count too).
    const results = await Promise.all(Array.from({ length: 50 }, () => fetch(`${base}/api/v1/profile`).then((r) => r.status)));
    expect(results.filter((s) => s === 429).length).toBeGreaterThanOrEqual(10);
    expect(results.filter((s) => s >= 500)).toEqual([]);
  });

  it('never rate-limits the local Docker health check', async () => {
    // Loopback is exempt (more calls than the limit of 3), so all reach the DB-less probe: 503 degraded, never 429.
    const local = await Promise.all(Array.from({ length: 6 }, () => fetch(`${base}/health`).then((r) => r.status)));
    expect(local.every((s) => s === 503)).toBe(true);
  });
});
