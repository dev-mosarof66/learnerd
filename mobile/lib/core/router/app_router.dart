import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/otp_screen.dart';
import '../../features/auth/phone_screen.dart';
import '../../features/auth/sign_in_screen.dart';
import '../../features/customise/interests_screen.dart';
import '../../features/customise/referral_screen.dart';
import '../../features/customise/reminder_screen.dart';
import '../../features/customise/schedule_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/lesson/lesson_complete_screen.dart';
import '../../features/lesson/lesson_feedback_screen.dart';
import '../../features/lesson/lesson_intro_screen.dart';
import '../../features/lesson/lesson_question_screen.dart';
import '../../features/level_check/grammar_check_screen.dart';
import '../../features/level_check/level_check_intro_screen.dart';
import '../../features/level_check/level_result_screen.dart';
import '../../features/level_check/listening_check_screen.dart';
import '../../features/level_check/speaking_check_screen.dart';
import '../../features/level_check/writing_check_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/path/path_screen.dart';
import '../../features/plan/building_plan_screen.dart';
import '../../features/plan/forecast_screen.dart';
import '../../features/plan/paywall_screen.dart';
import '../../features/practice/polish_screen.dart';
import '../../features/practice/practice_api.dart';
import '../../features/practice/situation_screen.dart';
import '../../features/plan/plan_ready_screen.dart';
import '../../features/plan/profile_ready_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/settings_screen.dart';
import '../../features/progress/progress_screen.dart';
import '../../features/progress/weekly_review_screen.dart';
import '../../features/resources/mistakes_screen.dart';
import '../../features/resources/phrases_screen.dart';
import '../../features/resources/saved_screen.dart';
import '../../features/resources/resources_screen.dart';
import '../../features/resources/vocabulary_screen.dart';
import '../../features/social/leagues_screen.dart';
import '../../features/social/quests_screen.dart';
import '../../features/welcome/language_screen.dart';
import '../../features/welcome/name_screen.dart';
import '../../features/welcome/splash_screen.dart';
import '../../features/welcome/welcome_screen.dart';
import 'main_shell.dart';
import 'routes.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// All app routes. The five tabs live in a [StatefulShellRoute] so each tab
/// keeps its own state; everything else opens full screen above the tabs.
final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: Routes.splash,
  routes: [
    GoRoute(path: Routes.splash, builder: (c, s) => const SplashScreen()),
    GoRoute(
      path: Routes.welcome,
      builder: (c, s) => WelcomeScreen(page: int.tryParse(s.pathParameters['page'] ?? '') ?? 1),
    ),
    GoRoute(path: Routes.name, builder: (c, s) => const NameScreen()),
    GoRoute(
      path: Routes.language,
      builder: (c, s) => LanguageScreen(editing: s.uri.queryParameters['edit'] == '1'),
    ),
    GoRoute(path: Routes.levelCheck, builder: (c, s) => const LevelCheckIntroScreen()),
    GoRoute(path: Routes.checkGrammar, builder: (c, s) => const GrammarCheckScreen()),
    GoRoute(path: Routes.checkListening, builder: (c, s) => const ListeningCheckScreen()),
    GoRoute(path: Routes.checkSpeaking, builder: (c, s) => const SpeakingCheckScreen()),
    GoRoute(path: Routes.checkWriting, builder: (c, s) => const WritingCheckScreen()),
    GoRoute(path: Routes.levelResult, builder: (c, s) => const LevelResultScreen()),
    GoRoute(path: Routes.signIn, builder: (c, s) => const SignInScreen()),
    GoRoute(path: Routes.phone, builder: (c, s) => const PhoneScreen()),
    GoRoute(path: Routes.otp, builder: (c, s) => const OtpScreen()),
    GoRoute(path: Routes.interests, builder: (c, s) => const InterestsScreen()),
    GoRoute(path: Routes.schedule, builder: (c, s) => const ScheduleScreen()),
    GoRoute(path: Routes.reminder, builder: (c, s) => const ReminderScreen()),
    GoRoute(path: Routes.referral, builder: (c, s) => const ReferralScreen()),
    GoRoute(path: Routes.profileReady, builder: (c, s) => const ProfileReadyScreen()),
    GoRoute(path: Routes.building, builder: (c, s) => const BuildingPlanScreen()),
    GoRoute(path: Routes.forecast, builder: (c, s) => const ForecastScreen()),
    GoRoute(path: Routes.paywall, builder: (c, s) => const PaywallScreen()),
    GoRoute(path: Routes.planReady, builder: (c, s) => const PlanReadyScreen()),
    GoRoute(path: Routes.lesson, builder: (c, s) => const LessonIntroScreen()),
    GoRoute(path: Routes.lessonQuestion, builder: (c, s) => const LessonQuestionScreen()),
    GoRoute(path: Routes.lessonFeedback, builder: (c, s) => const LessonFeedbackScreen()),
    GoRoute(path: Routes.lessonComplete, builder: (c, s) => const LessonCompleteScreen()),
    GoRoute(path: Routes.vocabulary, builder: (c, s) => const VocabularyScreen()),
    GoRoute(path: Routes.saved, builder: (c, s) => const SavedScreen()),
    GoRoute(path: Routes.mistakes, builder: (c, s) => const MistakesScreen()),
    GoRoute(path: Routes.phrases, builder: (c, s) => const PhrasesScreen()),
    GoRoute(path: Routes.notifications, builder: (c, s) => const NotificationsScreen()),
    GoRoute(path: Routes.polish, builder: (c, s) => const PolishScreen()),
    GoRoute(
      path: Routes.situation,
      builder: (c, s) => SituationScreen(situation: Situation.fromId(s.pathParameters['id']) ?? Situation.meeting),
    ),
    GoRoute(path: Routes.settings, builder: (c, s) => const SettingsScreen()),
    GoRoute(path: Routes.weeklyReview, builder: (c, s) => const WeeklyReviewScreen()),
    GoRoute(path: Routes.leagues, builder: (c, s) => const LeaguesScreen()),
    GoRoute(path: Routes.quests, builder: (c, s) => const QuestsScreen()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => MainShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.home,
              pageBuilder: (c, s) => const NoTransitionPage(child: HomeScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.path,
              pageBuilder: (c, s) => const NoTransitionPage(child: PathScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.resources,
              pageBuilder: (c, s) => const NoTransitionPage(child: ResourcesScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.progress,
              pageBuilder: (c, s) => const NoTransitionPage(child: ProgressScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.profile,
              pageBuilder: (c, s) => const NoTransitionPage(child: ProfileScreen()),
            ),
          ],
        ),
      ],
    ),
  ],
);
