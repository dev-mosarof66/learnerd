import { logger } from '../config/logger';
import { db } from './data-source';
import { migrateAndSeed } from './sync';

async function main() {
  await db.initialize();
  await migrateAndSeed();
  await db.destroy();
}

main().catch((err) => {
  logger.error({ err }, 'Migration failed');
  process.exit(1);
});
