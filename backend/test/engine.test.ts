import { describe, expect, it } from 'vitest';
import {
  levelRange,
  overallScore,
  pCorrect,
  pickItem,
  speakingScore,
  START_THETA,
  thetaToScore,
  updateTheta,
  writingScore,
} from '../src/services/assessment-engine';

describe('adaptive level check', () => {
  it('is 50/50 when ability matches difficulty', () => {
    expect(pCorrect(2, 2)).toBeCloseTo(0.5);
  });

  it('moves up on a right answer, down on a wrong one, and less over time', () => {
    const up = updateTheta(START_THETA, 2, true, 0);
    const down = updateTheta(START_THETA, 2, false, 0);
    expect(up).toBeGreaterThan(START_THETA);
    expect(down).toBeLessThan(START_THETA);
    const late = updateTheta(START_THETA, 2, true, 6);
    expect(late - START_THETA).toBeLessThan(up - START_THETA);
  });

  it('stays inside its bounds', () => {
    let t = START_THETA;
    for (let i = 0; i < 30; i++) t = updateTheta(t, 4, true, 0);
    expect(t).toBeLessThanOrEqual(4.5);
    for (let i = 0; i < 30; i++) t = updateTheta(t, 0, false, 0);
    expect(t).toBeGreaterThanOrEqual(-0.5);
  });

  it('picks the nearest level, preferring less-shown items', () => {
    const items = [
      { id: 'a1', level: 0, exposureCount: 0 },
      { id: 'b1-worn', level: 2, exposureCount: 50 },
      { id: 'b1-fresh', level: 2, exposureCount: 0 },
      { id: 'c1', level: 4, exposureCount: 0 },
    ];
    expect(pickItem(2.2, items)?.id).toBe('b1-fresh');
    expect(pickItem(3.9, items)?.id).toBe('c1');
    expect(pickItem(-0.4, items)?.id).toBe('a1');
    expect(pickItem(2, [])).toBeNull();
  });

  it('maps θ onto band centres and caps at 89', () => {
    expect(thetaToScore(0)).toBe(10);
    expect(thetaToScore(2)).toBe(50);
    expect(thetaToScore(2.5)).toBe(59);
    expect(thetaToScore(4.5)).toBe(89);
    expect(thetaToScore(-0.5)).toBe(0);
  });

  it('a strong run of answers lands higher than a weak one', () => {
    let strong = START_THETA;
    let weak = START_THETA;
    [1, 2, 2, 3, 3, 3, 4, 4].forEach((b, i) => {
      strong = updateTheta(strong, b, true, i);
      weak = updateTheta(weak, b, false, i);
    });
    expect(thetaToScore(strong)).toBeGreaterThan(65);
    expect(thetaToScore(weak)).toBeLessThan(30);
  });
});

describe('speaking and writing heuristics', () => {
  it('scores speaking by length', () => {
    expect(speakingScore(1)).toBe(25);
    expect(speakingScore(10)).toBe(55);
    expect(speakingScore(45)).toBe(85);
  });

  it('scores writing like the app', () => {
    expect(writingScore('')).toBe(0);
    const email =
      'Hi Alex, sorry but something came up today and I cannot make our meeting at 3 PM. Could we move it to tomorrow at the same time? Thanks, Sam';
    expect(writingScore(email, ['tomorrow'])).toBeGreaterThan(writingScore(email));
    expect(writingScore(email, ['tomorrow'])).toBeLessThanOrEqual(100);
  });
});

describe('result', () => {
  it('averages only the sections done', () => {
    expect(overallScore({ grammar: 60, listening: 40, speaking: null, writing: 50 })).toBe(50);
    expect(overallScore({ grammar: null, listening: null, speaking: null, writing: null })).toBe(0);
  });

  it('gives an honest range', () => {
    expect(levelRange('professional', 58)).toEqual({ low: 'B1', high: 'B2' });
    expect(levelRange('professional', 45)).toEqual({ low: 'A2', high: 'B1' });
    expect(levelRange('professional', 50)).toEqual({ low: 'B1', high: 'B1' });
  });
});
