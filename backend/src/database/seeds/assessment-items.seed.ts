import { academicItems } from './items/academic';
import { everydayItems } from './items/everyday';
import { ieltsItems } from './items/ielts';
import { professionalItems } from './items/professional';
import type { SeedItem } from './item-builders';

export type { SeedItem } from './item-builders';

/**
 * The placement bank (doc 8.8): per mode 30 grammar (6 per level A1..C1),
 * 15 listening (3 per level), 6 speaking prompts and 2 writing tasks.
 */
export const seedItems: SeedItem[] = [...everydayItems, ...academicItems, ...professionalItems, ...ieltsItems];
