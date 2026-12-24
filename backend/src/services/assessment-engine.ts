/**
 * The adaptive placement rules from 8.8, kept free of I/O so they can be
 * tested on their own. Levels 0..4 are A1..C1; θ is ability on that scale.
 */
import type { Section } from '../models';
import { clamp, levelLabel, type Mode } from '../utils/levels';

export const SECTIONS: Section[] = ['grammar', 'listening', 'speaking', 'writing'];

/** Items per section. Speaking may be skipped. */
export const BLUEPRINT: Record<Section, number> = { grammar: 8, listening: 5, speaking: 2, writing: 1 };

export const isAdaptive = (s: Section) => s === 'grammar' || s === 'listening';

export const START_THETA = 2.0;
const THETA_MIN = -0.5;
const THETA_MAX = 4.5;

/** Chance a learner at θ answers an item of difficulty b (2PL, a = 1.7). */
export const pCorrect = (theta: number, b: number) => 1 / (1 + Math.exp(-1.7 * (theta - b)));

/**
 * One step of the update after answering. `answered` is how many items of
 * this section came before, so early answers move θ more than later ones.
 * "Not sure" counts as wrong (x = 0).
 */
export function updateTheta(theta: number, b: number, correct: boolean, answered: number): number {
  const k = 1.6 / (1 + 0.5 * answered);
  return clamp(theta + k * ((correct ? 1 : 0) - pCorrect(theta, b)), THETA_MIN, THETA_MAX);
}

export interface Candidate {
  id: string;
  level: number;
  exposureCount: number;
}

/**
 * The next item: the level nearest round(θ), less-shown items first, random
 * among ties so learners don't all see the same path.
 */
export function pickItem<T extends Candidate>(theta: number, candidates: T[], rand: () => number = Math.random): T | null {
  if (candidates.length === 0) return null;
  const target = clamp(Math.round(theta), 0, 4);
  const minExposure = Math.min(...candidates.map((c) => c.exposureCount));
  const cost = (c: T) => Math.abs(c.level - target) + Math.min(0.9, (c.exposureCount - minExposure) * 0.01);
  const best = Math.min(...candidates.map(cost));
  const ties = candidates.filter((c) => cost(c) - best < 1e-9);
  return ties[Math.floor(rand() * ties.length)] ?? ties[0] ?? null;
}

/** Score at the centre of each level band, A1..C1. */
const BAND_CENTRES = [10, 30, 50, 67, 82];

/** θ to a 0..100 section score by interpolating band centres. Capped at 89. */
export function thetaToScore(theta: number): number {
  let s: number;
  if (theta <= 0) s = BAND_CENTRES[0]! + 20 * theta;
  else if (theta >= 4) s = BAND_CENTRES[4]! + 15 * (theta - 4);
  else {
    const i = Math.floor(theta);
    const f = theta - i;
    s = BAND_CENTRES[i]! + f * (BAND_CENTRES[i + 1]! - BAND_CENTRES[i]!);
  }
  return Math.round(clamp(s, 0, 89));
}

/** Speaking is a length heuristic until real scoring lands (8.8). */
export const speakingScore = (seconds: number) => (seconds < 3 ? 25 : Math.round(Math.min(85, 35 + 2 * seconds)));

export const countWords = (text: string) => text.match(/[A-Za-z0-9'’-]+/g)?.length ?? 0;

/**
 * Same heuristic as the app: length, an opening, a closing, and covering the
 * task (any of the task's keywords).
 */
export function writingScore(text: string, keywords: string[] = []): number {
  const words = countWords(text);
  if (words === 0) return 0;
  const t = text.toLowerCase();
  let score = Math.round((Math.min(words, 60) / 60) * 64);
  if (/^\s*(hi|hello|dear)\b/.test(t)) score += 12;
  if (keywords.some((k) => t.includes(k.toLowerCase()))) score += 12;
  if (/\b(thanks|thank you|regards|best|cheers|sorry)\b/.test(t)) score += 12;
  return clamp(score, 0, 100);
}

export interface SectionScores {
  grammar: number | null;
  listening: number | null;
  speaking: number | null;
  writing: number | null;
}

/** Average of the sections actually done. */
export function overallScore(s: SectionScores): number {
  const done = [s.grammar, s.listening, s.speaking, s.writing].filter((v): v is number => v !== null);
  return done.length ? Math.round(done.reduce((a, b) => a + b, 0) / done.length) : 0;
}

/** An honest range around the estimate (one short check is never exact). */
export function levelRange(mode: Mode, score: number): { low: string; high: string } {
  return { low: levelLabel(mode, clamp(score - 7, 0, 100)), high: levelLabel(mode, clamp(score + 7, 0, 100)) };
}
