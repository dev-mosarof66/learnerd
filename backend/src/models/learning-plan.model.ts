import { Column, CreateDateColumn, Entity, Index, PrimaryGeneratedColumn, UpdateDateColumn } from 'typeorm';
import type { Mode } from '../utils/levels';

export type PlanStatus = 'building' | 'ready' | 'active' | 'superseded' | 'failed';

export interface PlanInputs {
  mode: Mode;
  levelScore: number;
  daysPerWeek: number;
  minutesPerDay: number;
  interests: string[];
  /** The two weakest skills from the level check. */
  focus: string[];
}

export interface Forecast {
  weeks: number;
  withPractice: number[];
  withoutPractice: number[];
  levelUpWeek: number | null;
  from: string;
  to: string;
}

/** A week plan for one mode. Versioned: rebuilding makes a new row. */
@Entity('learning_plans')
@Index(['userId', 'mode', 'version'], { unique: true })
export class LearningPlan {
  @PrimaryGeneratedColumn('uuid') id!: string;

  @Column({ name: 'user_id', type: 'uuid' }) userId!: string;

  @Column({ type: 'text' }) mode!: Mode;

  @Column({ type: 'int' }) version!: number;

  @Column({ type: 'text', default: 'building' }) status!: PlanStatus;

  @Column({ type: 'text', nullable: true }) title!: string | null;

  /** Snapshot of everything the plan was built from. */
  @Column({ type: 'jsonb' }) inputs!: PlanInputs;

  @Column({ type: 'jsonb', nullable: true }) forecast!: Forecast | null;

  @Column({ name: 'confirmed_at', type: 'timestamptz', nullable: true }) confirmedAt!: Date | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' }) updatedAt!: Date;
}
