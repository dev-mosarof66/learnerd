import { describe, expect, it } from 'vitest';
import { daysUntilRecheck, focusSkill, recommend, type RecommendationContext, type Skills } from '../src/services/recommendation-rules';

const skills = (s: Partial<Skills>): Skills => ({ grammar: 70, listening: 70, speaking: 70, writing: 70, ...s });
const ctx = (c: Partial<RecommendationContext>): RecommendationContext => {
  const base = { skills: skills({}), nextCheckInDays: 20, hasPlan: true, interests: [], ...c };
  return { focus: focusSkill(base.skills), ...base };
};

describe('focus', () => {
  it('is the lowest skill, ignoring skipped ones', () => {
    expect(focusSkill(skills({ speaking: 48, writing: 58 }))).toBe('speaking');
    expect(focusSkill(skills({ speaking: null, writing: 50 }))).toBe('writing');
  });

  it('is null with no check, no scores, or skills within 5 points', () => {
    expect(focusSkill(null)).toBeNull();
    expect(focusSkill({ grammar: null, listening: null, speaking: null, writing: null })).toBeNull();
    expect(focusSkill(skills({ speaking: 65 }))).toBeNull();
  });
});

describe('re-check', () => {
  it('is due 28 days after the check, never below 0', () => {
    const now = new Date('2026-12-25T12:00:00Z');
    expect(daysUntilRecheck(new Date('2026-12-25T12:00:00Z'), now)).toBe(28);
    expect(daysUntilRecheck(new Date('2026-12-13T12:00:00Z'), now)).toBe(16);
    expect(daysUntilRecheck(new Date('2026-10-01T00:00:00Z'), now)).toBe(0);
    expect(daysUntilRecheck(null, now)).toBeNull();
  });
});

describe('recommend', () => {
  it('trains the weakest skill first', () => {
    const items = recommend(ctx({ skills: skills({ listening: 40 }) }));
    expect(items[0]).toMatchObject({
      id: 'focus-listening',
      kind: 'situation',
      situation: 'phone_call',
      reason: 'Listening is your lowest skill',
    });
    expect(recommend(ctx({ skills: skills({ writing: 40 }) }))[0]).toMatchObject({ situation: 'client_email' });
    expect(recommend(ctx({ skills: skills({ grammar: 40 }) }))[0]).toMatchObject({ kind: 'lesson', route: '/path' });
  });

  it('picks the speaking situation from interests', () => {
    const weak = skills({ speaking: 40 });
    expect(recommend(ctx({ skills: weak }))[0]!.situation).toBe('meeting');
    expect(recommend(ctx({ skills: weak, interests: ['Sports', 'Music'] }))[0]!.situation).toBe('small_talk');
    expect(recommend(ctx({ skills: weak, interests: ['Sports', 'Business'] }))[0]!.situation).toBe('meeting');
  });

  it('asks for a plan when there is none', () => {
    const items = recommend(ctx({ hasPlan: false }));
    expect(items[0]).toMatchObject({ kind: 'lesson', title: 'Build your first plan' });
  });

  it('suggests a re-check in the last 3 days', () => {
    expect(recommend(ctx({ nextCheckInDays: 4 })).some((i) => i.kind === 'check')).toBe(false);
    expect(recommend(ctx({ nextCheckInDays: 2 })).find((i) => i.kind === 'check')?.reason).toBe('Your re-check is due in 2 days');
    expect(recommend(ctx({ nextCheckInDays: 0 })).find((i) => i.kind === 'check')?.reason).toBe('Your re-check is due');
  });

  it('starts with the level check before any result', () => {
    const items = recommend(ctx({ skills: null, nextCheckInDays: null, hasPlan: false }));
    expect(items[0]).toMatchObject({ id: 'check-first', kind: 'check' });
    expect(items.some((i) => i.title === 'Build your first plan')).toBe(false);
  });

  it('always offers polish, returns at most 4 and never repeats a situation', () => {
    const many = recommend(
      ctx({ skills: skills({ speaking: 30 }), hasPlan: false, nextCheckInDays: 1, interests: ['Career growth', 'Business', 'Sports'] }),
    );
    expect(many).toHaveLength(4);
    for (const c of [ctx({}), ctx({ hasPlan: false, nextCheckInDays: 0, skills: skills({ writing: 10 }) })]) {
      expect(recommend(c).some((i) => i.kind === 'polish')).toBe(true);
    }
    const all = recommend(ctx({ skills: skills({ speaking: 30 }), interests: ['Sports', 'Movies & TV'] }), undefined, 20);
    const practice = all.filter((i) => i.kind === 'situation').map((i) => i.situation);
    expect(new Set(practice).size).toBe(practice.length);
    expect(new Set(all.map((i) => i.id)).size).toBe(all.length);
  });

  it('keeps reasons short', () => {
    const all = recommend(ctx({ skills: skills({ speaking: 30 }), interests: ['Career growth', 'Business', 'Sports'] }), undefined, 20);
    for (const i of all) expect(i.reason.length).toBeLessThanOrEqual(60);
  });
});
