import { logger } from '../config/logger';
import { db } from './data-source';
import { seedItems } from './seeds/assessment-items.seed';

/**
 * Runs pending migrations, then syncs the placement bank: items are upserted
 * by code, and items no longer in the seed are retired (kept for history).
 */
async function main() {
  await db.initialize();
  const ran = await db.runMigrations({ transaction: 'each' });
  logger.info({ migrations: ran.map((m) => m.name) }, ran.length ? 'Migrations applied' : 'No pending migrations');

  await db.transaction(async (m) => {
    for (const s of seedItems) {
      const answerKey = s.answer !== undefined ? { answer: s.answer } : s.keywords ? { keywords: s.keywords } : null;
      await m.query(
        `INSERT INTO assessment_items (code, section, level, modes, content, answer_key, active)
         VALUES ($1, $2, $3, $4, $5, $6, true)
         ON CONFLICT (code) DO UPDATE SET section = EXCLUDED.section, level = EXCLUDED.level, modes = EXCLUDED.modes,
           content = EXCLUDED.content, answer_key = EXCLUDED.answer_key, active = true`,
        [s.code, s.section, s.level, s.modes, JSON.stringify(s.content), answerKey && JSON.stringify(answerKey)],
      );
    }
    const retired = (await m.query(`UPDATE assessment_items SET active = false WHERE active AND (code IS NULL OR NOT (code = ANY($1)))`, [
      seedItems.map((s) => s.code),
    ])) as [unknown, number];
    logger.info({ items: seedItems.length, retired: retired[1] }, 'Placement bank synced');
  });
  await db.destroy();
}

main().catch((err) => {
  logger.error({ err }, 'Migration failed');
  process.exit(1);
});
