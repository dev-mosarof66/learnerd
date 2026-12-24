import './setup/security.env';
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

describe('baseline hardening', () => {
  it('sends security headers and hides the framework', async () => {
    const r = await fetch(`${base}/api/v1/nope`);
    expect(r.headers.get('x-powered-by')).toBeNull();
    expect(r.headers.get('x-content-type-options')).toBe('nosniff');
    expect(r.headers.get('content-security-policy')).toContain("default-src 'none'");
    expect(r.headers.get('x-request-id')).toBeTruthy();
  });

  it('answers unknown routes with the error envelope', async () => {
    const r = await fetch(`${base}/api/v1/nope`);
    expect(r.status).toBe(404);
    const body = await json(r);
    expect(body.error.code).toBe('not_found');
    expect(body.meta.requestId).toBe(r.headers.get('x-request-id'));
  });

  it('rejects requests without a valid token', async () => {
    expect((await fetch(`${base}/api/v1/profile`)).status).toBe(401);
    const forged = await fetch(`${base}/api/v1/profile`, { headers: { authorization: 'Bearer eyJhbGciOiJub25lIn0.eyJzdWIiOiJ4In0.' } });
    expect(forged.status).toBe(401);
  });

  it('rejects malformed JSON with 400', async () => {
    const r = await fetch(`${base}/api/v1/auth/refresh`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: '{"refreshToken":' });
    expect(r.status).toBe(400);
    expect((await json(r)).error.code).toBe('bad_json');
  });

  it('rejects oversized bodies with 413 before parsing them', async () => {
    const big = JSON.stringify({ refreshToken: 'x'.repeat(200_000) });
    const r = await fetch(`${base}/api/v1/auth/refresh`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: big });
    expect(r.status).toBe(413);
  });

  it('rejects unknown fields and invalid values with 422', async () => {
    const r = await fetch(`${base}/api/v1/auth/phone/start`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ phone: '12345', admin: true }),
    });
    expect(r.status).toBe(422);
    expect((await json(r)).error.details.length).toBeGreaterThan(0);
  });

  it('ignores a caller-chosen request id that looks unsafe', async () => {
    const r = await fetch(`${base}/api/v1/nope`, { headers: { 'x-request-id': '<script>' } });
    expect(r.headers.get('x-request-id')).not.toBe('<script>');
  });
});
