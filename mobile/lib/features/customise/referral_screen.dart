import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../auth/flow_layout.dart';
import 'choice_widgets.dart';

const _sources = [
  'A friend or family member',
  'YouTube',
  'Facebook or Instagram',
  'TikTok',
  'Google search',
  'App Store or Play Store',
  'Somewhere else',
];

/// Board "Referral" (customise 4 of 4): how the learner found us. Skippable.
class ReferralScreen extends ConsumerWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(onboardingProvider).referral;
    void next() => isEditing(context) ? context.pop() : context.push(Routes.profileReady);

    return FlowScaffold(
      top: TopBar(
        onBack: () => goBackOr(context, Routes.reminder),
        progress: 1,
        trailing: FlowTextLink('Skip', onPressed: next, semanticLabel: 'Skip this question'),
      ),
      bottom: [
        // TODO(backend): send the referral answer with the profile.
        ChunkyButton(label: 'Continue', onPressed: picked == null ? null : next),
      ],
      children: [
        const FlowTitle(line1: 'Last one: how did', line2: 'you find us?', size: 28),
        const SizedBox(height: 26),
        Semantics(
          container: true,
          label: 'How you found us',
          child: Column(
            children: [
              for (final s in _sources) ...[
                ChoiceTile(
                  selected: s == picked,
                  semanticLabel: s,
                  height: 58,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  onTap: () => ref.read(onboardingProvider.notifier).setReferral(s),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(s, style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                      _Radio(on: s == picked),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: on ? AppColors.primaryEdge : AppColors.soft(const Color(0xFFD3E0E2)), width: 2),
    ),
    alignment: Alignment.center,
    child: on
        ? Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
          )
        : null,
  );
}
