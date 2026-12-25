import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';
import '../plan/plan_api.dart';

// ---------------------------------------------------------------------------
// This week, from the learner's plan.
// ---------------------------------------------------------------------------

enum DayStatus { done, today, locked, test }

@immutable
class PathDay {
  const PathDay(this.number, this.status, {this.semantic});

  final int number;
  final DayStatus status;

  /// Extra words for screen readers ("progress check", "tomorrow").
  final String? semantic;
}

/// A skill tag on a lesson ("Speaking", "Writing", ...).
@immutable
class Skill {
  const Skill(this.label, this.color, this.background);

  final String label;
  final Color color;
  final Color background;

  static Skill get speaking => _of('Speaking', const Color(0xFFE8590C), const Color(0xFFFFF0E6));
  static Skill get listening => _of('Listening', const Color(0xFF2563EB), const Color(0xFFE8EFFE));
  static Skill get writing => _of('Writing', const Color(0xFF0F8C7E), const Color(0xFFE3F5F2));
  static Skill get grammar => _of('Grammar', const Color(0xFFD6336C), const Color(0xFFFDE8EF));
  static Skill get vocabulary => _of('Vocabulary', const Color(0xFF2563EB), const Color(0xFFE8EFFE));

  /// In dark, the skill colour washed over the surface instead of the pale tint.
  static Skill _of(String label, Color color, Color tint) =>
      Skill(label, color, AppColors.dark ? Color.alphaBlend(color.withValues(alpha: 0.2), AppColors.surface) : tint);

  /// The chip for the server's skill name; a neutral one for e.g. "All skills".
  static Skill named(String name) => switch (name.toLowerCase()) {
    'speaking' => speaking,
    'listening' => listening,
    'writing' => writing,
    'grammar' => grammar,
    'vocabulary' => vocabulary,
    _ => Skill(name, AppColors.muted, AppColors.divider),
  };
}

@immutable
class PlannedLesson {
  const PlannedLesson({required this.day, required this.title, required this.minutes, required this.skills});

  final int day;
  final String title;
  final int minutes;
  final List<Skill> skills;
}

/// Week 1 of a built plan. The server doesn't record finished lessons yet,
/// so the first day is always today.
@immutable
class PlanWeek {
  const PlanWeek(this.plan);

  final BuiltPlan plan;

  int get today => 1;
  int get doneCount => 0;

  List<PathDay> get days => [
    for (final (i, d) in plan.days.indexed)
      PathDay(
        i + 1,
        i == 0
            ? DayStatus.today
            : d.kind == 'weekly_test'
            ? DayStatus.test
            : DayStatus.locked,
        semantic: i == 1 && d.kind != 'weekly_test' ? 'tomorrow, locked' : null,
      ),
  ];

  PlannedLesson? _lesson(int i) {
    if (i >= plan.days.length) return null;
    final d = plan.days[i];
    return PlannedLesson(
      day: i + 1,
      title: d.title,
      minutes: d.minutes,
      skills: [if (d.skill case final s? when s.isNotEmpty) Skill.named(s)],
    );
  }

  PlannedLesson? get todayLesson => _lesson(0);
  PlannedLesson? get tomorrowLesson => _lesson(1);
}

// ---------------------------------------------------------------------------
// Week strip (Home)
// ---------------------------------------------------------------------------

/// "D1 ... D7" circles: done (green check), today (violet number), locked
/// (grey lock) and the weekly test (dashed gold trophy).
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.days});

  final List<PathDay> days;

  @override
  Widget build(BuildContext context) {
    final today = days.firstWhere((d) => d.status == DayStatus.today, orElse: () => days.first).number;
    return Semantics(
      container: true,
      label: 'This week, day $today of ${days.length}',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [for (final d in days) _DayDot(day: d)],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.day});

  final PathDay day;

  @override
  Widget build(BuildContext context) {
    final isToday = day.status == DayStatus.today;
    final label = isToday ? 'Today' : 'D${day.number}';
    final what =
        day.semantic ??
        switch (day.status) {
          DayStatus.done => 'done',
          DayStatus.today => 'today',
          DayStatus.locked => 'locked',
          DayStatus.test => 'weekly test, locked',
        };
    return Semantics(
      label: 'Day ${day.number}, $what',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _circle(),
          const SizedBox(height: 5),
          Text(
            label,
            style: AppText.small.copyWith(
              fontSize: 12,
              height: 1.3,
              fontWeight: FontWeight.w900,
              color: isToday ? AppColors.primaryInk : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _circle() {
    const size = 38.0;
    switch (day.status) {
      case DayStatus.done:
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.green,
            shape: BoxShape.circle,
            boxShadow: const [BoxShadow(color: Color(0xFF157A4F), offset: Offset(0, 3))],
          ),
          child: const AppIcon(AppIconPaths.check, size: 20, color: Colors.white, strokeWidth: 3.2),
        );
      case DayStatus.today:
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: AppColors.tint300, spreadRadius: 4),
              BoxShadow(color: AppColors.primaryEdge, offset: const Offset(0, 3)),
            ],
          ),
          child: Text(
            '${day.number}',
            style: AppText.body.copyWith(fontSize: 16, height: 1, fontWeight: FontWeight.w900, color: AppColors.onBrand),
          ),
        );
      case DayStatus.locked:
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.locked, shape: BoxShape.circle),
          child: AppIcon(AppIconPaths.lock, size: 16, color: AppColors.faint, strokeWidth: 2.5),
        );
      case DayStatus.test:
        return DashedBorderBox(
          color: AppColors.yellowEdge,
          radius: size / 2,
          dash: 4,
          gap: 3,
          child: SizedBox(
            width: size,
            height: size,
            child: DecoratedBox(
              decoration: BoxDecoration(color: AppColors.amberBg, shape: BoxShape.circle),
              child: Center(child: AppIcon(AppIconPaths.trophy, size: 18, color: AppColors.amber, strokeWidth: 2.3)),
            ),
          ),
        );
    }
  }
}

// ---------------------------------------------------------------------------
// Tomorrow card (Home: compact, Path: full)
// ---------------------------------------------------------------------------

/// The locked preview of tomorrow's lesson. It cannot be opened.
class TomorrowCard extends StatelessWidget {
  const TomorrowCard({super.key, required this.lesson, this.compact = false});

  final PlannedLesson lesson;

  /// Home uses the compact card (no chips); Path shows the full one.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final eyebrow = compact ? 'Tomorrow · Opens at midnight' : 'DAY ${lesson.day} · TOMORROW';
    return Semantics(
      container: true,
      label: 'Tomorrow, locked: ${lesson.title}',
      excludeSemantics: true,
      child: DashedBorderBox(
        color: AppColors.dark ? AppColors.tint400 : const Color(0xFFCFC6F5),
        radius: 20,
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 76 : 104),
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 10 : 12),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              IconBadge(
                AppIconPaths.lock,
                size: compact ? 44 : 52,
                iconSize: compact ? 22 : 24,
                radius: 15,
                color: AppColors.subtle,
                background: AppColors.divider,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(eyebrow, style: AppText.eyebrow.copyWith(color: AppColors.muted)),
                    const SizedBox(height: 3),
                    Text("You'll learn: ${lesson.title}", style: AppText.title.copyWith(fontSize: compact ? 15 : 17)),
                    if (!compact) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final s in lesson.skills) SkillChip(s),
                          TagChip('~${lesson.minutes} min', color: AppColors.muted, background: AppColors.divider),
                        ],
                      ),
                    ],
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

/// A coloured skill tag.
class SkillChip extends StatelessWidget {
  const SkillChip(this.skill, {super.key});

  final Skill skill;

  @override
  Widget build(BuildContext context) => TagChip(skill.label, color: skill.color, background: skill.background);
}

// ---------------------------------------------------------------------------
// Dashed rounded border
// ---------------------------------------------------------------------------

/// Draws a 2px dashed rounded border over [child] (the design's
/// `border: 2px dashed`).
class DashedBorderBox extends StatelessWidget {
  const DashedBorderBox({
    super.key,
    required this.child,
    required this.color,
    this.radius = 20,
    this.width = 2,
    this.dash = 7,
    this.gap = 5,
  });

  final Widget child;
  final Color color;
  final double radius;
  final double width;
  final double dash;
  final double gap;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _DashedRRectPainter(color: color, radius: radius, width: width, dash: dash, gap: gap),
    child: child,
  );
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.color, required this.radius, required this.width, required this.dash, required this.gap});

  final Color color;
  final double radius;
  final double width;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    final r = radius.clamp(0.0, rect.shortestSide / 2);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    for (final ui.PathMetric m in path.computeMetrics()) {
      // spread the dashes evenly round the whole outline
      final n = (m.length / (dash + gap)).floor().clamp(1, 100000);
      final step = m.length / n;
      final d = step * dash / (dash + gap);
      for (var i = 0; i < n; i++) {
        canvas.drawPath(m.extractPath(i * step, i * step + d), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) =>
      old.color != color || old.radius != radius || old.width != width || old.dash != dash || old.gap != gap;
}
