import { In } from 'typeorm';
import { db } from '../database/data-source';
import { AssessmentResult, LearningPlan } from '../models';
import { daysUntilRecheck, focusSkill, recommend, type Recommendation, type Skill, type Skills } from './recommendation-rules';
import { getPreferences } from './profile.service';

export interface HomeRecommendations {
  skills: Skills | null;
  focus: Skill | null;
  levelLabel: string | null;
  nextCheckInDays: number | null;
  items: Recommendation[];
}

/** The learner's newest level-check result (Professional is the only mode). */
export async function latestResult(userId: string): Promise<AssessmentResult | null> {
  return db.getRepository(AssessmentResult).findOne({ where: { userId, mode: 'professional' }, order: { createdAt: 'DESC' } });
}

/** Loads the learner's context and runs the rules. */
export async function homeRecommendations(userId: string): Promise<HomeRecommendations> {
  const [result, prefs, plans] = await Promise.all([
    latestResult(userId),
    getPreferences(userId),
    db.getRepository(LearningPlan).count({ where: { userId, mode: 'professional', status: In(['building', 'ready', 'active']) } }),
  ]);
  const skills: Skills | null = result
    ? { grammar: result.grammar, listening: result.listening, speaking: result.speaking, writing: result.writing }
    : null;
  const focus = focusSkill(skills);
  const nextCheckInDays = daysUntilRecheck(result?.createdAt ?? null);
  return {
    skills,
    focus,
    levelLabel: result?.levelLabel ?? null,
    nextCheckInDays,
    items: recommend({ skills, focus, nextCheckInDays, hasPlan: plans > 0, interests: prefs.interests }),
  };
}
