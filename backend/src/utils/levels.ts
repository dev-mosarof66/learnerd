/** The four learning modes. A learner has one active mode at a time. */
export const MODES = ['everyday', 'academic', 'professional', 'ielts'] as const;
export type Mode = (typeof MODES)[number];

export const CEFR = ['A1', 'A2', 'B1', 'B2', 'C1'] as const;

export const CEFR_NAMES: Record<string, string> = {
  A1: 'Beginner',
  A2: 'Elementary',
  B1: 'Intermediate',
  B2: 'Upper intermediate',
  C1: 'Advanced',
  C2: 'Proficient',
};

/** CEFR cut-offs on the 0..100 level score (same as the app). */
const CUTS: [number, string][] = [
  [20, 'A1'],
  [40, 'A2'],
  [60, 'B1'],
  [75, 'B2'],
  [90, 'C1'],
];

/** "B1", or "Band 6.5" for IELTS. Same rules as the app's `levelLabel`. */
export function levelLabel(mode: Mode, score: number): string {
  if (mode === 'ielts') {
    const band = Math.min(8.5, Math.max(3.5, 3.5 + (score / 100) * 5));
    return `Band ${(Math.round(band * 2) / 2).toFixed(1)}`;
  }
  for (const [max, label] of CUTS) if (score < max) return label;
  return 'C2';
}

/**
 * Rough offsets between modes until each mode is checked on its own
 * (same as the app's result screen).
 */
export const MODE_OFFSET: Record<Mode, number> = { everyday: 6, academic: -10, professional: 0, ielts: 0 };

export const clamp = (v: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, v));
