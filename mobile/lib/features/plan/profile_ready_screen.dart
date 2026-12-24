import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../auth/flow_layout.dart';
import '../customise/interests_screen.dart';
import '../level_check/level_check_state.dart';
import 'plan_summary.dart';

/// Icon for each mode on the summary.
const _modeIcon = {
  LearningMode.everyday: AppIconPaths.chat,
  LearningMode.academic: AppIconPaths.cap,
  LearningMode.professional: AppIconPaths.brief,
  LearningMode.ielts: AppIconPaths.target,
};

/// Board "ProfileReady" (Summary): everything the plan is built from in one
/// place: the level with its four skills, then each answer with an icon and
/// an Edit link. BUILD MY PLAN starts the build.
class ProfileReadyScreen extends ConsumerWidget {
  const ProfileReadyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(onboardingProvider);
    final skills = sectionScores(ref.watch(levelCheckProvider));
    final topics = interestTopics.where(o.interests.contains).toList();
    final interests = topics.isEmpty ? 'Technology, Business, Travel' : topics.join(', ');
    // Focus on the two weakest skills the learner actually did.
    final done = skills.where((s) => s.$2 != null).toList()..sort((a, b) => a.$2!.compareTo(b.$2!));
    final focus = done.take(2).map((s) => s.$1).join(' and ');

    void edit(String route) => context.push('$route?edit=1');

    return FlowScaffold(
      top: TopBar(onBack: () => goBackOr(context, Routes.referral)),
      bodyPadding: const EdgeInsets.fromLTRB(AppSpace.screenX, 0, AppSpace.screenX, 24),
      bottom: [ChunkyButton(label: 'Build my plan', onPressed: () => context.go(Routes.building))],
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Sora(mood: SoraMood.happy, width: 70, height: 94, label: 'Sora smiling'),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(header: true, child: Text("Here's your summary", style: AppText.h1.copyWith(fontSize: 26))),
                    const SizedBox(height: 4),
                    Text('Check it over, then Sora builds your plan.', style: AppText.small.copyWith(fontSize: 15)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _LevelCard(o: o, skills: skills),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              _Row(
                _modeIcon[o.modeOrDefault]!,
                o.modeOrDefault.color,
                'Mode',
                o.modeOrDefault.title,
                onEdit: () => context.push(Routes.mode),
                first: true,
              ),
              // TODO(backend): focus comes from the level-check skill breakdown.
              _Row(AppIconPaths.target, const Color(0xFFE8590C), 'Focus', focus.isEmpty ? 'All four skills' : focus),
              _Row(AppIconPaths.calendar, const Color(0xFF2563EB), 'Schedule', o.scheduleText, onEdit: () => edit(Routes.schedule)),
              _Row(AppIconPaths.bell, const Color(0xFFD97706), 'Reminder', o.reminderText, onEdit: () => edit(Routes.reminder)),
              _Row(AppIconPaths.heart, const Color(0xFFD6336C), 'Interests', interests, onEdit: () => edit(Routes.interests)),
              _Row(AppIconPaths.link, const Color(0xFF0F8C7E), 'Found us', o.referral ?? 'Skipped', onEdit: () => edit(Routes.referral)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The level, the mode and the four skill bars.
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.o, required this.skills});

  final OnboardingData o;
  final List<(String, int?, Color)> skills;

  @override
  Widget build(BuildContext context) {
    final name = o.levelName;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('YOUR LEVEL', style: AppText.eyebrow.copyWith(letterSpacing: 1.1, color: AppColors.muted)),
          const SizedBox(height: 4),
          Semantics(
            label: 'Your level: ${o.levelShort} $name, ${o.scoreOrDefault} percent',
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(o.levelShort, style: AppText.display.copyWith(fontSize: 40, height: 1.05, color: AppColors.primaryInk)),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(name, style: AppText.h2.copyWith(fontSize: 18)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('${o.scoreOrDefault}%', style: AppText.small.copyWith(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (var r = 0; r < 4; r += 2) ...[
            if (r > 0) const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _SkillBar(skills[r])),
                const SizedBox(width: 16),
                Expanded(child: _SkillBar(skills[r + 1])),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SkillBar extends StatelessWidget {
  const _SkillBar(this.skill);

  final (String, int?, Color) skill;

  @override
  Widget build(BuildContext context) {
    final (label, pct, color) = skill;
    final style = AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink);
    return Semantics(
      label: label,
      value: pct == null ? 'Skipped' : '$pct%',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: style)),
              Text(pct == null ? 'Skipped' : '$pct%', style: style.copyWith(color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 8,
            decoration: BoxDecoration(color: AppColors.soft(const Color(0xFFE3EEEF)), borderRadius: BorderRadius.circular(4)),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (pct ?? 0) / 100,
              child: Container(
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One answer: coloured icon, label over value, and Edit.
class _Row extends StatelessWidget {
  const _Row(this.icon, this.color, this.label, this.value, {this.onEdit, this.first = false});

  final String icon;
  final Color color;
  final String label;
  final String value;
  final VoidCallback? onEdit;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.soft(const Color(0xFFE8F0F1)), width: 2)),
            ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: AppColors.dark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: AppIcon(icon, size: 21, color: AppColors.readable(color), strokeWidth: 2.3),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.small.copyWith(fontSize: 13)),
                const SizedBox(height: 1),
                Text(value, style: AppText.body.copyWith(fontWeight: FontWeight.w900, height: 1.3)),
              ],
            ),
          ),
          if (onEdit != null) ...[
            const SizedBox(width: 6),
            FlowTextLink('Edit', fontSize: 13, onPressed: onEdit, semanticLabel: 'Edit ${label.toLowerCase()}'),
          ],
        ],
      ),
    );
  }
}
