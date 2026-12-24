import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'plan_summary.dart';

/// Seconds at which each step ticks, the bar's fill time, and the hand-off.
const _stepsDoneAt = [0.6, 1.5, 2.4, 3.3];
const _fillSeconds = 3.8;
const _totalSeconds = 4.3;
const _checkGreen = Color(0xFF15804F);

/// Board "Building": an animated "building your plan" moment that moves on
/// to the plan by itself (or on tap).
class BuildingPlanScreen extends ConsumerStatefulWidget {
  const BuildingPlanScreen({super.key});

  @override
  ConsumerState<BuildingPlanScreen> createState() => _BuildingPlanScreenState();
}

class _BuildingPlanScreenState extends ConsumerState<BuildingPlanScreen> with TickerProviderStateMixin {
  // Tickers, not Timers: both stop when the screen is disposed.
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: (_totalSeconds * 1000) ~/ 1),
  );
  late final AnimationController _orbit = AnimationController(vsync: this, duration: const Duration(seconds: 12));
  bool _left = false;

  @override
  void initState() {
    super.initState();
    // TODO(backend): build the plan on the server and wait for it here.
    _progress
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _continue();
      })
      ..forward();
    _orbit.repeat();
  }

  void _continue() {
    if (_left || !mounted) return;
    _left = true;
    context.go(Routes.forecast);
  }

  @override
  void dispose() {
    _progress.dispose();
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = ref.watch(onboardingProvider);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce && _orbit.isAnimating) _orbit.stop();
    final steps = [
      'Reading your level check',
      'Matching topics you enjoy',
      'Planning week 1 around your days',
      o.reminder == null ? 'Saving your schedule' : 'Setting your ${formatTime(o.reminder!)} reminder',
    ];
    return Scaffold(
      body: Semantics(
        button: true,
        label: 'Building your plan. Continue to your plan',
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
                  final status = running == -1 ? 'Your plan is ready!' : '${steps[running]}…';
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
                                child: RotationTransition(
                                  turns: _orbit,
                                  child: const CustomPaint(size: Size(170, 170), painter: _DashedRing()),
                                ),
                              ),
                              Container(
                                width: 128,
                                height: 128,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [AppColors.soft(const Color(0xFFD4F8F3)), const Color(0x00D4F8F3)],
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
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: AppProgressBar(value: fill, height: 12, label: 'Plan progress'),
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            status,
                            textAlign: TextAlign.center,
                            style: AppText.small.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primaryInk),
                          ),
                        ),
                        const SizedBox(height: 20),
                        AppCard(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('STATUS', style: AppText.eyebrow.copyWith(letterSpacing: 1.1, color: AppColors.muted)),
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

/// The dashed orbit around Sora.
class _DashedRing extends CustomPainter {
  const _DashedRing();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9FEDE4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.butt;
    final r = size.width / 2 - 1.5;
    final c = size.center(Offset.zero);
    const dashes = 60;
    const sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRing oldDelegate) => true; // colours follow the theme
}
