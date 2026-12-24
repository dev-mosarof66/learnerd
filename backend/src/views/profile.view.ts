import type { LearnerMode, LearnerProfile, LearningPreferences } from '../models';

export const profileView = (p: LearnerProfile) => ({
  displayName: p.displayName,
  timezone: p.timezone,
  explanationLanguage: p.explanationLanguage,
  updatedAt: p.updatedAt,
});

export const preferencesView = (p: LearningPreferences) => ({
  interests: p.interests,
  learningStyles: p.learningStyles,
  daysPerWeek: p.daysPerWeek,
  minutesPerDay: p.minutesPerDay,
  reminderTime: p.reminderTime,
  remindersEnabled: p.remindersEnabled,
  referralSource: p.referralSource,
  updatedAt: p.updatedAt,
});

export const modeView = (m: LearnerMode) => ({
  mode: m.mode,
  isActive: m.isActive,
  levelScore: m.levelScore,
  levelLabel: m.levelLabel,
  assessedAt: m.assessedAt,
});

export const notificationPrefsView = (p: LearningPreferences) => ({ remindersEnabled: p.remindersEnabled, reminderTime: p.reminderTime });
