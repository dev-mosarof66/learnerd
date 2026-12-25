/// Route paths. Design board names in comments.
abstract final class Routes {
  static const splash = '/'; // Main
  static const welcome = '/welcome/:page'; // Welcome/2/3
  static const name = '/name'; // Name
  static const language = '/language'; // Language
  static const levelCheck = '/level-check'; // DiagIntro
  static const checkGrammar = '/level-check/grammar'; // DiagGrammar
  static const checkListening = '/level-check/listening'; // DiagListening
  static const checkSpeaking = '/level-check/speaking'; // DiagSpeaking
  static const checkWriting = '/level-check/writing'; // DiagWriting
  static const levelResult = '/level-check/result'; // DiagResult
  static const signIn = '/sign-in'; // Login
  static const phone = '/sign-in/phone'; // Phone
  static const otp = '/sign-in/code'; // Otp
  static const interests = '/customise/interests'; // Interests
  static const schedule = '/customise/schedule'; // Schedule
  static const reminder = '/customise/reminder'; // Reminder
  static const referral = '/customise/referral'; // Referral
  static const profileReady = '/profile-ready'; // ProfileReady
  static const building = '/building'; // Building
  static const forecast = '/forecast'; // Forecast
  static const paywall = '/plus'; // Paywall
  static const planReady = '/plan-ready'; // PlanReady
  static const home = '/home'; // Home
  static const path = '/path'; // Path
  static const resources = '/resources'; // Resources
  static const progress = '/progress'; // Progress
  static const profile = '/profile'; // Profile
  static const lesson = '/lesson'; // LessonIntro
  static const lessonQuestion = '/lesson/question'; // Lesson
  static const lessonFeedback = '/lesson/feedback'; // LessonFeedback
  static const lessonComplete = '/lesson/complete'; // LessonComplete
  static const vocabulary = '/resources/vocabulary'; // Vocabulary
  static const saved = '/resources/saved'; // Saved words and phrases
  static const mistakes = '/resources/mistakes'; // Review mistakes
  static const phrases = '/resources/phrases'; // Phrases
  static const notifications = '/notifications'; // opened from the bell on Home
  static const polish = '/practice/polish'; // Polish a message
  static const situation = '/practice/situation/:id'; // Situation practice
  static const settings = '/settings'; // Settings
  static const weeklyReview = '/weekly-review'; // WeeklyReview
  static const leagues = '/leagues'; // Leagues
  static const quests = '/quests'; // Quests

  static String welcomePage(int page) => '/welcome/$page';
  static String situationPage(String id) => '/practice/situation/$id';
}
