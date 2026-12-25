import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'plan_state.dart';
import 'plan_summary.dart';

/// Seconds (on the animation's own clock) at which each step ticks, the
/// ring's fill time, and the hand-off.
const _stepsDoneAt = [0.6, 1.5, 2.4, 3.3];
const _fillSeconds = 3.8;
const _totalSeconds = 4.3;

/// While the server writes the plan the animation creeps up to here and
/// waits, with "Writing your week 1 lessons" still spinning.
const _holdAt = 2.25;

/// Real time the creep to [_holdAt] takes: the first steps at normal speed,
/// then slower and slower (Gemini usually answers in about 5 seconds).
const _creep = Duration(seconds: 16);
const _checkGreen = Color(0xFF15804F);

/// Board "Building": Sora builds the plan on the server (Gemini writes week 1
/// from the level-check answers). The steps run while it works, wait on the
/// last lesson step until the plan is ready, then move on to the forecast.
class BuildingPlanScreen extends ConsumerStatefulWidget {
  const BuildingPlanScreen({super.key});

  @override
  ConsumerState<BuildingPlanScreen> createState() => _BuildingPlanScreenState();
}

class _BuildingPlanScreenState extends ConsumerState<BuildingPlanScreen> with SingleTickerProviderStateMixin {
  // Tickers, not Timers: both stop when the screen is disposed.
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: (_totalSeconds * 1000) ~/ 1),
  );
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _progress.addStatusListener((s) {
      // The ring only runs to the end once the plan is ready.
      if (s == AnimationStatus.completed) _continue();
    });
    _begin();
  }

  /// Starts the build and the creep towards [_holdAt].
  void _begin() {
    _progress
      ..value = 0
      ..animateTo(_holdAt / _totalSeconds, duration: _creep, curve: const _FastThenSlow());
    // Providers can't change while this widget is being built.
    Future.microtask(() {
      if (mounted) ref.read(planBuildProvider.notifier).start();
    });
  }

  /// The plan is ready: play the remaining steps at normal speed.
  void _finish() {
    final left = (1 - _progress.value) * _totalSeconds * 1000;
    _progress.animateTo(1, duration: Duration(milliseconds: math.max(400, left.round())));
  }

  void _continue() {
    if (_left || !mounted || ref.read(planBuildProvider) is! PlanReady) return;
    _left = true;
    context.go(Routes.forecast);
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = ref.watch(onboardingProvider);
    final plan = ref.watch(planBuildProvider);
    ref.listen(planBuildProvider, (_, next) {
      if (next is PlanReady) _finish();
      if (next is PlanFailed) _progress.stop();
    });
    final ready = plan is PlanReady;
    final failed = plan is PlanFailed ? plan : null;
    final steps = [
      'Reading your level check answers',
      'Matching topics you enjoy',
      'Writing your week 1 lessons',
      o.reminder == null ? 'Saving your schedule' : 'Setting your ${formatTime(o.reminder!)} reminder',
    ];
    return Scaffold(
      body: Semantics(
        button: ready,
        label: ready ? 'Your plan is ready. Continue to your plan' : 'Building your plan',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _continue,
          child: SafeArea(
            child: PhoneFrame(
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, _) {
                  final t = _progress.value * _totalSeconds;
                  final fill = 0.04 + 0.96 * Curves.easeOut.transform((t / _fillSeconds).clamp(0.0, 1.0));
                  final pct = (fill * 100).round();
                  // The step still running, or the last one once all are done.
                  final running = _stepsDoneAt.indexWhere((d) => t < d);
                  final status = failed?.message ?? (running == -1 ? 'Your plan is ready!' : '${steps[running]}…');
                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.screenX,
                      24,
                      AppSpace.screenX,
                      math.max(16, 32 - MediaQuery.viewPaddingOf(context).bottom),
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          width: 170,
                          height: 170,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              ExcludeSemantics(
                                child: CustomPaint(
                                  size: const Size(170, 170),
                                  painter: _DottedProgress(fill, on: AppColors.primary, off: AppColors.tint200),
                                ),
                              ),
                              Container(
                                width: 128,
                                height: 128,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [AppColors.soft(const Color(0xFFE9E2FF)), const Color(0x00E9E2FF)],
                                    stops: const [0, 0.7],
                                  ),
                                ),
                              ),
                              const Positioned(
                                top: 12,
                                child: Sora(mood: SoraMood.excited, width: 92, height: 134, label: 'Sora getting your plan ready'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Semantics(
                          label: 'Plan progress',
                          value: '$pct%',
                          excludeSemantics: true,
                          child: Text('$pct%', style: AppText.display.copyWith(fontSize: 60, height: 1.05, letterSpacing: -1)),
                        ),
                        const SizedBox(height: 8),
                        const ScreenTitle(center: true, size: 26, line1: 'Building your plan'),
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            status,
                            textAlign: TextAlign.center,
                            style: AppText.small.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primaryInk),
                          ),
                        ),
                        if (failed != null) ...[const SizedBox(height: 14), RetryButton(onPressed: _begin)],
                        const SizedBox(height: 20),
                        AppCard(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Status', style: AppText.eyebrow.copyWith(color: AppColors.muted)),
                              const SizedBox(height: 2),
                              for (var i = 0; i < steps.length; i++) _Step(label: steps[i], since: t - _stepsDoneAt[i]),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Week 1 of your ${o.modeOrDefault.title} path',
                          textAlign: TextAlign.center,
                          style: AppText.small.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One checklist row: a spinner until its time, then a popping green tick.
class _Step extends StatelessWidget {
  const _Step({required this.label, required this.since});

  final String label;

  /// Seconds since this step finished (negative while it is still running).
  final double since;

  @override
  Widget build(BuildContext context) {
    final done = since >= 0;
    final pop = Curves.easeOutBack.transform((since / 0.35).clamp(0.0, 1.0));
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 46),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: done
                ? Transform.scale(
                    scale: 0.3 + 0.7 * pop,
                    child: Opacity(
                      opacity: pop.clamp(0.0, 1.0),
                      child: Container(
                        decoration: const BoxDecoration(color: _checkGreen, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: const AppIcon(AppIconPaths.check, size: 16, color: Colors.white, strokeWidth: 3.4),
                      ),
                    ),
                  )
                : CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary, backgroundColor: AppColors.tint200),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              label: done ? '$label, done' : '$label, in progress',
              excludeSemantics: true,
              child: Text(label, style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w800, height: 1.3)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The progress ring around Sora: a circle of dots that fill clockwise from
/// the top, with the newest dot a little larger.
class _DottedProgress extends CustomPainter {
  const _DottedProgress(this.value, {required this.on, required this.off});

  final double value;
  final Color on;
  final Color off;

  static const _dots = 40;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 5;
    final lit = (value * _dots).round();
    for (var i = 0; i < _dots; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / _dots;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      final head = i == lit - 1 && lit < _dots;
      canvas.drawCircle(p, head ? 4.5 : 3, Paint()..color = i < lit ? on : off);
    }
  }

  @override
  bool shouldRepaint(_DottedProgress old) => old.value != value || old.on != on || old.off != off;
}

/// The creep to the hold point: the first two steps at normal speed, then
/// an ease-out, so the ring keeps moving but never seems stuck or done.
class _FastThenSlow extends Curve {
  const _FastThenSlow();

  /// Share of [_creep] spent on the first 1.7 animation-seconds (real time
  /// matches the original pace), and the share of the distance they cover.
  static const _split = 1.7 / 16;
  static const _covered = 1.7 / _holdAt;

  @override
  double transformInternal(double t) =>
      t < _split ? t / _split * _covered : _covered + (1 - _covered) * Curves.easeOut.transform((t - _split) / (1 - _split));
}
