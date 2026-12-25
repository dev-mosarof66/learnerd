import 'reflect-metadata';
import { createApp } from './app';
import { env } from './config/env';
import { logger } from './config/logger';
import { storage } from './config/storage';
import { closeQueues } from './config/queues';
import { redis } from './config/redis';
import { db } from './database/data-source';
import { migrateAndSeed } from './database/sync';
import { createHttpServer } from './http-server';
import { loadListeningAudio } from './services/audio.service';
import { startWorkers } from './workers/start';

async function main() {
  await Promise.all([db.initialize(), redis.connect()]);
  if (env.MIGRATE_ON_START) await migrateAndSeed();
  const stopWorkers = env.RUN_WORKER_IN_API ? await startWorkers() : null;
  await loadListeningAudio();
  // Names only, never values.
  logger.info(
    storage.enabled ? { bucket: storage.bucket, keys: storage.names } : {},
    storage.enabled ? 'Object storage on' : 'No storage keys: files stay on local disk',
  );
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
    await stopWorkers?.();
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
