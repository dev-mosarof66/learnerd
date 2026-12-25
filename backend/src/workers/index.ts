import 'reflect-metadata';
import { logger } from '../config/logger';
import { closeQueues } from '../config/queues';
import { db } from '../database/data-source';
import { startWorkers } from './start';

async function main() {
  await db.initialize();
  const stopWorkers = await startWorkers();

  let closing = false;
  const shutdown = async (signal: string) => {
    if (closing) return;
    closing = true;
    logger.info({ signal }, 'Worker shutting down');
    const force = setTimeout(() => process.exit(1), 15_000);
    force.unref();
    await stopWorkers();
    await closeQueues();
    await db.destroy().catch(() => undefined);
    process.exit(0);
  };
  process.on('SIGTERM', () => void shutdown('SIGTERM'));
  process.on('SIGINT', () => void shutdown('SIGINT'));
}

main().catch((err) => {
  logger.fatal({ err }, 'Worker failed to start');
  process.exit(1);
});
