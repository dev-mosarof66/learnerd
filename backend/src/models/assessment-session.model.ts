import { Column, CreateDateColumn, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';
import type { Mode } from '../utils/levels';
import type { Section } from './assessment-item.model';

export type AssessmentStatus = 'in_progress' | 'paused' | 'completed' | 'skipped';

/**
 * One level check. The server owns the path: section, position and the item
 * on screen. It can be taken before login (public), then claimed.
 */
@Entity('assessment_sessions')
export class AssessmentSession {
  @PrimaryGeneratedColumn('uuid') id!: string;

  /** Null until a signed-in learner claims a check taken before login. */
  @Index()
  @Column({ name: 'user_id', type: 'uuid', nullable: true })
  userId!: string | null;

  /** sha256 of the check's secret token: whoever holds the token can continue it. */
  @Column({ name: 'token_hash', type: 'text', nullable: true }) tokenHash!: string | null;

  @Column({ type: 'text' }) mode!: Mode;

  @Column({ type: 'text', default: 'in_progress' }) status!: AssessmentStatus;

  /** Current section; null once writing is done. */
  @Column({ type: 'text', nullable: true }) section!: Section | null;

  /** Items answered in the current section. */
  @Column({ name: 'section_index', type: 'int', default: 0 }) sectionIndex!: number;

  /** Ability estimate θ per adaptive section, e.g. { grammar: 2.4 }. */
  @Column({ type: 'jsonb', default: () => "'{}'" }) thetas!: Partial<Record<Section, number>>;

  /** The item the learner is looking at; a response must answer this one. */
  @Column({ name: 'current_item_id', type: 'uuid', nullable: true }) currentItemId!: string | null;

  @Column({ name: 'speaking_skipped', type: 'boolean', default: false }) speakingSkipped!: boolean;

  @CreateDateColumn({ name: 'started_at', type: 'timestamptz' }) startedAt!: Date;

  @Column({ name: 'completed_at', type: 'timestamptz', nullable: true }) completedAt!: Date | null;
}
