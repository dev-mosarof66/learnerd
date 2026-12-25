import type { LearnerMistake } from '../models';
import type { ResourcePick } from '../services/resource-rules';
import type { PhraseItem, ResourcesOverview, Word } from '../services/resource.service';

export function wordView(w: Word) {
  return {
    id: `word:${w.id}`,
    word: w.word,
    ipa: w.ipa,
    partOfSpeech: w.partOfSpeech,
    meaning: w.meaning,
    bangla: w.bangla,
    example: w.example,
    topic: w.topic,
    saved: w.saved,
  };
}

export function phraseView(p: PhraseItem) {
  return {
    id: `phrase:${p.id}`,
    phrase: p.phrase,
    meaning: p.meaning,
    bangla: p.bangla,
    example: p.example,
    usage: p.usage,
    kind: p.kind,
    topic: p.topic,
    saved: p.saved,
  };
}

const pickView = (p: ResourcePick) => ({ id: p.id, title: p.title, reason: p.reason, topic: p.topic, target: p.target });

export function overviewView(o: ResourcesOverview) {
  return {
    wordOfTheDay: o.wordOfTheDay && wordView(o.wordOfTheDay),
    phraseOfTheDay: o.phraseOfTheDay && phraseView(o.phraseOfTheDay),
    todayPick: o.todayPick && {
      type: o.todayPick.type,
      word: o.todayPick.word ? wordView(o.todayPick.word) : null,
      phrase: o.todayPick.phrase ? phraseView(o.todayPick.phrase) : null,
      mistake: o.todayPick.mistake ? mistakeView(o.todayPick.mistake) : null,
    },
    picks: o.picks.map(pickView),
    counts: {
      words: o.counts.words,
      daily: o.counts.daily,
      idioms: o.counts.idioms,
      verbs: o.counts.verbs,
      mistakes: o.counts.mistakes,
      saved: o.counts.saved,
    },
    topics: o.topics,
  };
}

export function mistakeView(m: LearnerMistake) {
  return { id: m.id, source: m.source, before: m.before, after: m.after, why: m.why, createdAt: m.createdAt.toISOString() };
}
