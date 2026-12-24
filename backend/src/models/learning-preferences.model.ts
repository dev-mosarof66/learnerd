import { Column, Entity, PrimaryColumn, UpdateDateColumn } from 'typeorm';

/** Answers from the customise steps: interests, schedule, reminder, how they found us. */
@Entity('learning_preferences')
export class LearningPreferences {
  @PrimaryColumn({ name: 'user_id', type: 'uuid' }) userId!: string;

  @Column({ type: 'text', array: true, default: () => "'{}'" }) interests!: string[];

  @Column({ name: 'learning_styles', type: 'text', array: true, default: () => "'{}'" }) learningStyles!: string[];

  @Column({ name: 'days_per_week', type: 'int', default: 5 }) daysPerWeek!: number;

  @Column({ name: 'minutes_per_day', type: 'int', default: 15 }) minutesPerDay!: number;

  /** "HH:MM" in the learner's time zone; null when reminders are off. */
  @Column({ name: 'reminder_time', type: 'text', nullable: true }) reminderTime!: string | null;

  @Column({ name: 'reminders_enabled', type: 'boolean', default: true }) remindersEnabled!: boolean;

  @Column({ name: 'referral_source', type: 'text', nullable: true }) referralSource!: string | null;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' }) updatedAt!: Date;
}
