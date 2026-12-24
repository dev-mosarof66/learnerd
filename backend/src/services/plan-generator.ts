/**
 * Builds a plan from its inputs: week-1 activities and the 12-week forecast.
 * Pure, so the worker and the tests share it. Ported from the app's
 * `weekOnePlan` and `forecastScores`.
 */
import type { ActivityKind, Forecast, PlanInputs } from '../models';
import { levelLabel, type Mode } from '../utils/levels';

export const FORECAST_WEEKS = 12;

export const MODE_NAMES: Record<Mode, string> = {
  everyday: 'Everyday English',
  academic: 'Academic English',
  professional: 'Professional English',
  ielts: 'IELTS',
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
  everyday: [
    ['Greetings and small talk', 'Speaking'],
    ['Ordering food and drinks', 'Vocabulary'],
    ['Texting friends naturally', 'Writing'],
    ['Asking for directions', 'Listening'],
    ['Present simple for routines', 'Grammar'],
  ],
  academic: [
    ['Introducing yourself in class', 'Speaking'],
    ['Following a short lecture', 'Listening'],
    ['Linking words for essays', 'Writing'],
    ['Academic word list: set 1', 'Vocabulary'],
    ['The passive in reports', 'Grammar'],
  ],
  ielts: [
    ['Speaking Part 1: about you', 'Speaking'],
    ['Listening Section 1', 'Listening'],
    ['Task 1: describing a chart', 'Writing'],
    ['Skimming and scanning', 'Reading'],
    ['Band-boosting vocabulary', 'Vocabulary'],
  ],
};

export interface ActivityDraft {
  dayIndex: number;
  kind: ActivityKind;
  title: string;
  skill: string | null;
  minutes: number;
}

/**
 * One item per practice day: a quick check-in on day 3 (weeks of 4+ days),
 * the week test on the last day, lessons in between, weakest skills first.
 */
export function weekOne(inputs: PlanInputs): ActivityDraft[] {
  const n = Math.min(7, Math.max(1, inputs.daysPerWeek));
  const focus = inputs.focus.map((f) => f.toLowerCase());
  const rank = (skill: string) => {
    const i = focus.indexOf(skill.toLowerCase());
    return i === -1 ? focus.length : i;
  };
  const lessons = [...LESSONS[inputs.mode]].sort((a, b) => rank(a[1]) - rank(b[1]));
  const min = inputs.minutesPerDay;
  const out: ActivityDraft[] = [];
  let next = 0;
  for (let i = 0; i < n; i++) {
    if (i === n - 1) out.push({ dayIndex: i, kind: 'weekly_test', title: 'Week 1 test', skill: 'All skills', minutes: min });
    else if (i === 2 && n >= 4) out.push({ dayIndex: i, kind: 'check_in', title: 'Quick check-in', skill: null, minutes: 3 });
    else {
      const [title, skill] = lessons[next++ % lessons.length]!;
      out.push({ dayIndex: i, kind: 'lesson', title, skill, minutes: min });
    }
  }
  return out;
}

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
