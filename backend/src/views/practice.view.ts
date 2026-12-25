import type { Polished } from '../services/practice-ai';
import type { Situation, SituationPack } from '../services/situations';

export const situationView = (s: Situation) => ({ id: s.id, title: s.title, blurb: s.blurb });

export const situationPackView = (s: Situation & SituationPack) => ({
  id: s.id,
  title: s.title,
  intro: s.intro,
  phrases: s.phrases.map((p) => ({ phrase: p.phrase, meaning: p.meaning, bangla: p.bangla })),
  dialogue: s.dialogue.map((d) => ({ speaker: d.speaker, line: d.line })),
});

export const polishView = (p: Polished) => ({
  polished: p.polished,
  changes: p.changes.map((c) => ({ before: c.before, after: c.after, why: c.why })),
});
