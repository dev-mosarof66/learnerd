/**
 * Builds a plan from its inputs: week-1 activities and the 12-week forecast.
 * Pure, so the worker and the tests share it. Ported from the app's
 * `weekOnePlan` and `forecastScores`.
 */
import type { ActivityKind, Forecast, PlanInputs } from '../models';
import { levelLabel, type Mode } from '../utils/levels';

export const FORECAST_WEEKS = 12;

export const MODE_NAMES: Record<Mode, string> = {
  professional: 'Professional English',
};

/** Starter week-1 lessons per mode: [title, skill]. TODO(content): from the lesson catalogue. */
export const LESSONS: Record<Mode, [string, string][]> = {
  professional: [
    ['Introduce yourself at work', 'Speaking'],
    ['Past simple for status updates', 'Grammar'],
    ['Polite emails that get replies', 'Writing'],
    ['Small talk before meetings', 'Listening'],
    ['Useful phrases for meetings', 'Vocabulary'],
  ],
};

/** Skills a lesson may train. */
export const SKILLS = ['Grammar', 'Vocabulary', 'Listening', 'Speaking', 'Writing', 'Reading'] as const;
export type Skill = (typeof SKILLS)[number];

export interface ActivityDraft {
  dayIndex: number;
  kind: ActivityKind;
  title: string;
  skill: string | null;
  minutes: number;
  description: string | null;
}

/** A lesson to put in a lesson day, from the rules or from Gemini. */
export interface LessonDraft {
  title: string;
  skill: string;
  description: string | null;
}

const CHECK_IN_MINUTES = 3;

/**
 * The shape of the week, one item per practice day: a quick check-in on day 3
 * (weeks of 4+ days), the week test on the last day, lessons in between.
 */
export function weekSlots(inputs: PlanInputs): ActivityKind[] {
  const n = Math.min(7, Math.max(1, inputs.daysPerWeek));
  return Array.from({ length: n }, (_, i): ActivityKind => (i === n - 1 ? 'weekly_test' : i === 2 && n >= 4 ? 'check_in' : 'lesson'));
}

export const lessonCount = (inputs: PlanInputs) => weekSlots(inputs).filter((k) => k === 'lesson').length;

/** The fixed starter lessons for the mode, weakest skills first. */
export function rulesLessons(inputs: PlanInputs, count = lessonCount(inputs)): LessonDraft[] {
  const focus = inputs.focus.map((f) => f.toLowerCase());
  const rank = (skill: string) => {
    const i = focus.indexOf(skill.toLowerCase());
    return i === -1 ? focus.length : i;
  };
  const lessons = [...LESSONS[inputs.mode]].sort((a, b) => rank(a[1]) - rank(b[1]));
  return Array.from({ length: count }, (_, i) => {
    const [title, skill] = lessons[i % lessons.length]!;
    return { title, skill, description: null };
  });
}

/** Fills the week's lesson days with `lessons`, in order. */
export function assembleWeek(inputs: PlanInputs, lessons: LessonDraft[]): ActivityDraft[] {
  const min = inputs.minutesPerDay;
  let next = 0;
  return weekSlots(inputs).map((kind, dayIndex): ActivityDraft => {
    if (kind === 'weekly_test')
      return {
        dayIndex,
        kind,
        title: 'Week 1 test',
        skill: 'All skills',
        minutes: min,
        description: 'A short test of everything this week. It shapes week 2.',
      };
    if (kind === 'check_in')
      return {
        dayIndex,
        kind,
        title: 'Quick check-in',
        skill: null,
        minutes: CHECK_IN_MINUTES,
        description: '5 quick questions so Sora can tune your plan.',
      };
    const l = lessons[next++ % lessons.length]!;
    return { dayIndex, kind, title: l.title, skill: l.skill, minutes: min, description: l.description };
  });
}

/** Week 1 from the fixed rules: the fallback when Gemini is off or fails. */
export const weekOne = (inputs: PlanInputs): ActivityDraft[] => assembleWeek(inputs, rulesLessons(inputs));

/** Weekly gain shrinks with practice time (square root) and as the score rises. */
export function forecastScores(start: number, daysPerWeek: number, minutesPerDay: number, weeks = FORECAST_WEEKS): number[] {
  const pace = 3.0 * Math.sqrt((daysPerWeek * minutesPerDay) / 75);
  const scores = [start];
  for (let w = 1; w <= weeks; w++) {
    const s = scores[w - 1]!;
    scores.push(Math.min(95, s + pace * (1 - s / 105)));
  }
  return scores;
}

/** Without practice: a slow slide as skills go unused. */
export const idleScores = (start: number, weeks = FORECAST_WEEKS) =>
  Array.from({ length: weeks + 1 }, (_, w) => Math.max(0, start - 0.15 * w));

/** First week the level label changes, or null. */
export function levelUpWeek(scores: number[], mode: Mode): number | null {
  const first = levelLabel(mode, Math.round(scores[0]!));
  for (let w = 1; w < scores.length; w++) if (levelLabel(mode, Math.round(scores[w]!)) !== first) return w;
  return null;
}

const r1 = (v: number) => Math.round(v * 10) / 10;

export function forecast(inputs: PlanInputs): Forecast {
  const withPractice = forecastScores(inputs.levelScore, inputs.daysPerWeek, inputs.minutesPerDay);
  return {
    weeks: FORECAST_WEEKS,
    withPractice: withPractice.map(r1),
    withoutPractice: idleScores(inputs.levelScore).map(r1),
    levelUpWeek: levelUpWeek(withPractice, inputs.mode),
    from: levelLabel(inputs.mode, Math.round(withPractice[0]!)),
    to: levelLabel(inputs.mode, Math.round(withPractice[withPractice.length - 1]!)),
  };
}

export const planTitle = (mode: Mode) => `${MODE_NAMES[mode]} · Week 1`;
