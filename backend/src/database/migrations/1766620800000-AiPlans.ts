import type { MigrationInterface, QueryRunner } from 'typeorm';

/**
 * Plans written by Gemini: a short note to the learner, which builder made
 * the plan ("ai", or "rules" when Gemini was off or failed), and one line per
 * activity on why it is there.
 */
export class AiPlans1766620800000 implements MigrationInterface {
  name = 'AiPlans1766620800000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`ALTER TABLE learning_plans ADD COLUMN summary text`);
    await q.query(`ALTER TABLE learning_plans ADD COLUMN source text CHECK (source IN ('ai', 'rules'))`);
    await q.query(`ALTER TABLE plan_activities ADD COLUMN description text`);
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(`ALTER TABLE plan_activities DROP COLUMN description`);
    await q.query(`ALTER TABLE learning_plans DROP COLUMN source`);
    await q.query(`ALTER TABLE learning_plans DROP COLUMN summary`);
  }
}
