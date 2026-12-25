import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../home/home_state.dart';
import 'path_widgets.dart';

/// The "Path" tab: this week's adaptive plan. Only today and tomorrow are
/// shown in full; later days are planned after tomorrow.
class PathScreen extends ConsumerWidget {
  const PathScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    final plan = ref.watch(homeProvider).value?.plan;
    if (plan == null || plan.days.isEmpty) {
      return SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: Column(
            children: [
              TabHeader(name: learner.name),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.screenX),
                    child: Text('Your path shows up here once you have a plan.', textAlign: TextAlign.center, style: AppText.body),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final week = PlanWeek(plan);
    final days = week.days;
    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TabHeader(name: learner.name),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 0),
                child: Row(
                  children: [
                    Expanded(child: Text('${learner.activeMode.short} · ${learner.level} · Week ${learner.week}', style: AppText.small)),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 1),
                      child: Text(
                        '${week.today} / ${days.length} days',
                        style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 14),
                child: AppProgressBar(value: week.doneCount / days.length, label: 'Week ${learner.week} progress'),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 24),
                  children: [
                    _TodayCard(lesson: week.todayLesson!, onStart: () => context.push(Routes.lesson)),
                    const SizedBox(height: 10),
                    for (final d in days.skip(1)) ...[
                      if (d.status == DayStatus.test)
                        _DayRow(
                          eyebrow: 'Day ${d.number} · Weekly test',
                          title: "Sets next week's levels",
                          sub: 'About ${plan.days[d.number - 1].minutes} min · all skills',
                          semantic: "Day ${d.number}, weekly test, locked. Sets next week's levels",
                          leading: _Circle(
                            color: AppColors.amberBg,
                            child: AppIcon(AppIconPaths.trophy, size: 20, color: AppColors.amber, strokeWidth: 2.3),
                          ),
                        )
                      else if (d.number == 2)
                        TomorrowCard(lesson: week.tomorrowLesson!)
                      else
                        _DayRow(
                          eyebrow: 'Day ${d.number} · Learn day',
                          title: 'Planned after tomorrow',
                          titleColor: AppColors.subtle,
                          sub: 'Unlocks after Day ${d.number - 1}',
                          semantic: 'Day ${d.number}, locked. Unlocks after Day ${d.number - 1}',
                          leading: _Circle(
                            color: AppColors.locked,
                            child: AppIcon(AppIconPaths.lock, size: 18, color: AppColors.faint, strokeWidth: 2.5),
                          ),
                        ),
                      const SizedBox(height: 10),
                    ],
                    const FootNote('Only tomorrow is shown. Later days adapt to how you do, so we reveal them one day at a time.'),
                    const SizedBox(height: 10),
                    if (learner.week > 1)
                      Center(
                        child: TextButton(
                          onPressed: () => context.push(Routes.weeklyReview),
                          style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: AppColors.primaryInk),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'SEE WEEK ${learner.week - 1} REVIEW',
                                style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk, letterSpacing: 0.3),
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
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: child,
  );
}

/// A compact day row (done, planned or the weekly test).
class _DayRow extends StatelessWidget {
  _DayRow({required this.eyebrow, required this.title, required this.sub, required this.leading, required this.semantic, Color? titleColor})
    : titleColor = titleColor ?? AppColors.ink;

  final String eyebrow;
  final String title;
  final String sub;
  final Widget leading;
  final String semantic;
  final Color titleColor;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: semantic,
    excludeSemantics: true,
    child: AppCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(eyebrow, style: AppText.eyebrow.copyWith(color: AppColors.muted)),
                  const SizedBox(height: 1),
                  Text(title, style: AppText.title.copyWith(fontSize: 15, color: titleColor)),
                  const SizedBox(height: 1),
                  Text(sub, style: AppText.small.copyWith(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Today's lesson card with the START button.
class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.lesson, required this.onStart});

  final PlannedLesson lesson;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primaryEdge, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: 'Day ${lesson.day}, today, ${lesson.minutes} minutes: ${lesson.title}',
            excludeSemantics: true,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: AppColors.tint200, spreadRadius: 4)],
                  ),
                  child: Text(
                    '${lesson.day}',
                    style: AppText.body.copyWith(fontSize: 16, height: 1, fontWeight: FontWeight.w900, color: AppColors.onBrand),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DAY ${lesson.day} · TODAY · ${lesson.minutes} MIN', style: AppText.eyebrow.copyWith()),
                      const SizedBox(height: 1),
                      Text(lesson.title, style: AppText.title),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Wrap(spacing: 8, runSpacing: 6, children: [for (final s in lesson.skills) SkillChip(s)])),
              const SizedBox(width: 8),
              ChunkyButton(label: 'Start', onPressed: onStart, height: 44, expand: false, fontSize: 15),
            ],
          ),
        ],
      ),
    );
  }
}
