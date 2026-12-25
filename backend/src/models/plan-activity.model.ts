import { Column, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';

export type ActivityKind = 'lesson' | 'check_in' | 'weekly_test';

/** One day's item in a plan. */
@Entity('plan_activities')
export class PlanActivity {
  @PrimaryGeneratedColumn('uuid') id!: string;

  @Index()
  @Column({ name: 'plan_id', type: 'uuid' })
  planId!: string;

  /** 0-based practice day in the week. */
  @Column({ name: 'day_index', type: 'int' }) dayIndex!: number;

  @Column({ type: 'text' }) kind!: ActivityKind;

  @Column({ type: 'text' }) title!: string;

  @Column({ type: 'text', nullable: true }) skill!: string | null;

  @Column({ type: 'int' }) minutes!: number;

  /** One line on what the learner does, and why it is in their plan. */
  @Column({ type: 'text', nullable: true }) description!: string | null;
}
