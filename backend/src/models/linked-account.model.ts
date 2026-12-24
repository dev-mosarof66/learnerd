import { Column, CreateDateColumn, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';

export type Provider = 'google' | 'apple' | 'phone';

/** A sign-in method on an account: Google or Apple subject, or a phone number. */
@Entity('linked_accounts')
@Index(['provider', 'subject'], { unique: true })
export class LinkedAccount {
  @PrimaryGeneratedColumn('uuid') id!: string;

  @Index()
  @Column({ name: 'user_id', type: 'uuid' })
  userId!: string;

  @Column({ type: 'text' }) provider!: Provider;

  /** Google/Apple "sub", or the phone number in E.164. */
  @Column({ type: 'text' }) subject!: string;

  @Column({ type: 'text', nullable: true }) email!: string | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
}
