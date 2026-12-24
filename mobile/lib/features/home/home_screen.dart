import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../path/path_widgets.dart';

/// The "Home" tab. Shows only the learner's ACTIVE mode: level card, this
/// week, today's lesson, tomorrow's locked preview and the daily goal.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 24),
            children: [
              _Header(learner: learner),
              const SizedBox(height: 12),
              _LevelCard(learner: learner),
              const SizedBox(height: 10),
              SectionHeader('This week', linkLabel: 'Path', onLink: () => context.go(Routes.path)),
              const SizedBox(height: 4),
              const WeekStrip(),
              const SizedBox(height: 17),
              _TodayLessonCard(lesson: DemoWeek.todayLesson, onTap: () => context.push(Routes.lesson)),
              const SizedBox(height: 18),
              TomorrowCard(lesson: DemoWeek.tomorrowLesson, compact: true),
              const SizedBox(height: 16),
              const _DailyGoalCard(done: 6, goal: 15),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.learner});

  final Learner learner;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text('Hello, ${learner.name}!', style: AppText.h1.copyWith(fontSize: 24, letterSpacing: -0.3)),
                ),
                const SizedBox(height: 2),
                Text('Week ${learner.week} · Day ${learner.day} · keep it going', style: AppText.small),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            label: '${learner.streak} day streak',
            excludeSemantics: true,
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(color: AppColors.amberBg, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(AppIconPaths.flame, size: 18, color: AppColors.flame, fill: AppColors.yellow, strokeWidth: 2.2),
                  const SizedBox(width: 4),
                  Text(
                    '${learner.streak}',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.amberText, height: 1),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Semantics(
            button: true,
            label: 'Notifications, 1 new',
            excludeSemantics: true,
            child: InkWell(
              onTap: () => context.push('${Routes.reminder}?edit=1'),
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AppIcon(AppIconPaths.bell, size: 24, color: AppColors.ink, strokeWidth: 2.3),
                    Positioned(
                      top: 9,
                      right: 10,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.background, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The violet level card with Sora waving, the active mode and XP.
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.learner});

  final Learner learner;

  @override
  Widget build(BuildContext context) {
    final xp = learner.xp / learner.xpForNext;
    return Container(
      constraints: const BoxConstraints(minHeight: 124),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.violetLight, AppColors.violetDeep],
        ),
        boxShadow: [BoxShadow(color: AppColors.violetEdge, offset: const Offset(0, 6))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(right: -30, top: -40, child: _bubble(150, 0.08)),
            Positioned(right: 40, bottom: -60, child: _bubble(110, 0.06)),
            const Positioned(left: 14, bottom: 8, child: SoraWave(width: 80, height: 108)),
            Padding(
              padding: const EdgeInsets.fromLTRB(108, 18, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${learner.activeMode.short.toUpperCase()} · ${learner.level}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.eyebrow.copyWith(letterSpacing: 0.6, color: AppColors.tint300),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Semantics(
                        button: true,
                        label: 'Switch learning mode',
                        excludeSemantics: true,
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            onTap: () => context.push(Routes.learningMode),
                            borderRadius: BorderRadius.circular(10),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 32, minWidth: 44),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Center(
                                  widthFactor: 1,
                                  child: Text('SWITCH', style: AppText.eyebrow.copyWith(color: Colors.white, letterSpacing: 0.3)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Level ${learner.levelNumber}', style: AppText.h1.copyWith(fontSize: 28, height: 1, color: Colors.white)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: AppProgressBar(
                          value: xp,
                          color: AppColors.yellow,
                          track: Colors.white.withValues(alpha: 0.22),
                          label: 'XP to level ${learner.levelNumber + 1}',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${learner.xp}/${learner.xpForNext} XP',
                        style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _bubble(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );
}

/// Today's lesson: the main thing to tap on Home.
class _TodayLessonCard extends StatelessWidget {
  const _TodayLessonCard({required this.lesson, required this.onTap});

  final PlannedLesson lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      borderColor: AppColors.violet,
      edgeColor: AppColors.tint300,
      semanticLabel: "Today's lesson, ${lesson.minutes} minutes: ${lesson.title}. ${lesson.skills.map((s) => s.label).join(', ')}",
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Row(
            children: [
              IconBadge(AppIconPaths.book, size: 56, iconSize: 28, radius: 16, color: AppColors.amber, background: AppColors.amberBg),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('TODAY · ${lesson.minutes} MIN', style: AppText.eyebrow),
                    const SizedBox(height: 3),
                    Text(lesson.title, style: AppText.title),
                    const SizedBox(height: 5),
                    Wrap(spacing: 6, runSpacing: 6, children: [for (final s in lesson.skills) SkillChip(s)]),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.violet,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: AppColors.violetEdge, offset: const Offset(0, 3))],
                ),
                child: const Padding(
                  padding: EdgeInsets.only(left: 2),
                  child: AppIcon(AppIconPaths.play, size: 18, color: Colors.white, fill: Colors.white, strokeWidth: 2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({required this.done, required this.goal});

  final int done;
  final int goal;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Daily goal, $done of $goal minutes',
      excludeSemantics: true,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(child: Text('Daily goal', style: AppText.title.copyWith(fontSize: 16))),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$done',
                              style: TextStyle(color: AppColors.amber),
                            ),
                            TextSpan(text: ' / $goal min'),
                          ],
                        ),
                        style: AppText.small.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AppProgressBar(value: done / goal, color: AppColors.yellow, track: AppColors.amberBg, height: 12, label: 'Daily goal'),
                ],
              ),
            ),
            const SizedBox(width: 14),
            IconBadge(AppIconPaths.gift, size: 48, iconSize: 26, radius: 15, color: AppColors.amber, background: AppColors.amberBg),
          ],
        ),
      ),
    );
  }
}
