import 'reflect-metadata';
import { createApp } from './app';
import { env } from './config/env';
import { logger } from './config/logger';
import { closeQueues } from './config/queues';
import { redis } from './config/redis';
import { db } from './database/data-source';
import { createHttpServer } from './http-server';

async function main() {
  await Promise.all([db.initialize(), redis.connect()]);
  const server = createHttpServer(createApp());
  server.listen(env.PORT, () => logger.info({ port: env.PORT }, 'API listening'));

  let closing = false;
  const shutdown = async (signal: string) => {
    if (closing) return;
    closing = true;
    logger.info({ signal }, 'Shutting down');
    setTimeout(() => process.exit(1), 10_000).unref();
    // Stop taking connections, finish the ones in flight, then close dependencies.
    const closed = new Promise<void>((resolve) => server.close(() => resolve()));
    server.closeIdleConnections();
    await closed;
    await closeQueues();
    await Promise.allSettled([db.destroy(), redis.quit()]);
    process.exit(0);
  };
  process.on('SIGTERM', () => void shutdown('SIGTERM'));
  process.on('SIGINT', () => void shutdown('SIGINT'));
  server.on('close', () => logger.info('HTTP server closed'));
}

main().catch((err) => {
  logger.fatal({ err }, 'API failed to start');
  process.exit(1);
});
