/** Learning modes. Professional English is the only one; `mode` stays in the API and database. */
export const MODES = ['professional'] as const;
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

/** "B1" and so on. Same rules as the app's `levelLabel`. */
export function levelLabel(_mode: Mode, score: number): string {
  for (const [max, label] of CUTS) if (score < max) return label;
  return 'C2';
}

export const clamp = (v: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, v));
