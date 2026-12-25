import { Column, CreateDateColumn, Entity, PrimaryGeneratedColumn } from 'typeorm';

export type MistakeSource = 'polish' | 'lesson';

/** A correction the learner got, kept so they can review it later. */
@Entity('learner_mistakes')
export class LearnerMistake {
  @PrimaryGeneratedColumn('uuid') id!: string;
  @Column({ name: 'user_id', type: 'uuid' }) userId!: string;
  @Column({ type: 'text' }) source!: MistakeSource;
  @Column({ type: 'text' }) before!: string;
  @Column({ type: 'text' }) after!: string;
  @Column({ type: 'text' }) why!: string;
  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
}
