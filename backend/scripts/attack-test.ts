/**
 * Attack simulation against a running LearNerd API (your own local stack).
 *
 *   docker compose up -d --build
 *   npm run test:attack                       # http://localhost:3000
 *   npm run test:attack -- http://localhost:3000
 *
 * Checks that the API survives floods, brute force, slow clients and bad
 * payloads: it rejects the abuse cheaply (429/413/400/503), never errors
 * (5xx other than 503), and is still healthy afterwards.
 *
 * Afterwards your IP stays rate-limited for a while (auth 15 min, SMS 1 h).
 * To clear it locally:
 *   docker compose exec redis sh -c "redis-cli --scan --pattern 'rl:*' | xargs -r redis-cli del"
 */
import autocannon from 'autocannon';
import { connect, type Socket } from 'node:net';

const base = (process.argv[2] ?? process.env.API_URL ?? 'http://localhost:3000').replace(/\/$/, '');
const { hostname, port } = new URL(base);
const tcpPort = Number(port || 80);
const HEADERS_TIMEOUT_MS = Number(process.env.HEADERS_TIMEOUT_MS ?? 10_000);

type Check = { name: string; pass: boolean; detail: string };
const results: Check[] = [];

function record(name: string, pass: boolean, detail: string) {
  results.push({ name, pass, detail });
  console.log(`${pass ? 'PASS' : 'FAIL'}  ${name}\n      ${detail}`);
}

const post = (path: string, body: string, headers: Record<string, string> = {}) =>
  fetch(`${base}${path}`, { method: 'POST', headers: { 'content-type': 'application/json', ...headers }, body });

async function timed<T>(fn: () => Promise<T>): Promise<[T, number]> {
  const t0 = performance.now();
  const v = await fn();
  return [v, Math.round(performance.now() - t0)];
}

/** Opens `n` sockets with `start` and resolves how long the server held each one after it connected. */
function openSockets(n: number, start: (s: Socket) => void): { held: Promise<number[]>; sockets: Socket[] } {
  const sockets: Socket[] = [];
  const held = Promise.all(
    Array.from({ length: n }, () => {
      const s = connect(tcpPort, hostname);
      sockets.push(s);
      let t0 = Date.now();
      s.on('connect', () => {
        t0 = Date.now();
        start(s);
      });
      return new Promise<number>((resolve) => {
        s.on('close', () => resolve(Date.now() - t0));
        s.on('error', () => undefined);
      });
    }),
  );
  return { held, sockets };
}

async function main() {
  console.log(`Attack simulation against ${base}\n`);

  // 0. Up?
  const h = await fetch(`${base}/health`).catch(() => null);
  if (!h || h.status !== 200) {
    console.error(`The API isn't healthy at ${base}/health (got ${h?.status ?? 'no answer'}). Start it with: docker compose up -d --build`);
    process.exit(2);
  }

  // 1. Bad payloads are rejected without work.
  const big = await post('/api/v1/auth/refresh', JSON.stringify({ refreshToken: 'x'.repeat(300_000) }));
  record('300 KB body is refused (limit 100 KB)', big.status === 413, `status ${big.status} (want 413)`);
  const bad = await post('/api/v1/auth/refresh', '{"refreshToken":');
  record('Malformed JSON is refused', bad.status === 400, `status ${bad.status} (want 400)`);
  const deep = await post('/api/v1/auth/refresh', '['.repeat(5000) + ']'.repeat(5000));
  record('Deeply nested JSON is refused, not crashed on', deep.status >= 400 && deep.status < 500, `status ${deep.status} (want 4xx)`);

  // 2. Slowloris: clients that drip headers.
  // The server drops them about 1-2 s after the timeout; the rest is slack for a busy test machine.
  const limit = HEADERS_TIMEOUT_MS + 5000;
  const median = (a: number[]) => [...a].sort((x, y) => x - y)[Math.floor(a.length / 2)];
  const slow = openSockets(200, (s) => {
    s.write(`GET /api/v1/profile HTTP/1.1\r\nHost: ${hostname}\r\n`);
    const drip = setInterval(() => (s.writable ? s.write('X-a: b\r\n') : clearInterval(drip)), 2000);
    s.on('close', () => clearInterval(drip));
  });
  await new Promise((r) => setTimeout(r, 500));
  const [during, ms] = await timed(() => fetch(`${base}/health`));
  record(
    'Serves normal traffic during a slowloris attack (200 sockets)',
    during.status === 200 && ms < 1000,
    `health ${during.status} in ${ms} ms`,
  );
  const slowHeld = await slow.held;
  record(
    'Drops slow-header clients',
    Math.max(...slowHeld) <= limit,
    `median ${median(slowHeld)} ms, longest ${Math.max(...slowHeld)} ms (limit ${limit} ms = HEADERS_TIMEOUT_MS + 5 s)`,
  );

  // 3. Idle sockets that never send a byte.
  const idle = openSockets(200, () => undefined);
  const idleHeld = await idle.held;
  record(
    'Drops silent connections',
    Math.max(...idleHeld) <= limit,
    `median ${median(idleHeld)} ms, longest ${Math.max(...idleHeld)} ms (limit ${limit} ms)`,
  );

  // 4. Brute force on sign-in (refresh-token guessing).
  const auth: number[] = [];
  for (let i = 0; i < 80; i++)
    auth.push((await post('/api/v1/auth/refresh', JSON.stringify({ refreshToken: `guess-${i}-xxxxxxxx` }))).status);
  const firstBlock = auth.indexOf(429);
  record(
    'Blocks sign-in brute force',
    firstBlock !== -1 && firstBlock <= 61,
    `first 429 at attempt ${firstBlock + 1} of 80 (limit 60 per 15 min)`,
  );

  // 5. Spoofed client IPs don't reset the limit.
  const spoofed = await post('/api/v1/auth/refresh', JSON.stringify({ refreshToken: 'guess-spoofed-xxxx' }), {
    'x-forwarded-for': '203.0.113.9',
  });
  record("Can't dodge limits with X-Forwarded-For", spoofed.status === 429, `status ${spoofed.status} (want 429)`);

  // 6. Flood: many connections hammering an endpoint.
  console.log('\n      Flooding GET /api/v1/profile with 200 connections for 15 s…');
  const flood = await autocannon({ url: `${base}/api/v1/profile`, connections: 200, duration: 15, timeout: 10 });
  const codes = flood.statusCodeStats as unknown as Record<string, { count: number }>;
  const count = (c: string) => codes[c]?.count ?? 0;
  const serverErrors = Object.entries(codes)
    .filter(([c]) => c.startsWith('5') && c !== '503')
    .reduce((n, [, v]) => n + v.count, 0);
  record(
    'Survives a request flood (no crashes, errors or hung requests)',
    serverErrors === 0 && flood.errors === 0 && flood.timeouts === 0,
    `${flood.requests.total} requests: ${serverErrors} 5xx other than 503, ${flood.errors} connection errors, ${flood.timeouts} timeouts`,
  );
  // 429 = rate limited; 503 = shed because the CPU is saturated. Both are cheap rejections.
  const rejected = count('429') + count('503');
  record(
    'Rejects the flood cheaply',
    rejected > flood.requests.total * 0.5,
    `${count('429')} × 429 rate-limited, ${count('503')} × 503 shed, ${count('401')} × 401 reached auth`,
  );
  console.log(
    `      Throughput ${Math.round(flood.requests.average)} req/s, latency p50 ${flood.latency.p50} ms / p99 ${flood.latency.p99} ms ` +
      '(depends on the machine; the attacker and server share this one).',
  );

  // 7. Still healthy afterwards.
  await new Promise((r) => setTimeout(r, 2000));
  const after = await fetch(`${base}/health`);
  record('Healthy after the attacks', after.status === 200, `health ${after.status}`);

  const failed = results.filter((r) => !r.pass);
  console.log(`\n${results.length - failed.length} of ${results.length} checks passed.`);
  process.exit(failed.length ? 1 : 0);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
