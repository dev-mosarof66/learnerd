import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/auth_session.dart';
import '../../state/session.dart';
import '../plan/plan_state.dart';
import 'home_api.dart';

export 'home_api.dart' show HomeData;

/// The signed-in learner's data; null when signed out. Loads again when a
/// different account signs in.
class HomeNotifier extends AsyncNotifier<HomeData?> {
  @override
  Future<HomeData?> build() async {
    if (ref.watch(accountIdProvider) == null) return null;
    final api = ref.read(homeApiProvider);
    final built = builtPlan(ref.read(planBuildProvider));
    final data = await ref.read(authSessionProvider.notifier).run((s) => api.load(s, confirmPlanId: built?.id));
    if (ref.mounted) showLearner(ref.read(onboardingProvider.notifier), ref.read(learnerProvider.notifier), data);
    return data;
  }
}

/// Fills the rest of the app (profile, settings, plan screens) from [data].
void showLearner(OnboardingNotifier onboarding, LearnerNotifier learner, HomeData data) {
  onboarding.restore(
    name: data.name,
    mode: data.mode,
    levelScore: data.levelScore,
    interests: data.interests,
    daysPerWeek: data.daysPerWeek,
    minutesPerDay: data.minutesPerDay,
    reminder: data.reminder,
  );
  learner.restore(name: data.name, mode: data.mode, level: data.levelLabel);
}

/// Errors are shown with a Retry button instead of retrying by themselves.
final homeProvider = AsyncNotifierProvider<HomeNotifier, HomeData?>(HomeNotifier.new, retry: (_, _) => null);
