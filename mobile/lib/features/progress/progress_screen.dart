import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';

/// Feeds tab: level and weekly review for now.
// TODO(feeds): the feed itself, once it is designed.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    return SafeArea(
      bottom: false,
      child: PhoneFrame(
        child: Column(
          children: [
            TabHeader(name: learner.name),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 12, AppSpace.screenX, 20),
                children: [
                  _LevelCard(learner: learner),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () => context.push(Routes.weeklyReview),
                      style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: AppColors.primaryInk),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'See weekly review',
                            style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                          ),
                          const SizedBox(width: 4),
                          AppIcon(AppIconPaths.chev, size: 16, color: AppColors.primaryInk, strokeWidth: 2.8),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.learner});

  final Learner learner;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Current level', style: AppText.eyebrow.copyWith(fontSize: 13, color: AppColors.muted)),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Level ${learner.levelNumber} '),
                      TextSpan(
                        text: '· ${learner.xp} / ${learner.xpForNext} XP',
                        style: AppText.body.copyWith(color: AppColors.muted, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  style: AppText.h1.copyWith(height: 1.1),
                ),
                const SizedBox(height: 8),
                AppProgressBar(
                  value: learner.xp / learner.xpForNext,
                  color: AppColors.yellow,
                  track: AppColors.amberBg,
                  label: 'XP to level ${learner.levelNumber + 1}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
