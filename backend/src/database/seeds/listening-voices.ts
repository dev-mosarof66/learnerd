/**
 * Who speaks each listening clip. Slots match .docs/listening-scripts.md.
 * `voice` is a Gemini prebuilt voice, `lang` an accent hint and `tags` short
 * audio tags. Only accent and pace tags: Gemini sometimes speaks mood tags
 * ("warm", "upbeat") aloud, and each voice already has its own character.
 */
export const voiceSlots = {
  V1: {
    voice: 'Sulafat',
    lang: 'en-GB',
    tags: ['British accent'],
    about: 'British woman, 30s, warm',
  },
  V2: {
    voice: 'Charon',
    lang: 'en-GB',
    tags: ['British accent'],
    about: 'British man, 40s, calm',
  },
  V3: {
    voice: 'Leda',
    lang: 'en-US',
    tags: ['American accent'],
    about: 'American woman, 20s, casual',
  },
  V4: {
    voice: 'Achird',
    lang: 'en-US',
    tags: ['American accent'],
    about: 'American man, 30s, friendly',
  },
  V5: {
    voice: 'Despina',
    lang: 'en-IN',
    tags: ['Indian English accent'],
    about: 'South Asian woman, 30s',
  },
  V6: {
    voice: 'Puck',
    lang: 'en-IN',
    tags: ['Indian English accent'],
    about: 'South Asian man, 30s',
  },
  V7: {
    voice: 'Laomedeia',
    lang: 'en-AU',
    tags: ['Australian accent'],
    about: 'Australian woman, 30s, upbeat',
  },
  V8: {
    voice: 'Alnilam',
    lang: 'en-GB',
    tags: ['British accent'],
    about: 'British station announcer',
  },
  V9: {
    voice: 'Algenib',
    lang: 'en-GB',
    tags: ['British accent'],
    about: 'Older British man, 60s',
  },
  V10: {
    voice: 'Kore',
    lang: 'en-US',
    tags: ['American accent'],
    about: 'American woman, 40s, professional',
  },
  V11: {
    voice: 'Umbriel',
    lang: 'en-GB',
    tags: ['Irish accent'],
    about: 'Irish man, 40s, relaxed',
  },
} as const;

export type VoiceSlot = keyof typeof voiceSlots;

/** Each slot's voice gender, so questions that say "she" or "he" about the speaker match the voice. */
export const slotGender: Record<VoiceSlot, 'female' | 'male'> = {
  V1: 'female',
  V2: 'male',
  V3: 'female',
  V4: 'male',
  V5: 'female',
  V6: 'male',
  V7: 'female',
  V8: 'male',
  V9: 'male',
  V10: 'female',
  V11: 'male',
};

export const clipVoices: Record<string, VoiceSlot> = {
  'pr-l-01': 'V6',
  'pr-l-02': 'V7',
  'pr-l-03': 'V4',
  'pr-l-04': 'V5',
  'pr-l-05': 'V2',
  'pr-l-06': 'V10',
  'pr-l-07': 'V3',
  'pr-l-08': 'V1',
  'pr-l-09': 'V11',
  'pr-l-10': 'V7',
  'pr-l-11': 'V9',
  'pr-l-12': 'V10',
  'pr-l-13': 'V5',
  'pr-l-14': 'V2',
  'pr-l-15': 'V1',
};

/** Slower for beginners (A1, A2), natural from B1 up. */
export const paceTags = (level: number): string[] => (level <= 1 ? ['slowly and clearly'] : []);
