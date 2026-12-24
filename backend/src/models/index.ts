import { AssessmentItem } from './assessment-item.model';
import { AssessmentResponse } from './assessment-response.model';
import { AssessmentResult } from './assessment-result.model';
import { AssessmentSession } from './assessment-session.model';
import { LearnerMode } from './learner-mode.model';
import { LearnerProfile } from './learner-profile.model';
import { LearningPlan } from './learning-plan.model';
import { LearningPreferences } from './learning-preferences.model';
import { LinkedAccount } from './linked-account.model';
import { PhoneVerification } from './phone-verification.model';
import { PlanActivity } from './plan-activity.model';
import { User } from './user.model';
import { UserSession } from './user-session.model';

export * from './assessment-item.model';
export * from './assessment-response.model';
export * from './assessment-result.model';
export * from './assessment-session.model';
export * from './learner-mode.model';
export * from './learner-profile.model';
export * from './learning-plan.model';
export * from './learning-preferences.model';
export * from './linked-account.model';
export * from './phone-verification.model';
export * from './plan-activity.model';
export * from './user.model';
export * from './user-session.model';

/** Every model, for the data source. */
export const models = [
  User,
  LinkedAccount,
  UserSession,
  PhoneVerification,
  LearnerProfile,
  LearnerMode,
  LearningPreferences,
  AssessmentItem,
  AssessmentSession,
  AssessmentResponse,
  AssessmentResult,
  LearningPlan,
  PlanActivity,
];
