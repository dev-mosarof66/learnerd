import type { MigrationInterface, QueryRunner } from 'typeorm';

/** Learners can delete inbox entries. The row stays, so its dedupe key still stops it being added again. */
export class NotificationDelete1766966400000 implements MigrationInterface {
  name = 'NotificationDelete1766966400000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`ALTER TABLE notifications ADD COLUMN deleted_at timestamptz`);
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(`ALTER TABLE notifications DROP COLUMN deleted_at`);
  }
}
