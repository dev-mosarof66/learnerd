import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/auth_session.dart';
import '../../state/session.dart';
import '../auth/flow_layout.dart';
import '../home/home_state.dart';
import 'plan_state.dart';
import 'plan_summary.dart';

/// Weeks shown on the forecast.
const forecastWeeks = 12;

/// Rough level score (0..100) for each week 0..[forecastWeeks] if the
/// learner sticks to their schedule. A heuristic for motivation, not a
/// prediction: gains grow with practice time (square root, so doubling
/// the time doesn't double the gain) and slow down near the top.
// The server sends the same forecast with a built plan; this is the fallback.
List<double> forecastScores({required int start, required int daysPerWeek, required int minutesPerDay}) {
  final weeklyMinutes = daysPerWeek * minutesPerDay;
  final pace = 3.0 * math.sqrt(weeklyMinutes / 75);
  final scores = <double>[start.toDouble()];
  for (var w = 1; w <= forecastWeeks; w++) {
    final s = scores.last;
    scores.add(math.min(95, s + pace * (1 - s / 105)));
  }
  return scores;
}

/// The same 12 weeks without practice: a slow slide as skills go unused.
List<double> idleScores(int start) => [for (var w = 0; w <= forecastWeeks; w++) math.max(0, start - 0.15 * w)];

/// First week the forecast reaches a new level, or null if it stays put.
int? levelUpWeek(List<double> scores, String Function(double) level) {
  for (var w = 1; w < scores.length; w++) {
    if (level(scores[w]) != level(scores.first)) return w;
  }
  return null;
}

/// Three outcomes of the plan: (before, highlighted, after, detail).
const forecastBenefits = <(String, String, String, String)>[
  ('You\'ll ', 'speak up', ' in meetings', 'Share ideas clearly, even when it\'s fast'),
  ('Your ', 'emails', ' get replies', 'Polite, clear and to the point'),
  ('Interviews without the ', 'nerves', '', 'Answer common questions with confidence'),
];

/// Board "Forecast": after the plan is built, where the learner could be in
/// 12 weeks with practice, next to where they'd be without it, plus three
/// outcomes. "Save my plan" leads to sign-in, or straight to Home when already signed in.
class ForecastScreen extends ConsumerWidget {
  const ForecastScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(onboardingProvider);
    final signedIn = ref.watch(accountIdProvider) != null;
    final mode = o.modeOrDefault;
    final plan = builtPlan(ref.watch(planBuildProvider));
    // The server's forecast when the plan was built there.
    final served = plan?.forecast;
    final fromServer =
        served != null && served.withPractice.length == forecastWeeks + 1 && served.withoutPractice.length == forecastWeeks + 1;
    final scores = fromServer
        ? served.withPractice
        : forecastScores(start: o.scoreOrDefault, daysPerWeek: o.daysPerWeek, minutesPerDay: o.minutesPerDay);
    final idle = fromServer ? served.withoutPractice : idleScores(o.scoreOrDefault);
    String level(double s) => levelLabel(mode, s.round());
    final now = level(scores.first);
    final then = level(scores.last);
    final upWeek = levelUpWeek(scores, level);

    return FlowScaffold(
      bodyPadding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 24),
      bottom: [
        ChunkyButton(
          label: signedIn ? 'Start my plan' : 'Save my plan',
          onPressed: () {
            if (signedIn) {
              ref.invalidate(homeProvider);
              context.go(Routes.home);
              return;
            }
            ref.read(onboardingProvider.notifier).markPlanBuilt();
            context.push(Routes.signIn);
          },
        ),
      ],
      children: [
        Semantics(
          header: true,
          child: Text('Give yourself 12 weeks', textAlign: TextAlign.center, style: AppText.h1.copyWith(fontSize: 28)),
        ),
        const SizedBox(height: 6),
        Text(
          now == then ? 'Practising ${o.scheduleText}' : 'From $now to $then, practising ${o.scheduleText}',
          textAlign: TextAlign.center,
          style: AppText.small.copyWith(fontSize: 15),
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.fromLTRB(10, 14, 14, 10),
          child: Semantics(
            label:
                'Forecast with LearNerd: $now today, about ${level(scores[6])} by week 6 and $then by week 12. '
                'Without practice you would stay around ${level(idle.last)}.',
            excludeSemantics: true,
            child: SizedBox(
              height: 230,
              child: CustomPaint(
                size: Size.infinite,
                painter: _ForecastChart(
                  scores: scores,
                  idle: idle,
                  level: level,
                  upWeek: upWeek,
                  line: AppColors.primaryInk,
                  idleLine: AppColors.faint,
                  milestone: const Color(0xFF15804F),
                  grid: AppColors.border,
                  text: AppColors.muted,
                  surface: AppColors.surface,
                ),
              ),
            ),
          ),
        ),
        if (plan?.summary case final note?) ...[const SizedBox(height: 14), _SoraNote(title: plan!.title, note: note)],
        const SizedBox(height: 14),
        for (final b in forecastBenefits) ...[_Benefit(b), const SizedBox(height: 10)],
        const SizedBox(height: 4),
        Text(
          'An estimate if you follow your plan. Sora checks your real progress every week and adjusts.',
          textAlign: TextAlign.center,
          style: AppText.small.copyWith(fontSize: 13),
        ),
      ],
    );
  }
}

/// Sora's note on what week 1 works on, written with the plan.
class _SoraNote extends StatelessWidget {
  const _SoraNote({required this.title, required this.note});

  final String title;
  final String note;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Sora(mood: SoraMood.happy, width: 40, height: 58, label: 'Sora'),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Week 1: $title', style: AppText.eyebrow.copyWith(color: AppColors.primaryInk)),
              const SizedBox(height: 4),
              Text(note, style: AppText.body.copyWith(fontSize: 15, height: 1.35)),
            ],
          ),
        ),
      ],
    ),
  );
}

/// One outcome: a green tick, a title with one highlighted word, a detail line.
class _Benefit extends StatelessWidget {
  const _Benefit(this.b);

  final (String, String, String, String) b;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF15804F);
    final (before, hi, after, detail) = b;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: green, shape: BoxShape.circle),
            child: const AppIcon(AppIconPaths.check, size: 16, color: Colors.white, strokeWidth: 3.2),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: before),
                      TextSpan(
                        text: hi,
                        style: TextStyle(color: AppColors.readable(green)),
                      ),
                      TextSpan(text: after),
                    ],
                  ),
                  style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w900, height: 1.3),
                ),
                const SizedBox(height: 2),
                Text(detail, style: AppText.small.copyWith(fontSize: 13.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Two lines (with practice, without) over the level boundaries, with the
/// first level-up marked.
class _ForecastChart extends CustomPainter {
  _ForecastChart({
    required this.scores,
    required this.idle,
    required this.level,
    required this.upWeek,
    required this.line,
    required this.idleLine,
    required this.milestone,
    required this.grid,
    required this.text,
    required this.surface,
  });

  final List<double> scores;
  final List<double> idle;
  final String Function(double) level;
  final int? upWeek;
  final Color line;
  final Color idleLine;
  final Color milestone;
  final Color grid;
  final Color text;
  final Color surface;

  TextPainter _label(String s, {Color? color, double size = 11.5, FontWeight weight = FontWeight.w800}) => TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(fontFamily: AppText.family, fontSize: size, fontWeight: weight, color: color ?? text),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0;
    const right = 8.0;
    const bottom = 24.0;
    const top = 8.0;
    final w = size.width - left - right;
    final h = size.height - bottom - top;
    final lo = (math.min(scores.first, idle.last) - 4).floorToDouble();
    final hi = (scores.last + 4).ceilToDouble();
    double x(int week) => left + week / forecastWeeks * w;
    double y(double s) => top + (1 - (s - lo) / (hi - lo)) * h;

    // Level boundaries, labelled with the level that starts there.
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1.5;
    for (var s = lo.toInt() + 1; s <= hi; s++) {
      final l = level(s.toDouble());
      if (l == level(s - 1.0)) continue;
      final yy = y(s.toDouble());
      for (var dx = left; dx < size.width - right; dx += 8) {
        canvas.drawLine(Offset(dx, yy), Offset(math.min(dx + 4, size.width - right), yy), gridPaint);
      }
      final tp = _label(l.replaceFirst('Band ', ''), size: 13, weight: FontWeight.w900);
      tp.paint(canvas, Offset(left - tp.width - 8, yy - tp.height / 2));
    }

    Path pathOf(List<double> v) {
      final p = Path()..moveTo(x(0), y(v[0]));
      for (var i = 1; i < v.length; i++) {
        p.lineTo(x(i), y(v[i]));
      }
      return p;
    }

    // Shade the gap between the two lines.
    final gap = pathOf(scores);
    for (var i = idle.length - 1; i >= 0; i--) {
      gap.lineTo(x(i), y(idle[i]));
    }
    gap.close();
    canvas.drawPath(
      gap,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [line.withValues(alpha: 0.26), line.withValues(alpha: 0.04)],
        ).createShader(Rect.fromLTWH(0, top, size.width, h)),
    );

    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(pathOf(idle), stroke(idleLine, 2.5));
    canvas.drawPath(pathOf(scores), stroke(line, 4));

    // Line names at the right end.
    // Line names: "with" above its line around week 6, "without" under the end of its line.
    final withTag = _label('with LearNerd', color: line, size: 12.5, weight: FontWeight.w900);
    withTag.paint(canvas, Offset(x(6) - withTag.width / 2 - 14, y(scores[6]) - withTag.height - 12));
    final idleTag = _label('without practice', size: 12);
    idleTag.paint(canvas, Offset(size.width - right - idleTag.width, y(idle.last) + 8));

    // Week labels.
    for (final wk in const [0, 4, 8, 12]) {
      if (upWeek != null && (wk - upWeek!).abs() < 2 && wk != 0) continue;
      final tp = _label(wk == 0 ? 'Today' : 'Wk $wk');
      final cx = (x(wk) - tp.width / 2).clamp(left - 4, size.width - tp.width);
      tp.paint(canvas, Offset(cx.toDouble(), size.height - tp.height));
    }

    // First level-up: dashed drop line, glowing dot, week label.
    if (upWeek != null) {
      final c = Offset(x(upWeek!), y(scores[upWeek!]));
      final dash = Paint()
        ..color = milestone
        ..strokeWidth = 2;
      for (var dy = c.dy + 10; dy < top + h; dy += 7) {
        canvas.drawLine(Offset(c.dx, dy), Offset(c.dx, math.min(dy + 4, top + h)), dash);
      }
      canvas.drawCircle(c, 13, Paint()..color = milestone.withValues(alpha: 0.22));
      canvas.drawCircle(c, 6.5, Paint()..color = milestone);
      final tp = _label('Wk $upWeek: ${level(scores[upWeek!])}', color: milestone, weight: FontWeight.w900);
      final cx = (c.dx - tp.width / 2).clamp(left - 4, size.width - tp.width);
      tp.paint(canvas, Offset(cx.toDouble(), size.height - tp.height));
    }

    // Start dot.
    final s0 = Offset(x(0), y(scores.first));
    canvas.drawCircle(s0, 6, Paint()..color = surface);
    canvas.drawCircle(s0, 6, stroke(line, 3));
  }

  @override
  bool shouldRepaint(_ForecastChart old) => true; // colours follow the theme
}
