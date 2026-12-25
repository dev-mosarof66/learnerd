import type { MigrationInterface, QueryRunner } from 'typeorm';

/** Each learner's Resources pick for a day, written by the nightly job. */
export class DailyPicks1766966400000 implements MigrationInterface {
  name = 'DailyPicks1766966400000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`
      CREATE TABLE daily_picks (
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        day date NOT NULL,
        type text NOT NULL CHECK (type IN ('word', 'phrase', 'mistake')),
        resource_id text,
        mistake_id uuid,
        created_at timestamptz NOT NULL DEFAULT now(),
        PRIMARY KEY (user_id, day)
      )`);
    // For pruning old days.
    await q.query(`CREATE INDEX daily_picks_day ON daily_picks (day)`);
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(`DROP TABLE daily_picks`);
  }
}
