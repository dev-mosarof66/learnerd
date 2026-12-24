import { Column, CreateDateColumn, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';
import type { Mode } from '../utils/levels';

/** The outcome of a finished check. */
@Entity('assessment_results')
export class AssessmentResult {
  @PrimaryGeneratedColumn('uuid') id!: string;

  @Index({ unique: true })
  @Column({ name: 'session_id', type: 'uuid' })
  sessionId!: string;

  /** Null until claimed by a signed-in learner. */
  @Index()
  @Column({ name: 'user_id', type: 'uuid', nullable: true })
  userId!: string | null;

  @Column({ type: 'text' }) mode!: Mode;

  @Column({ type: 'int', nullable: true }) grammar!: number | null;
  @Column({ type: 'int', nullable: true }) listening!: number | null;
  @Column({ type: 'int', nullable: true }) speaking!: number | null;
  @Column({ type: 'int', nullable: true }) writing!: number | null;

  /** Average of the sections actually done, 0..100. */
  @Column({ type: 'int' }) overall!: number;

  @Column({ name: 'level_label', type: 'text' }) levelLabel!: string;

  /** Honest range, e.g. "B1" to "B2". */
  @Column({ name: 'range_low', type: 'text' }) rangeLow!: string;
  @Column({ name: 'range_high', type: 'text' }) rangeHigh!: string;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
}
