import { Column, Entity, PrimaryColumn, UpdateDateColumn } from 'typeorm';

export type DevicePlatform = 'android' | 'ios';

/** A phone that receives push. A token belongs to whoever signed in on it last. */
@Entity('device_tokens')
export class DeviceToken {
  @PrimaryColumn({ type: 'text' }) token!: string;
  @Column({ name: 'user_id', type: 'uuid' }) userId!: string;
  @Column({ type: 'text' }) platform!: DevicePlatform;
  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' }) updatedAt!: Date;
}
