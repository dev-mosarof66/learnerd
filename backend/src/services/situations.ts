/**
 * Work situations a learner can practise, and a fixed pack for each. Gemini
 * writes packs at the learner's level; these are served when it can't.
 */
export const SITUATION_IDS = ['meeting', 'interview', 'client_email', 'presentation', 'phone_call', 'small_talk'] as const;
export type SituationId = (typeof SITUATION_IDS)[number];

export const isSituationId = (v: string): v is SituationId => (SITUATION_IDS as readonly string[]).includes(v);

export interface Phrase {
  phrase: string;
  meaning: string;
  bangla: string;
}

export interface DialogueLine {
  speaker: 'them' | 'you';
  line: string;
}

export interface SituationPack {
  intro: string;
  phrases: Phrase[];
  dialogue: DialogueLine[];
}

export interface Situation {
  id: SituationId;
  title: string;
  blurb: string;
}

export const SITUATIONS: Record<SituationId, Situation> = {
  meeting: { id: 'meeting', title: 'Meeting', blurb: 'Give updates and share ideas' },
  interview: { id: 'interview', title: 'Job interview', blurb: 'Talk about your experience with confidence' },
  client_email: { id: 'client_email', title: 'Client email', blurb: 'Write clear, polite emails to clients' },
  presentation: { id: 'presentation', title: 'Presentation', blurb: 'Present a plan and take questions' },
  phone_call: { id: 'phone_call', title: 'Phone call', blurb: 'Handle work calls and leave messages' },
  small_talk: { id: 'small_talk', title: 'Small talk', blurb: 'Chat easily with colleagues' },
};

const them = (line: string): DialogueLine => ({ speaker: 'them', line });
const you = (line: string): DialogueLine => ({ speaker: 'you', line });

export const FALLBACK_PACKS: Record<SituationId, SituationPack> = {
  meeting: {
    intro: 'Give a short, clear project update in a team meeting.',
    phrases: [
      {
        phrase: 'Let me walk you through the latest update.',
        meaning: 'I will explain the newest progress step by step.',
        bangla: 'আমি আপনাদের সর্বশেষ অগ্রগতি ধাপে ধাপে বুঝিয়ে বলছি।',
      },
      {
        phrase: "We're on track to finish by Friday.",
        meaning: 'The work is going as planned and will end on Friday.',
        bangla: 'আমরা শুক্রবারের মধ্যে শেষ করার পথে আছি।',
      },
      {
        phrase: "There's one issue I'd like to flag.",
        meaning: 'I want to point out a problem.',
        bangla: 'একটি সমস্যার কথা আমি জানাতে চাই।',
      },
      {
        phrase: 'Could you clarify what you mean by that?',
        meaning: 'Please explain that more clearly.',
        bangla: 'আপনি কী বোঝাতে চাইছেন, একটু পরিষ্কার করে বলবেন?',
      },
      {
        phrase: "I'll follow up with an email after the meeting.",
        meaning: 'I will send an email later with the details.',
        bangla: 'মিটিংয়ের পরে আমি একটি ইমেইলে বিস্তারিত পাঠাব।',
      },
    ],
    dialogue: [
      them("Let's start. Can you give us an update on the app release?"),
      you('Sure. Let me walk you through the latest update. Testing is almost done.'),
      them('Great. Are we still on schedule?'),
      you("Yes, we're on track to finish by Friday. There's one issue I'd like to flag, though."),
      them('Go ahead.'),
      you('The payment page is slow on older phones. We need one more day to fix it.'),
      them('That sounds fine. Please keep us posted.'),
      you("I will. I'll follow up with an email after the meeting."),
    ],
  },
  interview: {
    intro: 'Answer common interview questions about your experience.',
    phrases: [
      {
        phrase: 'I have three years of experience in sales.',
        meaning: 'I have worked in sales for three years.',
        bangla: 'বিক্রয় বিভাগে আমার তিন বছরের অভিজ্ঞতা আছে।',
      },
      {
        phrase: 'In my current role, I am responsible for...',
        meaning: 'In my job now, my main duties are...',
        bangla: 'আমার বর্তমান পদে আমি ... এর দায়িত্বে আছি।',
      },
      {
        phrase: 'One of my strengths is solving problems quickly.',
        meaning: 'I am good at fixing problems fast.',
        bangla: 'দ্রুত সমস্যা সমাধান করা আমার একটি শক্তির দিক।',
      },
      {
        phrase: "I'm looking for a role where I can grow.",
        meaning: 'I want a job that helps me improve and move up.',
        bangla: 'আমি এমন একটি পদ খুঁজছি যেখানে আমি নিজেকে আরও এগিয়ে নিতে পারব।',
      },
      {
        phrase: 'Could you tell me more about the team?',
        meaning: 'Please tell me about the people I would work with.',
        bangla: 'দলটি সম্পর্কে আরও একটু বলবেন কি?',
      },
    ],
    dialogue: [
      them('Thanks for coming in. Could you tell me about yourself?'),
      you('Of course. I have three years of experience in sales at a software company.'),
      them('What do you do in your current job?'),
      you('In my current role, I am responsible for twenty business clients.'),
      them('What would you say is your main strength?'),
      you('One of my strengths is solving problems quickly, especially when a client is unhappy.'),
      them('Why do you want to join us?'),
      you("I'm looking for a role where I can grow. Could you tell me more about the team?"),
    ],
  },
  client_email: {
    intro: 'Write a polite email to a client about a delay.',
    phrases: [
      { phrase: 'I hope you are doing well.', meaning: 'A friendly way to start an email.', bangla: 'আশা করি আপনি ভালো আছেন।' },
      {
        phrase: 'I am writing to let you know that...',
        meaning: 'The reason for this email is to tell you that...',
        bangla: 'আপনাকে জানানোর জন্য লিখছি যে...',
      },
      {
        phrase: 'We apologise for any inconvenience.',
        meaning: 'We are sorry for the trouble this causes.',
        bangla: 'যেকোনো অসুবিধার জন্য আমরা দুঃখিত।',
      },
      {
        phrase: 'Please let me know if you have any questions.',
        meaning: 'Contact me if anything is unclear.',
        bangla: 'কোনো প্রশ্ন থাকলে আমাকে জানাবেন।',
      },
      { phrase: 'I look forward to hearing from you.', meaning: 'I am waiting for your reply.', bangla: 'আপনার উত্তরের অপেক্ষায় রইলাম।' },
      { phrase: 'Best regards,', meaning: 'A polite way to end an email.', bangla: 'শুভেচ্ছান্তে,' },
    ],
    dialogue: [
      them('Hi, we expected the report today. Is everything okay?'),
      you('Dear Ms. Khan, I hope you are doing well.'),
      you('I am writing to let you know that the report will be ready on Monday, not today.'),
      you('We found a few errors in the data and want to fix them first. We apologise for any inconvenience.'),
      them('Thank you for telling me. Monday is fine.'),
      you('Thank you for your patience. Please let me know if you have any questions.'),
      you('I look forward to hearing from you. Best regards, Rafi'),
    ],
  },
  presentation: {
    intro: 'Present a simple plan and handle a question from the audience.',
    phrases: [
      { phrase: "Today I'd like to talk about...", meaning: 'The topic of my talk is...', bangla: 'আজ আমি ... নিয়ে কথা বলতে চাই।' },
      {
        phrase: 'Let me start with the main problem.',
        meaning: 'First, I will explain the key problem.',
        bangla: 'প্রথমে মূল সমস্যাটি দিয়ে শুরু করি।',
      },
      {
        phrase: 'As you can see on this slide...',
        meaning: 'Look at this slide to understand my point.',
        bangla: 'এই স্লাইডে আপনারা যেমন দেখতে পাচ্ছেন...',
      },
      { phrase: 'To sum up, ...', meaning: 'To give a short summary at the end...', bangla: 'সংক্ষেপে বলতে গেলে, ...' },
      { phrase: "That's a good question.", meaning: 'A polite way to start answering a question.', bangla: 'এটি একটি ভালো প্রশ্ন।' },
    ],
    dialogue: [
      you("Good morning, everyone. Today I'd like to talk about our new delivery plan."),
      you('Let me start with the main problem. Many orders arrive late.'),
      you('As you can see on this slide, most delays happen on weekends.'),
      you('To sum up, we suggest adding two weekend drivers.'),
      them('How much will this cost?'),
      you("That's a good question. It will cost about five percent more each month."),
      them('And how soon can we start?'),
      you('We can start next month if the team agrees today.'),
    ],
  },
  phone_call: {
    intro: 'Make a work call, ask for someone and leave a message.',
    phrases: [
      {
        phrase: 'Hello, this is Rafi calling from BrightTech.',
        meaning: 'I am Rafi, and I work at BrightTech.',
        bangla: 'হ্যালো, আমি ব্রাইটটেক থেকে রাফি বলছি।',
      },
      {
        phrase: 'Could I speak to Mr. Ahmed, please?',
        meaning: 'I want to talk to Mr. Ahmed.',
        bangla: 'আমি কি জনাব আহমেদের সাথে কথা বলতে পারি?',
      },
      { phrase: 'Could I leave a message?', meaning: 'Can you pass my words to him later?', bangla: 'আমি কি একটি বার্তা রেখে যেতে পারি?' },
      {
        phrase: 'Sorry, could you repeat that, please?',
        meaning: 'I did not hear you. Please say it again.',
        bangla: 'দুঃখিত, আবার একটু বলবেন কি?',
      },
      {
        phrase: 'Could you ask him to call me back?',
        meaning: 'Please tell him to return my call.',
        bangla: 'তাকে কি আমাকে ফোন করতে বলবেন?',
      },
    ],
    dialogue: [
      them('Good afternoon, Delta Systems. How can I help you?'),
      you('Hello, this is Rafi calling from BrightTech. Could I speak to Mr. Ahmed, please?'),
      them("I'm sorry, he's in a meeting right now."),
      you('I see. Could I leave a message?'),
      them('Of course. Go ahead.'),
      you('Could you ask him to call me back about the contract? My number is 01712 345678.'),
      them('Sorry, could you repeat the number?'),
      you('Sure. It is 01712 345678. Thank you very much.'),
    ],
  },
  small_talk: {
    intro: 'Have a friendly chat with a colleague before work starts.',
    phrases: [
      { phrase: 'How was your weekend?', meaning: 'A friendly question about their days off.', bangla: 'আপনার সপ্তাহান্ত কেমন কাটল?' },
      { phrase: 'Did you do anything fun?', meaning: 'Did you enjoy any activity?', bangla: 'মজার কিছু করেছেন কি?' },
      { phrase: 'That sounds great!', meaning: 'I like what you said.', bangla: 'শুনে খুব ভালো লাগল!' },
      { phrase: 'How are things in your team?', meaning: 'How is work going for your group?', bangla: 'আপনার দলে সব কেমন চলছে?' },
      { phrase: 'Let’s grab a coffee sometime.', meaning: 'We should have coffee together one day.', bangla: 'চলুন একদিন একসাথে কফি খাই।' },
    ],
    dialogue: [
      them('Morning! How was your weekend?'),
      you('It was nice, thanks. I visited my family in Sylhet. How about you?'),
      them('I watched the cricket match with some friends.'),
      you('That sounds great! Did your team win?'),
      them('Yes, finally! How are things in your team?'),
      you("Busy, but good. We're launching a new product next week."),
      them('Good luck with that!'),
      you('Thanks! Let’s grab a coffee sometime.'),
    ],
  },
};

/** Level bands packs are written at. Anything unknown is treated as B1. */
export const LEVEL_BANDS = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'] as const;
export const DEFAULT_BAND = 'B1';
export const levelBand = (label: string | null | undefined): string =>
  label && (LEVEL_BANDS as readonly string[]).includes(label) ? label : DEFAULT_BAND;
