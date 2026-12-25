/**
 * What the level check showed, in a form a model can read: section scores and
 * the learner's actual answers (the grammar and listening items they missed,
 * what they wrote). The answers make the plan personal; scores alone don't.
 */
import { In } from 'typeorm';
import { db } from '../database/data-source';
import { AssessmentItem, AssessmentResponse, AssessmentResult } from '../models';

export interface Miss {
  /** The item as the learner saw it, e.g. "She ___ to work by bus." */
  item: string;
  chose: string;
  correct: string;
}

export interface Evidence {
  scores: { grammar: number | null; listening: number | null; speaking: number | null; writing: number | null };
  levelLabel: string;
  grammar: { right: number; total: number; misses: Miss[] };
  listening: { right: number; total: number; misses: Miss[] };
  /** Seconds spoken per prompt; empty when speaking was skipped. */
  speaking: { prompt: string; seconds: number }[];
  writing: { task: string; text: string }[];
}

/** Longest piece of learner writing passed on (the check asks for 25–80 words). */
export const MAX_WRITING_CHARS = 800;
const MAX_MISSES = 8;

const str = (v: unknown) => (typeof v === 'string' ? v : '');
const opt = (options: unknown, i: unknown) => (Array.isArray(options) && typeof i === 'number' ? str(options[i]) : '');

/** Pure: builds the evidence from a result, its responses and their items. */
export function evidenceFrom(result: AssessmentResult, responses: AssessmentResponse[], items: Map<string, AssessmentItem>): Evidence {
  const ordered = [...responses].sort((a, b) => a.section.localeCompare(b.section) || a.position - b.position);
  const ev: Evidence = {
    scores: { grammar: result.grammar, listening: result.listening, speaking: result.speaking, writing: result.writing },
    levelLabel: result.levelLabel,
    grammar: { right: 0, total: 0, misses: [] },
    listening: { right: 0, total: 0, misses: [] },
    speaking: [],
    writing: [],
  };

  for (const r of ordered) {
    const item = r.itemId ? items.get(r.itemId) : undefined;
    if (!item) continue;
    const c = item.content;
    if (r.section === 'grammar' || r.section === 'listening') {
      const bucket = ev[r.section];
      bucket.total++;
      if (r.correct) {
        bucket.right++;
        continue;
      }
      if (bucket.misses.length >= MAX_MISSES) continue;
      const shown = r.section === 'grammar' ? `${str(c.before)}___${str(c.after)}`.trim() : str(c.question);
      const chose = 'notSure' in r.answer ? '(not sure)' : opt(c.options, r.answer.choice);
      bucket.misses.push({ item: shown, chose, correct: opt(c.options, item.answerKey?.answer) });
    } else if (r.section === 'speaking') {
      if (typeof r.answer.seconds === 'number') ev.speaking.push({ prompt: str(c.prompt), seconds: Math.round(r.answer.seconds) });
    } else if (r.section === 'writing') {
      const text = str(r.answer.text).trim().slice(0, MAX_WRITING_CHARS);
      if (text) ev.writing.push({ task: str(c.task), text });
    }
  }
  return ev;
}

/** Loads the evidence for a stored result, or null when there is none (e.g. no check yet). */
export async function loadEvidence(resultId: string | null | undefined): Promise<Evidence | null> {
  if (!resultId) return null;
  const result = await db.getRepository(AssessmentResult).findOneBy({ id: resultId });
  if (!result) return null;
  const responses = await db.getRepository(AssessmentResponse).findBy({ sessionId: result.sessionId });
  const ids = [...new Set(responses.map((r) => r.itemId).filter((id): id is string => id !== null))];
  const items = ids.length ? await db.getRepository(AssessmentItem).findBy({ id: In(ids) }) : [];
  return evidenceFrom(result, responses, new Map(items.map((i) => [i.id, i])));
}
