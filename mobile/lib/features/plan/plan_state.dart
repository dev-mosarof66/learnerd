import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/services/reminders.dart';
import '../../state/auth_session.dart';
import '../../state/session.dart';
import '../level_check/level_check_state.dart';
import 'plan_api.dart';

export 'plan_api.dart' show BuiltPlan, PlanBuild, PlanBuilding, PlanDay, PlanFailed, PlanIdle, PlanReady, builtPlan;

/// Builds the first plan on the server: Sora (Gemini) writes week 1 from the
/// learner's level-check answers, interests and schedule.
class PlanBuildNotifier extends Notifier<PlanBuild> {
  @override
  PlanBuild build() => const PlanIdle();

  PlanApi get _api => ref.read(planApiProvider);

  /// Starts a build from the current answers. A build already running is
  /// left alone; a finished one is rebuilt (the answers may have changed).
  Future<void> start() async {
    if (state is PlanBuilding) return;
    final check = ref.read(levelCheckProvider).session;
    if (check == null) {
      state = const PlanFailed('Take the level check first, so Sora knows where to start.');
      return;
    }
    final o = ref.read(onboardingProvider);
    state = const PlanBuilding();
    final request = PlanRequest(
      timezone: await ref.read(remindersProvider).timezone(),
      check: check,
      name: o.name,
      interests: o.interests,
      daysPerWeek: o.daysPerWeek,
      minutesPerDay: o.minutesPerDay,
      reminder: o.reminder,
      referral: o.referral,
      language: o.language.code,
    );

    try {
      final plan = await _build(request);
      if (ref.mounted) state = PlanReady(plan);
    } on ApiException catch (e) {
      if (ref.mounted) state = PlanFailed(e.message);
    } catch (_) {
      if (ref.mounted) state = const PlanFailed('Something went wrong. Try again.');
    }
  }

  /// Shows a plan built on an earlier launch.
  void restore(BuiltPlan plan) => state = PlanReady(plan);

  /// Uses the session from an earlier try (or the signed-in account), so the
  /// claimed check stays with it.
  Future<BuiltPlan> _build(PlanRequest request) async {
    final sessions = ref.read(authSessionProvider.notifier);
    if (ref.read(authSessionProvider) == null) await sessions.startGuest(name: request.name);
    return sessions.run((s) => _api.build(s, request));
  }
}

final planBuildProvider = NotifierProvider<PlanBuildNotifier, PlanBuild>(PlanBuildNotifier.new);
