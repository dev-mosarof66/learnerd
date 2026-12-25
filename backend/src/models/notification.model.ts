import { Column, CreateDateColumn, Entity, PrimaryGeneratedColumn } from 'typeorm';

export const NOTIFICATION_TYPES = ['welcome', 'plan_ready', 'daily_reminder'] as const;
export type NotificationType = (typeof NOTIFICATION_TYPES)[number];

/** One entry in a learner's notification inbox. */
@Entity('notifications')
export class Notification {
  @PrimaryGeneratedColumn('uuid') id!: string;
  @Column({ name: 'user_id', type: 'uuid' }) userId!: string;
  @Column({ type: 'text' }) type!: NotificationType;
  @Column({ type: 'text' }) title!: string;
  @Column({ type: 'text' }) body!: string;

  /** Unique per learner, so a retried job can't add the same entry twice. */
  @Column({ name: 'dedupe_key', type: 'text' }) dedupeKey!: string;

  @Column({ name: 'read_at', type: 'timestamptz', nullable: true }) readAt!: Date | null;
  @Column({ name: 'deleted_at', type: 'timestamptz', nullable: true }) deletedAt!: Date | null;
  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
}
