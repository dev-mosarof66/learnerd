import { describe, expect, it } from 'vitest';
import type { PlanInputs } from '../src/models';
import { forecast, forecastScores, idleScores, levelUpWeek, weekOne } from '../src/services/plan-generator';

const inputs = (o: Partial<PlanInputs> = {}): PlanInputs => ({
  mode: 'professional',
  levelScore: 55,
  daysPerWeek: 5,
  minutesPerDay: 15,
  interests: [],
  focus: [],
  ...o,
});

describe('week 1', () => {
  it('has one item per day, a check-in on day 3 and the test last', () => {
    const w = weekOne(inputs());
    expect(w).toHaveLength(5);
    expect(w[2]!.kind).toBe('check_in');
    expect(w[4]).toMatchObject({ kind: 'weekly_test', title: 'Week 1 test' });
    expect(w.filter((a) => a.kind === 'lesson')).toHaveLength(3);
  });

  it('skips the check-in on short weeks', () => {
    const w = weekOne(inputs({ daysPerWeek: 3 }));
    expect(w.map((a) => a.kind)).toEqual(['lesson', 'lesson', 'weekly_test']);
    expect(weekOne(inputs({ daysPerWeek: 1 })).map((a) => a.kind)).toEqual(['weekly_test']);
  });

  it('puts the weakest skills first', () => {
    const w = weekOne(inputs({ focus: ['Writing', 'Listening'] }));
    expect(w[0]!.skill).toBe('Writing');
    expect(w[1]!.skill).toBe('Listening');
  });
});

describe('forecast', () => {
  it('rises, slows down and stays capped', () => {
    const s = forecastScores(55, 5, 15);
    expect(s).toHaveLength(13);
    expect(s[12]!).toBeGreaterThan(s[0]!);
    expect(s[1]! - s[0]!).toBeGreaterThan(s[12]! - s[11]!);
    expect(Math.max(...forecastScores(94, 7, 60))).toBeLessThanOrEqual(95);
  });

  it('more practice helps, with diminishing returns', () => {
    const gain = (min: number) => forecastScores(50, 5, min)[12]! - 50;
    expect(gain(30)).toBeGreaterThan(gain(15));
    expect(gain(30)).toBeLessThan(2 * gain(15));
  });

  it('slides slowly without practice', () => {
    const idle = idleScores(55);
    expect(idle[12]).toBeCloseTo(53.2);
  });

  it('finds the level-up week', () => {
    expect(levelUpWeek([58, 59, 60.4], 'everyday')).toBe(2);
    expect(levelUpWeek([50, 51], 'everyday')).toBeNull();
    const f = forecast(inputs());
    expect(f.from).toBe('B1');
    expect(f.withPractice).toHaveLength(13);
  });
});
