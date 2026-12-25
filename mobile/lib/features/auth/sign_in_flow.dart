import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../home/home_state.dart';
import '../level_check/level_check_state.dart';
import '../plan/plan_state.dart';

/// Shows an API error at the bottom of the screen.
void showApiError(BuildContext context, ApiException e) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(e.message)));
}

/// Forgets everything about the learner who just logged out.
void clearLearner(WidgetRef ref) {
  ref
    ..invalidate(planBuildProvider)
    ..invalidate(levelCheckProvider)
    ..invalidate(onboardingProvider)
    ..invalidate(learnerProvider)
    ..invalidate(homeProvider);
}

/// After signing in: the Plus paywall, then Home.
const afterSignIn = Routes.paywall;
