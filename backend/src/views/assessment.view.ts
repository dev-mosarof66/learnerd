import type { AssessmentItem, AssessmentResult, AssessmentSession } from '../models';
import { BLUEPRINT } from '../services/assessment-engine';
import { listeningAudioUrl } from '../services/audio.service';
import type { NextItem } from '../services/assessment.service';
import { clamp, levelLabel, MODE_OFFSET, MODES } from '../utils/levels';

/** What the learner sees of an item: never the answer key. */
/** A question as the app sees it. Listening items carry their recorded clip when there is one. */
export const itemView = (i: AssessmentItem) => {
  const audioUrl = i.section === 'listening' ? listeningAudioUrl(i.code) : undefined;
  return { id: i.id, ...i.content, ...(audioUrl ? { audioUrl } : {}) };
};

export const nextItemView = (n: NextItem) =>
  'done' in n ? n : { section: n.section, index: n.index, total: n.total, item: itemView(n.item) };

export const sessionView = (s: AssessmentSession) => ({
  id: s.id,
  mode: s.mode,
  status: s.status,
  section: s.section,
  index: s.sectionIndex,
  total: s.section ? BLUEPRINT[s.section] : null,
  speakingSkipped: s.speakingSkipped,
  startedAt: s.startedAt,
  completedAt: s.completedAt,
});

/** The start response: the token is shown once and is the only way back into a public check. */
export const startedView = (s: AssessmentSession, token: string | null) => ({ ...sessionView(s), token });

export const resultView = (r: AssessmentResult) => ({
  sessionId: r.sessionId,
  mode: r.mode,
  sections: { grammar: r.grammar, listening: r.listening, speaking: r.speaking, writing: r.writing },
  overall: r.overall,
  levelLabel: r.levelLabel,
  range: { low: r.rangeLow, high: r.rangeHigh },
  // Rough guesses for the other modes until each is checked on its own.
  estimates: MODES.filter((m) => m !== r.mode).map((m) => {
    const score = clamp(r.overall - MODE_OFFSET[r.mode] + MODE_OFFSET[m], 0, 100);
    return { mode: m, score, levelLabel: levelLabel(m, score) };
  }),
  createdAt: r.createdAt,
});
