import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'path_widgets.dart';

/// The "Path" tab: this week's adaptive plan. Only today and tomorrow are
/// shown in full; later days are planned after tomorrow.
class PathScreen extends ConsumerWidget {
  const PathScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    final today = DemoWeek.todayLesson;
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 12, AppSpace.screenX, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(header: true, child: Text('Learning path', style: AppText.h1)),
                          const SizedBox(height: 2),
                          Text('${learner.activeMode.short} · ${learner.level} · Week ${learner.week}', style: AppText.small),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 1),
                      child: Text(
                        '${DemoWeek.today} / ${DemoWeek.days.length} days',
                        style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 18, AppSpace.screenX, 14),
                child: AppProgressBar(value: DemoWeek.doneCount / DemoWeek.days.length, label: 'Week ${learner.week} progress'),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 24),
                  children: [
                    _DayRow(
                      eyebrow: 'DAY 3 · CHECK',
                      title: 'Progress check',
                      sub: 'Grammar moved up to B1+',
                      semantic: 'Day 3, progress check, done. Grammar moved up to B1+',
                      leading: _Circle(
                        color: AppColors.green,
                        child: const AppIcon(AppIconPaths.check, size: 20, color: Colors.white, strokeWidth: 3.2),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _TodayCard(lesson: today, onStart: () => context.push(Routes.lesson)),
                    const SizedBox(height: 10),
                    TomorrowCard(lesson: DemoWeek.tomorrowLesson),
                    const SizedBox(height: 10),
                    _DayRow(
                      eyebrow: 'DAY 6 · LEARN DAY',
                      title: 'Planned after tomorrow',
                      titleColor: AppColors.subtle,
                      sub: 'Unlocks after Day 5',
                      semantic: 'Day 6, locked. Planned after tomorrow. Unlocks after Day 5',
                      leading: _Circle(
                        color: AppColors.locked,
                        child: AppIcon(AppIconPaths.lock, size: 18, color: AppColors.faint, strokeWidth: 2.5),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _DayRow(
                      eyebrow: 'DAY 7 · WEEKLY TEST',
                      title: "Sets next week's levels",
                      sub: 'About 20 min · all skills',
                      semantic: "Day 7, weekly test, locked. Sets next week's levels. About 20 minutes, all skills",
                      leading: _Circle(
                        color: AppColors.amberBg,
                        child: AppIcon(AppIconPaths.trophy, size: 20, color: AppColors.amber, strokeWidth: 2.3),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const FootNote('Only tomorrow is shown. Later days adapt to how you do, so we reveal them one day at a time.'),
                    const SizedBox(height: 10),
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
                  Text(eyebrow, style: AppText.eyebrow.copyWith(color: AppColors.muted, letterSpacing: 0.6)),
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
        boxShadow: [BoxShadow(color: AppColors.tint300, offset: const Offset(0, 4))],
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
                      Text('DAY ${lesson.day} · TODAY · ${lesson.minutes} MIN', style: AppText.eyebrow.copyWith(letterSpacing: 0.6)),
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
