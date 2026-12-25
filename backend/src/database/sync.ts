import { logger } from '../config/logger';
import { db } from './data-source';
import { seedItems } from './seeds/assessment-items.seed';
import { phraseRows, wordRows } from './seeds/resources';

/**
 * Runs pending migrations, then syncs the placement bank: items are upserted
 * by code, and items no longer in the seed are retired (kept for history).
 * The database must already be open. Also run by the API at startup when
 * MIGRATE_ON_START is on (hosts without a pre-deploy step).
 */
export async function migrateAndSeed() {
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

  // Resources content is plain reference data: upsert it, and drop rows no longer in the seed.
  await db.transaction(async (m) => {
    for (const w of wordRows) {
      await m.query(
        `INSERT INTO resource_words (id, word, ipa, part_of_speech, meaning, bangla, example, topic, sort)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
         ON CONFLICT (id) DO UPDATE SET word = EXCLUDED.word, ipa = EXCLUDED.ipa, part_of_speech = EXCLUDED.part_of_speech,
           meaning = EXCLUDED.meaning, bangla = EXCLUDED.bangla, example = EXCLUDED.example, topic = EXCLUDED.topic, sort = EXCLUDED.sort`,
        [w.id, w.word, w.ipa, w.partOfSpeech, w.meaning, w.bangla, w.example, w.topic, w.sort],
      );
    }
    for (const p of phraseRows) {
      await m.query(
        `INSERT INTO resource_phrases (id, phrase, meaning, bangla, example, usage, kind, topic, sort)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
         ON CONFLICT (id) DO UPDATE SET phrase = EXCLUDED.phrase, meaning = EXCLUDED.meaning, bangla = EXCLUDED.bangla,
           example = EXCLUDED.example, usage = EXCLUDED.usage, kind = EXCLUDED.kind, topic = EXCLUDED.topic, sort = EXCLUDED.sort`,
        [p.id, p.phrase, p.meaning, p.bangla, p.example, p.usage, p.kind, p.topic, p.sort],
      );
    }
    await m.query(`DELETE FROM resource_words WHERE NOT (id = ANY($1))`, [wordRows.map((w) => w.id)]);
    await m.query(`DELETE FROM resource_phrases WHERE NOT (id = ANY($1))`, [phraseRows.map((p) => p.id)]);
    logger.info({ words: wordRows.length, phrases: phraseRows.length }, 'Resources synced');
  });
}
