import type { Section } from '../../models';
import type { Mode } from '../../utils/levels';

/**
 * One placement item in the seed bank. `code` is stable forever: the seed
 * upserts by it, so editing an item's text updates it in place.
 * Levels: 0 = A1, 1 = A2, 2 = B1, 3 = B2, 4 = C1.
 */
export interface SeedItem {
  code: string;
  section: Section;
  level: number;
  modes: Mode[];
  content: Record<string, unknown>;
  /** Index of the right option (grammar, listening). */
  answer?: number;
  /** Words that show a writing task was covered (server-only). */
  keywords?: string[];
}

type Draft = Omit<SeedItem, 'modes'>;

/** Fill-the-gap grammar or vocabulary: `before` ___ `after`, four options. */
export const g = (code: string, level: number, before: string, after: string, options: string[], answer: number): Draft => ({
  code,
  section: 'grammar',
  level,
  content: { before, after, options },
  answer,
});

/** A short clip read aloud by text-to-speech, one question, three options. */
export const l = (code: string, level: number, question: string, script: string, options: string[], answer: number): Draft => ({
  code,
  section: 'listening',
  level,
  content: { question, script, options },
  answer,
});

/** A speaking prompt. Levels 1 (A1-A2), 2 (B1), 3 (B2 and up). */
export const sp = (code: string, level: number, prompt: string, maxSeconds = 45): Draft => ({
  code,
  section: 'speaking',
  level,
  content: { prompt, maxSeconds },
});

/** A short writing task. */
export const w = (code: string, level: number, task: string, minWords: number, maxWords: number, keywords: string[]): Draft => ({
  code,
  section: 'writing',
  level,
  content: { task, minWords, maxWords },
  keywords,
});

/** Tags a mode's drafts with that mode. */
export const forMode = (mode: Mode, drafts: Draft[]): SeedItem[] => drafts.map((d) => ({ ...d, modes: [mode] }));
