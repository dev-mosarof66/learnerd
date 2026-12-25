/** Languages a learner can come from (their own language). Which are open is set by AVAILABLE_LANGUAGES. */
export const LANGUAGES = ['bn', 'en'] as const;
export type Language = (typeof LANGUAGES)[number];
