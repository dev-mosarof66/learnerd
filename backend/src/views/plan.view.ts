import type { LearningPlan, PlanActivity } from '../models';

export const planView = (p: LearningPlan) => ({
  id: p.id,
  mode: p.mode,
  version: p.version,
  status: p.status,
  title: p.title,
  summary: p.summary,
  source: p.source,
  inputs: p.inputs,
  forecast: p.forecast,
  confirmedAt: p.confirmedAt,
  createdAt: p.createdAt,
  updatedAt: p.updatedAt,
});

export const activityView = (a: PlanActivity) => ({
  id: a.id,
  dayIndex: a.dayIndex,
  kind: a.kind,
  title: a.title,
  skill: a.skill,
  minutes: a.minutes,
  description: a.description,
});
