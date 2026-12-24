import './setup/connections.env';
import express from 'express';
import type { Server } from 'node:http';
import { connect, type Socket } from 'node:net';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { close, json, listen } from './helpers';
import { createApp } from '../src/app';
import { createHttpServer } from '../src/http-server';
import { compression } from '../src/middlewares/compression';
import { requestId } from '../src/middlewares/request-id';
import { requestTimeout } from '../src/middlewares/request-timeout';

let server: Server;
let base: string;
let port: number;

beforeAll(async () => {
  server = createHttpServer(createApp());
  base = await listen(server);
  port = Number(new URL(base).port);
});
afterAll(() => close(server));

/** Resolves with how long the server kept the socket open. */
function heldFor(socket: Socket): Promise<number> {
  const t0 = Date.now();
  return new Promise((resolve) => {
    socket.on('close', () => resolve(Date.now() - t0));
    socket.on('error', () => undefined);
  });
}

describe('slow and idle connections (slowloris)', () => {
  it('drops a client that sends headers too slowly', async () => {
    const s = connect(port, '127.0.0.1');
    const held = heldFor(s);
    s.write('GET /api/v1/nope HTTP/1.1\r\nHost: x\r\n');
    const drip = setInterval(() => s.write('X-Slow: 1\r\n'), 300);
    const ms = await held;
    clearInterval(drip);
    expect(ms).toBeLessThan(3500);
  });

  it('drops a client that connects and sends nothing', async () => {
    const ms = await heldFor(connect(port, '127.0.0.1'));
    expect(ms).toBeLessThan(3500);
  });

  it('keeps serving normal requests while 100 slow clients hang on', async () => {
    const sockets = Array.from({ length: 100 }, () => {
      const s = connect(port, '127.0.0.1');
      s.on('error', () => undefined);
      s.write('GET / HTTP/1.1\r\n');
      return s;
    });
    const t0 = Date.now();
    const r = await fetch(`${base}/api/v1/nope`);
    expect(r.status).toBe(404);
    expect(Date.now() - t0).toBeLessThan(500);
    const held = await Promise.all(sockets.map(heldFor));
    expect(Math.max(...held)).toBeLessThan(3500);
  });
});

describe('slow handlers and compression', () => {
  it('answers 503 when a handler runs past the request timeout', async () => {
    const app = express();
    app.use(requestId, requestTimeout(200));
    app.get('/slow', (_req, res) => void setTimeout(() => !res.headersSent && res.json({ late: true }), 600));
    const s = app.listen(0);
    const url = await new Promise<string>((resolve) => s.on('listening', () => resolve(`http://127.0.0.1:${(s.address() as { port: number }).port}`)));
    const r = await fetch(`${url}/slow`);
    expect(r.status).toBe(503);
    expect((await json(r)).error.code).toBe('timeout');
    await close(s);
  });

  it('compresses large responses, but never auth responses', async () => {
    const app = express();
    app.use(compression());
    const big = { items: Array.from({ length: 500 }, (_, i) => ({ id: i, title: 'Past simple for status updates' })) };
    app.get('/api/v1/learning-plans/history', (_req, res) => void res.json(big));
    app.get('/api/v1/auth/me', (_req, res) => void res.json(big));
    const s = app.listen(0);
    const url = await new Promise<string>((resolve) => s.on('listening', () => resolve(`http://127.0.0.1:${(s.address() as { port: number }).port}`)));
    const plain = await fetch(`${url}/api/v1/learning-plans/history`, { headers: { 'accept-encoding': 'gzip' } });
    expect(plain.headers.get('content-encoding')).toBe('gzip');
    expect((await json(plain)).items).toHaveLength(500);
    const auth = await fetch(`${url}/api/v1/auth/me`, { headers: { 'accept-encoding': 'gzip' } });
    expect(auth.headers.get('content-encoding')).toBeNull();
    await close(s);
  });
});
