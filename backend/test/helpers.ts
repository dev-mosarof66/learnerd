import type { AddressInfo } from 'node:net';
import type { Server } from 'node:http';

/** Test settings: in-memory rate limits, quiet logs. Call before importing the app. */
export function testEnv(overrides: Record<string, string> = {}): void {
  Object.assign(process.env, {
    NODE_ENV: 'test',
    LOG_LEVEL: 'silent',
    RATE_LIMIT_STORE: 'memory',
    MAX_EVENT_LOOP_LAG_MS: '0',
    ...overrides,
  });
}

/** Listens on a free port; returns its base URL. */
export async function listen(server: Server): Promise<string> {
  await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', resolve));
  return `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
}

export const close = (server: Server) =>
  new Promise<void>((resolve) => {
    server.closeAllConnections();
    server.close(() => resolve());
  });

/** A response body as loose JSON, for assertions. */
// eslint-disable-next-line @typescript-eslint/no-explicit-any
export const json = (r: Response): Promise<any> => r.json();
