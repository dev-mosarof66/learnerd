import 'package:learnerd/core/api/api_client.dart';
import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/plan/plan_api.dart';

/// A stand-in for the plan service in tests and screenshots: a fixed,
/// Gemini-style week 1. It records the requests and can fail on demand.
class FakePlanApi implements PlanApi {
  final requests = <PlanRequest>[];
  final sessions = <AuthSession>[];

  /// Errors to throw from the next builds, in order.
  final failures = <ApiException>[];

  static const plan = BuiltPlan(
    id: 'fake-plan',
    title: 'Past forms and polite emails',
    summary: "Hi Sam! This week we'll fix past forms and make your work emails clearer.",
    byAi: true,
    forecast: null,
    days: [
      PlanDay(
        dayIndex: 0,
        kind: 'lesson',
        title: 'Past simple for status updates',
        skill: 'Grammar',
        minutes: 15,
        description: 'You wrote "I go yesterday": we\'ll fix past forms.',
      ),
      PlanDay(
        dayIndex: 1,
        kind: 'lesson',
        title: 'Polite emails that get replies',
        skill: 'Writing',
        minutes: 15,
        description: 'Openings and closings for your manager.',
      ),
      PlanDay(dayIndex: 2, kind: 'check_in', title: 'Quick check-in', minutes: 3),
      PlanDay(
        dayIndex: 3,
        kind: 'lesson',
        title: 'Catching times in voicemails',
        skill: 'Listening',
        minutes: 15,
        description: 'You missed the meeting time in the check.',
      ),
      PlanDay(dayIndex: 4, kind: 'weekly_test', title: 'Week 1 test', skill: 'All skills', minutes: 15),
    ],
  );

  @override
  Future<BuiltPlan> build(AuthSession session, PlanRequest request) async {
    sessions.add(session);
    requests.add(request);
    if (failures.isNotEmpty) throw failures.removeAt(0);
    return plan;
  }
}
