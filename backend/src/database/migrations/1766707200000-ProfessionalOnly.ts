import type { MigrationInterface, QueryRunner } from 'typeorm';

/**
 * Professional English is now the only mode. Other modes' learner rows go,
 * their live plans are superseded, and a learner left with no active mode
 * gets Professional if they have it. Check results stay as history; the
 * seed retires the other modes' items on the next migrate.
 */
export class ProfessionalOnly1766707200000 implements MigrationInterface {
  name = 'ProfessionalOnly1766707200000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`DELETE FROM learner_modes WHERE mode <> 'professional'`);
    await q.query(
      `UPDATE learning_plans SET status = 'superseded' WHERE mode <> 'professional' AND status IN ('building', 'ready', 'active')`,
    );
    await q.query(`UPDATE learner_modes SET is_active = true WHERE mode = 'professional' AND NOT is_active`);
  }

  async down(): Promise<void> {
    // Deleted rows can't come back; nothing else to undo.
  }
}
