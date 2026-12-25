import { Column, Entity, PrimaryColumn } from 'typeorm';
import type { PhraseKind, PhraseUsage } from '../services/resource-rules';

/** A daily phrase, idiom or phrasal verb in the Resources tab. Seeded on every migrate. */
@Entity('resource_phrases')
export class ResourcePhrase {
  @PrimaryColumn({ type: 'text' }) id!: string;
  @Column({ type: 'text' }) phrase!: string;
  @Column({ type: 'text' }) meaning!: string;
  @Column({ type: 'text' }) bangla!: string;
  @Column({ type: 'text' }) example!: string;
  @Column({ type: 'text' }) usage!: PhraseUsage;
  @Column({ type: 'text' }) kind!: PhraseKind;
  @Column({ type: 'text' }) topic!: string;
  @Column({ type: 'integer' }) sort!: number;
}
