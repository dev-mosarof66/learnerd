/**
 * The home screen's "what next" engine, rule based for now. Each rule looks at
 * the learner's context and proposes scored candidates; the highest scores win.
 * Pure (no database), so rules are easy to test and to add.
 */
import type { SituationId } from './situations';

export const SKILL_NAMES = ['grammar', 'listening', 'speaking', 'writing'] as const;
export type Skill = (typeof SKILL_NAMES)[number];
export type Skills = Record<Skill, number | null>;

export type RecommendationKind = 'situation' | 'lesson' | 'phrase' | 'polish' | 'check';

export interface Recommendation {
  id: string;
  kind: RecommendationKind;
  title: string;
  reason: string;
  situation: SituationId | null;
  route: string | null;
}

export interface Candidate extends Recommendation {
  score: number;
}

export interface RecommendationContext {
  /** Latest level-check section scores; null before the first check. */
  skills: Skills | null;
  focus: Skill | null;
  nextCheckInDays: number | null;
  hasPlan: boolean;
  interests: string[];
}

export type Rule = (ctx: RecommendationContext) => Candidate[];

export const MAX_ITEMS = 4;
/** A re-check is suggested this long after the latest result. */
export const RECHECK_AFTER_DAYS = 28;
/** Skills this close together count as even: no focus. */
const EVEN_WITHIN = 5;
const DAY_MS = 86_400_000;

/** The lowest scored skill, or null when none are scored or all are within a few points. */
export function focusSkill(skills: Skills | null): Skill | null {
  if (!skills) return null;
  const scored = SKILL_NAMES.filter((s) => skills[s] !== null).map((s) => [s, skills[s]!] as const);
  if (!scored.length) return null;
  const values = scored.map(([, v]) => v);
  if (Math.max(...values) - Math.min(...values) <= EVEN_WITHIN) return null;
  return scored.reduce((low, cur) => (cur[1] < low[1] ? cur : low))[0];
}

/** Whole days until the re-check, never below 0. */
export function daysUntilRecheck(checkedAt: Date | null, now = new Date()): number | null {
  if (!checkedAt) return null;
  const due = checkedAt.getTime() + RECHECK_AFTER_DAYS * DAY_MS;
  return Math.max(0, Math.ceil((due - now.getTime()) / DAY_MS));
}

const has = (interests: string[], ...topics: string[]) => {
  const lower = new Set(interests.map((i) => i.toLowerCase()));
  return topics.some((t) => lower.has(t.toLowerCase()));
};

const SOCIAL = ['Sports', 'Movies & TV', 'Music', 'Food', 'Travel', 'Gaming', 'Books', 'Fashion', 'Nature'];
const WORK = ['Business', 'Technology', 'Career growth', 'News', 'Science'];

const SITUATION_TITLES: Record<SituationId, string> = {
  meeting: 'Practise a meeting update',
  interview: 'Practise interview answers',
  client_email: 'Write a client email',
  presentation: 'Practise presenting an idea',
  phone_call: 'Practise a work phone call',
  small_talk: 'Practise small talk at work',
};

const situation = (id: SituationId, score: number, reason: string): Candidate => ({
  id: `situation-${id}`,
  kind: 'situation',
  title: SITUATION_TITLES[id],
  reason,
  situation: id,
  route: null,
  score,
});

/** Speaking: chatty interests lean to small talk, the rest to meetings. */
function speakingSituation(interests: string[]): SituationId {
  return has(interests, ...SOCIAL) && !has(interests, ...WORK) ? 'small_talk' : 'meeting';
}

/** The weakest skill gets the top practice slot. */
export const weakestSkill: Rule = ({ focus, interests }) => {
  if (!focus) return [];
  const reason = `${focus[0]!.toUpperCase()}${focus.slice(1)} is your lowest skill`;
  switch (focus) {
    case 'speaking':
      return [{ ...situation(speakingSituation(interests), 80, reason), id: 'focus-speaking' }];
    case 'listening':
      return [{ ...situation('phone_call', 80, reason), id: 'focus-listening' }];
    case 'writing':
      return [{ ...situation('client_email', 80, reason), id: 'focus-writing' }];
    case 'grammar':
      return [{ id: 'focus-grammar', kind: 'lesson', title: "Today's grammar lesson", reason, situation: null, route: '/path', score: 80 }];
  }
};

/** No check yet: everything else depends on it. */
export const firstCheck: Rule = ({ skills }) =>
  skills
    ? []
    : [
        {
          id: 'check-first',
          kind: 'check',
          title: 'Take the level check',
          reason: 'See where your English is today',
          situation: null,
          route: null,
          score: 95,
        },
      ];

/** A plan turns practice into a routine. */
export const firstPlan: Rule = ({ hasPlan, skills }) =>
  hasPlan || !skills
    ? []
    : [
        {
          id: 'plan-first',
          kind: 'lesson',
          title: 'Build your first plan',
          reason: 'A plan gives you one short lesson a day',
          situation: null,
          route: null,
          score: 90,
        },
      ];

/** Four weeks after a check, suggest another to see progress. */
export const recheckDue: Rule = ({ nextCheckInDays }) =>
  nextCheckInDays === null || nextCheckInDays > 3
    ? []
    : [
        {
          id: 'check-again',
          kind: 'check',
          title: 'Re-check your level',
          reason:
            nextCheckInDays === 0
              ? 'Your re-check is due'
              : `Your re-check is due in ${nextCheckInDays} day${nextCheckInDays === 1 ? '' : 's'}`,
          situation: null,
          route: null,
          score: 85,
        },
      ];

/** Interests point at the situations the learner is likely to meet. */
export const fromInterests: Rule = ({ interests }) => {
  const out: Candidate[] = [];
  if (has(interests, 'Career growth')) out.push(situation('interview', 55, 'You want to grow your career'));
  if (has(interests, 'Business', 'Technology', 'Science')) out.push(situation('presentation', 50, 'Share ideas with confidence at work'));
  if (has(interests, ...SOCIAL)) out.push(situation('small_talk', 45, 'Chat easily with colleagues'));
  return out;
};

/** With no clear focus, keep speaking moving: it's what professionals use most. */
export const balanced: Rule = ({ skills, focus, interests }) =>
  skills && !focus ? [situation(speakingSituation(interests), 40, 'Your skills are even: keep speaking')] : [];

/** Always useful: tidy a real message before sending it. */
export const polish: Rule = () => [
  {
    id: 'polish-message',
    kind: 'polish',
    title: 'Polish a work message',
    reason: 'Sora makes your message clear and polite',
    situation: null,
    route: null,
    score: 60,
  },
];

/** A useful phrase set for when there's little else to suggest. */
export const phrases: Rule = () => [
  {
    id: 'phrases-meeting',
    kind: 'phrase',
    title: 'Phrases for meetings',
    reason: 'Useful lines for your next meeting',
    situation: 'meeting',
    route: null,
    score: 20,
  },
];

export const RULES: Rule[] = [firstCheck, firstPlan, recheckDue, weakestSkill, polish, fromInterests, balanced, phrases];

/** Runs every rule, keeps the best per id and per situation, and returns the top few. */
export function recommend(ctx: RecommendationContext, rules: Rule[] = RULES, max = MAX_ITEMS): Recommendation[] {
  const candidates = rules.flatMap((r) => r(ctx)).sort((a, b) => b.score - a.score);
  const ids = new Set<string>();
  const situations = new Set<string>();
  const out: Recommendation[] = [];
  for (const { score: _score, ...c } of candidates) {
    if (ids.has(c.id)) continue;
    // One card per situation, except a phrase card may sit beside a practice card.
    const key = c.situation ? `${c.kind === 'phrase' ? 'phrase' : 'practice'}:${c.situation}` : null;
    if (key && situations.has(key)) continue;
    ids.add(c.id);
    if (key) situations.add(key);
    out.push(c);
    if (out.length >= max) break;
  }
  return out;
}
