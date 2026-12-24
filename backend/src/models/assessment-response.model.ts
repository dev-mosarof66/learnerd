import { Column, CreateDateColumn, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';
import type { Section } from './assessment-item.model';

/** One answer, with θ before and after for calibration (8.7, 8.8). */
@Entity('assessment_responses')
export class AssessmentResponse {
  @PrimaryGeneratedColumn('uuid') id!: string;

  @Index()
  @Column({ name: 'session_id', type: 'uuid' })
  sessionId!: string;

  @Index()
  @Column({ name: 'item_id', type: 'uuid', nullable: true })
  itemId!: string | null;

  @Column({ type: 'text' }) section!: Section;

  /** 1-based position in the section. */
  @Column({ type: 'int' }) position!: number;

  /** Raw answer: { choice }, { notSure: true }, { seconds }, { skip: true }, { text }. */
  @Column({ type: 'jsonb' }) answer!: Record<string, unknown>;

  @Column({ type: 'boolean', nullable: true }) correct!: boolean | null;

  /** 0..100 for speaking and writing. */
  @Column({ type: 'int', nullable: true }) score!: number | null;

  @Column({ name: 'theta_before', type: 'double precision', nullable: true }) thetaBefore!: number | null;
  @Column({ name: 'theta_after', type: 'double precision', nullable: true }) thetaAfter!: number | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
}
