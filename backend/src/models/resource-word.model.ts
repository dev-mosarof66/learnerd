import { Column, Entity, PrimaryColumn } from 'typeorm';

/** A work word in the Resources tab. Seeded on every migrate. */
@Entity('resource_words')
export class ResourceWord {
  @PrimaryColumn({ type: 'text' }) id!: string;
  @Column({ type: 'text' }) word!: string;
  @Column({ type: 'text' }) ipa!: string;
  @Column({ name: 'part_of_speech', type: 'text' }) partOfSpeech!: string;
  @Column({ type: 'text' }) meaning!: string;
  @Column({ type: 'text' }) bangla!: string;
  @Column({ type: 'text' }) example!: string;
  @Column({ type: 'text' }) topic!: string;
  @Column({ type: 'integer' }) sort!: number;
}
