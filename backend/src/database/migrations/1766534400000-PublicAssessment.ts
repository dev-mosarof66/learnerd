import type { MigrationInterface, QueryRunner } from 'typeorm';

/**
 * The level check can be taken before login: sessions and results may have
 * no user until claimed, and each session has a secret token. Items get a
 * stable code so the seed can update the bank in place.
 */
export class PublicAssessment1766534400000 implements MigrationInterface {
  name = 'PublicAssessment1766534400000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`ALTER TABLE assessment_sessions ALTER COLUMN user_id DROP NOT NULL`);
    await q.query(`ALTER TABLE assessment_sessions ADD COLUMN token_hash text`);
    await q.query(`ALTER TABLE assessment_results ALTER COLUMN user_id DROP NOT NULL`);
    await q.query(`ALTER TABLE assessment_items ADD COLUMN code text`);
    await q.query(`CREATE UNIQUE INDEX assessment_items_code ON assessment_items (code)`);
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(`DROP INDEX IF EXISTS assessment_items_code`);
    await q.query(`ALTER TABLE assessment_items DROP COLUMN code`);
    await q.query(`DELETE FROM assessment_results WHERE user_id IS NULL`);
    await q.query(`ALTER TABLE assessment_results ALTER COLUMN user_id SET NOT NULL`);
    await q.query(`ALTER TABLE assessment_sessions DROP COLUMN token_hash`);
    await q.query(`DELETE FROM assessment_sessions WHERE user_id IS NULL`);
    await q.query(`ALTER TABLE assessment_sessions ALTER COLUMN user_id SET NOT NULL`);
  }
}
