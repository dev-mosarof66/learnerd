import { Column, CreateDateColumn, Entity, PrimaryColumn, UpdateDateColumn } from 'typeorm';

/** Name, time zone and explanation language. One row per user. */
@Entity('learner_profiles')
export class LearnerProfile {
  @PrimaryColumn({ name: 'user_id', type: 'uuid' }) userId!: string;

  @Column({ name: 'display_name', type: 'text', nullable: true }) displayName!: string | null;

  /** IANA time zone, e.g. "Asia/Dhaka". Reminders fire in this zone. */
  @Column({ type: 'text', default: 'UTC' }) timezone!: string;

  @Column({ name: 'explanation_language', type: 'text', default: 'bn' }) explanationLanguage!: string;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' }) updatedAt!: Date;
}
