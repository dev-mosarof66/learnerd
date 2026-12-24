import { Column, CreateDateColumn, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';
import type { Mode } from '../utils/levels';

/**
 * A mode the learner has started, with its own level. Exactly one row per
 * user is active (enforced by a partial unique index in the migration).
 */
@Entity('learner_modes')
@Index(['userId', 'mode'], { unique: true })
export class LearnerMode {
  @PrimaryGeneratedColumn('uuid') id!: string;

  @Column({ name: 'user_id', type: 'uuid' }) userId!: string;

  @Column({ type: 'text' }) mode!: Mode;

  @Column({ name: 'is_active', type: 'boolean', default: false }) isActive!: boolean;

  /** Level-check score 0..100; null until checked. */
  @Column({ name: 'level_score', type: 'int', nullable: true }) levelScore!: number | null;

  @Column({ name: 'level_label', type: 'text', nullable: true }) levelLabel!: string | null;

  @Column({ name: 'assessed_at', type: 'timestamptz', nullable: true }) assessedAt!: Date | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
}
