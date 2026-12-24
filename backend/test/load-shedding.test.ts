import './setup/load-shedding.env';
import express from 'express';
import { describe, expect, it } from 'vitest';
import { close } from './helpers';
import { loadShedding } from '../src/middlewares/load-shedding';

/** Keeps the event loop busy in 120 ms bursts, leaving short gaps for I/O. */
function saturate(ms: number): Promise<void> {
  const until = Date.now() + ms;
  return new Promise((resolve) => {
    const burn = () => {
      const stop = Date.now() + 120;
      while (Date.now() < stop) {
        /* busy */
      }
      if (Date.now() < until) setTimeout(burn, 1);
      else resolve();
    };
    burn();
  });
}

describe('load shedding', () => {
  it('answers 503 while the process is saturated, and recovers after', async () => {
    const app = express();
    app.use(loadShedding(50));
    app.get('/work', (_req, res) => void res.json({ ok: true }));
    const s = app.listen(0);
    const url = await new Promise<string>((resolve) => s.on('listening', () => resolve(`http://127.0.0.1:${(s.address() as { port: number }).port}/work`)));

    expect((await fetch(url)).status).toBe(200);

    const busy = saturate(1500);
    await new Promise((r) => setTimeout(r, 800));
    const during = await fetch(url);
    await busy;
    expect(during.status).toBe(503);
    expect(during.headers.get('retry-after')).toBe('2');

    await new Promise((r) => setTimeout(r, 1200));
    expect((await fetch(url)).status).toBe(200);
    await close(s);
  });
});
