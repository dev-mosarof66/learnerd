import { Column, CreateDateColumn, Entity, PrimaryGeneratedColumn, UpdateDateColumn } from 'typeorm';
import type { UserStatus } from '../utils/tokens';

/**
 * A learner. Starts as a guest (status "guest") on the first screen, so the
 * level check, preferences and plan all belong to one row; signing in turns
 * it "active" and links a Google, Apple or phone account.
 */
@Entity('users')
export class User {
  @PrimaryGeneratedColumn('uuid') id!: string;

  @Column({ type: 'text', default: 'guest' }) status!: UserStatus;

  @Column({ name: 'last_seen_at', type: 'timestamptz', nullable: true }) lastSeenAt!: Date | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' }) updatedAt!: Date;
}
