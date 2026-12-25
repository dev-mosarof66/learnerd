import { Column, CreateDateColumn, Entity, PrimaryColumn } from 'typeorm';
import type { TodayPickType } from '../services/resource-rules';

/** A learner's Resources top-card pick for one day. */
@Entity('daily_picks')
export class DailyPick {
  @PrimaryColumn({ name: 'user_id', type: 'uuid' }) userId!: string;
  /** YYYY-MM-DD in DAILY_PICKS_TZ. */
  @PrimaryColumn({ type: 'date' }) day!: string;
  @Column({ type: 'text' }) type!: TodayPickType;
  @Column({ name: 'resource_id', type: 'text', nullable: true }) resourceId!: string | null;
  @Column({ name: 'mistake_id', type: 'uuid', nullable: true }) mistakeId!: string | null;
  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
}
