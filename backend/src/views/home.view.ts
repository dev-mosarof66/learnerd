import type { HomeRecommendations } from '../services/recommendation.service';

export function recommendationsView(r: HomeRecommendations) {
  return {
    skills: r.skills
      ? { grammar: r.skills.grammar, listening: r.skills.listening, speaking: r.skills.speaking, writing: r.skills.writing }
      : null,
    focus: r.focus,
    levelLabel: r.levelLabel,
    nextCheckInDays: r.nextCheckInDays,
    items: r.items.map((i) => ({ id: i.id, kind: i.kind, title: i.title, reason: i.reason, situation: i.situation, route: i.route })),
  };
}
