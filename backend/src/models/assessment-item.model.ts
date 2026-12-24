import { Column, CreateDateColumn, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';
import type { Mode } from '../utils/levels';

export type Section = 'grammar' | 'listening' | 'speaking' | 'writing';

/** Server-only: the right option, or the words that show a writing task was covered. */
export interface AnswerKey {
  answer?: number;
  keywords?: string[];
}

/**
 * A placement item. `content` is what the learner sees; `answerKey` never
 * leaves the server. `level` is 0..4 for A1..C1. `modes` empty = every mode.
 */
@Entity('assessment_items')
@Index(['section', 'level'])
export class AssessmentItem {
  @PrimaryGeneratedColumn('uuid') id!: string;

  /** Stable seed key, e.g. "pr-g-07"; the seed upserts by it. */
  @Index({ unique: true })
  @Column({ type: 'text', nullable: true })
  code!: string | null;

  @Column({ type: 'text' }) section!: Section;

  @Column({ type: 'int' }) level!: number;

  @Column({ type: 'text', array: true, default: () => "'{}'" }) modes!: Mode[];

  @Column({ type: 'jsonb' }) content!: Record<string, unknown>;

  @Column({ name: 'answer_key', type: 'jsonb', nullable: true }) answerKey!: AnswerKey | null;

  @Column({ name: 'exposure_count', type: 'int', default: 0 }) exposureCount!: number;

  @Column({ type: 'boolean', default: true }) active!: boolean;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
}
