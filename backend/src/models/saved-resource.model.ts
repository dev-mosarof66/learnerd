import { CreateDateColumn, Entity, PrimaryColumn } from 'typeorm';

/** A word or phrase a learner saved, by public id (`word:deadline`). */
@Entity('saved_resources')
export class SavedResource {
  @PrimaryColumn({ name: 'user_id', type: 'uuid' }) userId!: string;
  @PrimaryColumn({ name: 'resource_id', type: 'text' }) resourceId!: string;
  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' }) createdAt!: Date;
}
