import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';

/// "8:00 PM" for a reminder time, or "Off".
String formatReminder(TimeOfDay? t) {
  if (t == null) return 'Off';
  final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
}

/// Profile tab (design board "Profile").
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    final reminder = ref.watch(onboardingProvider.select((o) => o.reminder));
    final mode = learner.activeMode;
    return SafeArea(
      bottom: false,
      child: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 6, AppSpace.screenX, 20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(header: true, child: Text('Profile', style: AppText.h1)),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () => context.push(Routes.settings),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: AppIcon(AppIconPaths.gear, size: 24, color: AppColors.ink, strokeWidth: 2.2),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _Avatar(initial: learner.name.isEmpty ? '?' : learner.name.characters.first.toUpperCase()),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(learner.name, style: AppText.h1.copyWith(fontSize: 24)),
                      const SizedBox(height: 4),
                      Text(
                        'Level ${learner.levelNumber} · ${learner.xp} XP · joined Dec 2026',
                        style: AppText.small.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      TagChip('${mode.short} · ${learner.level}', color: mode.color, background: mode.tint),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            AppCard(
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
            const SizedBox(height: 16),
            RowGroup(
              children: [
                ListRow(
                  icon: AppIconPaths.plan,
                  label: 'My learning plan',
                  value: 'Week ${learner.week}',
                  onTap: () => context.push(Routes.planReady),
                ),
                ListRow(
                  icon: AppIconPaths.target,
                  label: 'Learning mode',
                  value: mode.short,
                  onTap: () => context.push(Routes.learningMode),
                ),
                ListRow(icon: AppIconPaths.trophy, label: 'Achievements', value: '3 / 6', onTap: () => context.push(Routes.achievements)),
                ListRow(icon: AppIconPaths.users, label: 'Leagues', value: 'Silver', onTap: () => context.push(Routes.leagues)),
              ],
            ),
            const SizedBox(height: 12),
            RowGroup(
              children: [
                ListRow(
                  icon: AppIconPaths.bell,
                  label: 'Reminders',
                  value: formatReminder(reminder),
                  onTap: () => context.push('${Routes.reminder}?edit=1'),
                ),
                ListRow(icon: AppIconPaths.gear, label: 'Settings', onTap: () => context.push(Routes.settings)),
                // TODO(help): a help & support screen; Settings for now, as in the design.
                ListRow(icon: AppIconPaths.help, label: 'Help & support', onTap: () => context.push(Routes.settings)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 88,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 84,
            height: 84,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryLight, AppColors.primaryDeep],
              ),
              boxShadow: [BoxShadow(color: AppColors.primaryEdge, offset: const Offset(0, 4))],
            ),
            child: Text(initial, style: AppText.h1.copyWith(fontSize: 36, color: AppColors.onBrand)),
          ),
          Positioned(
            right: -6,
            bottom: -2,
            child: Semantics(
              label: 'Edit photo',
              button: true,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => context.push(Routes.settings),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.yellow,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.background, width: 3),
                    ),
                    child: AppIcon(AppIconPaths.edit, size: 15, color: AppColors.ink, strokeWidth: 2.6),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
