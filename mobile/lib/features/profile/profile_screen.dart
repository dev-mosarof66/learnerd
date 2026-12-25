import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/auth_session.dart';
import '../../state/session.dart';
import 'achievements_carousel.dart';
import 'minutes_chart.dart';
import 'profile_avatar.dart';
import 'skills_card.dart';
import 'streak_week_card.dart';

/// Profile tab: the learner's progress. Everything they can change is in Settings.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    return SafeArea(
      bottom: false,
      child: PhoneFrame(
        child: Column(
          children: [
            TabHeader(
              // The learner's name is in the card below.
              name: 'Profile',
              trailing: IconButton(
                tooltip: 'Settings',
                onPressed: () => context.push(Routes.settings),
                style: IconButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: AppIcon(AppIconPaths.gear, size: 24, color: AppColors.ink, strokeWidth: 2.2),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 12, bottom: 20),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                    child: _ProfileCard(learner: learner, userId: ref.watch(accountIdProvider)),
                  ),
                  const SizedBox(height: 22),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _Stat(value: '${learner.streak}', label: 'Day streak', flame: true),
                          ),
                          const _StatDivider(),
                          const Expanded(
                            child: _Stat(value: '24', label: 'Lessons'),
                          ),
                          const _StatDivider(),
                          const Expanded(
                            child: _Stat(value: '86%', label: 'Accuracy'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                    child: StreakWeekCard(streak: learner.streak),
                  ),
                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                    child: MinutesCard(),
                  ),
                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                    child: SkillsCard(),
                  ),
                  const SizedBox(height: 24),
                  AchievementsCarousel(streak: learner.streak),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                    child: RowGroup(
                      children: [
                        ListRow(icon: AppIconPaths.users, label: 'Leagues', value: 'Silver', onTap: () => context.push(Routes.leagues)),
                      ],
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

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.learner, required this.userId});

  final Learner learner;
  final String? userId;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ProfileAvatar(name: learner.name, userId: userId),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(learner.name.isEmpty ? 'Learner' : learner.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h2),
              const SizedBox(height: 2),
              Text('Level ${learner.level} · ${learner.xp} XP', style: AppText.small.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.flame = false});

  final String value;
  final String label;
  final bool flame;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$value $label',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (flame) ...[
                AppIcon(AppIconPaths.flame, size: 20, color: AppColors.flame, strokeWidth: 2, fill: AppColors.yellow),
                const SizedBox(width: 4),
              ],
              Text(value, style: AppText.h1.copyWith(fontSize: 22)),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) => Container(width: 2, height: 40, color: AppColors.divider);
}
