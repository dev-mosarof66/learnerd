import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'lesson_state.dart';

/// The lesson-complete celebration: dark violet, confetti, Sora jumping,
/// XP earned. Lessons earn XP only; tests change levels.
class LessonCompleteScreen extends ConsumerWidget {
  const LessonCompleteScreen({super.key});

  static const _soft = Color(0xFFA9F3EA);

  void _finish(BuildContext context, WidgetRef ref) {
    ref.read(lessonAnswerProvider.notifier).reset();
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish(context, ref);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: const Color(0xFF051B1D),
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.44),
                radius: 1.35,
                colors: [Color(0xFF0F4446), Color(0xFF0A2C2F), Color(0xFF051B1D)],
                stops: [0, 0.55, 1],
              ),
            ),
            child: SafeArea(
              child: PhoneFrame(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _Hero(),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                              child: Column(
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      'Lesson complete!',
                                      textAlign: TextAlign.center,
                                      style: AppText.display.copyWith(fontSize: 32, letterSpacing: -0.3, color: Colors.white),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '+${DemoLesson.xpEarned} XP · ${learner.streak} day streak',
                                    textAlign: TextAlign.center,
                                    style: AppText.title.copyWith(color: AppColors.yellow),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    DemoLesson.title,
                                    textAlign: TextAlign.center,
                                    style: AppText.body.copyWith(color: _soft, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 32),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _Stat(
                                          value: '${learner.streak}',
                                          label: 'Day streak',
                                          icon: AppIconPaths.flame,
                                          semantic: '${learner.streak} day streak',
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _Stat(
                                          value: '${learner.xp + DemoLesson.xpEarned}',
                                          label: 'Total XP',
                                          icon: AppIconPaths.bolt,
                                          semantic: '${learner.xp + DemoLesson.xpEarned} total XP',
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: _Stat(
                                          value: '${DemoLesson.accuracy}%',
                                          label: 'Accuracy',
                                          semantic: '${DemoLesson.accuracy}% accuracy',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 0),
                      child: ChunkyButton(label: 'Continue', style: ChunkyStyle.yellow, onPressed: () => _finish(context, ref)),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 12, AppSpace.screenX, 20),
                      child: Center(
                        child: TextButton(
                          onPressed: () => context.go(Routes.lessonQuestion),
                          style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: Colors.white),
                          child: Text(
                            'REVIEW ANSWERS',
                            style: AppText.body.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                              color: Colors.white,
                              decoration: TextDecoration.underline,
                              decorationColor: Colors.white,
                              decorationThickness: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Confetti, the warm glow and Sora jumping for joy.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 330,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(child: _Confetti()),
          Positioned(
            top: 106,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [Color(0x59FFC23D), Color(0x00FFC23D)]),
                ),
              ),
            ),
          ),
          const Positioned(
            top: 66,
            left: 0,
            right: 0,
            child: Center(
              child: Sora(mood: SoraMood.excited, width: 160, height: 230, label: 'Sora jumping for joy'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.semantic, this.icon});

  final String value;
  final String label;
  final String semantic;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semantic,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 2),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    AppIcon(icon!, size: 22, color: AppColors.yellow, fill: AppColors.yellow, strokeWidth: 2),
                    const SizedBox(width: 6),
                  ],
                  Text(value, style: AppText.h1.copyWith(fontSize: 24, height: 1.2, color: Colors.white)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800, color: LessonCompleteScreen._soft),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gently drifting confetti pieces (positions from the design, scaled to
/// the screen width). Still when the system asks for reduced motion.
class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 12));

  // left, top, width, height, colour, rotation (deg), period (s), delay (s)
  static const _pieces = <(double, double, double, double, int, double, double, double)>[
    (241, 298, 10, 10, 0xFFFFC23D, 115, 3.3, 1.6),
    (253, 155, 8, 14, 0xFFFF8FB1, 24, 3.2, 0.2),
    (285, 81, 8, 14, 0xFF7EE0B5, 152, 4.8, 1.9),
    (342, 140, 6, 10, 0xFF8FB7FF, 159, 2.9, 0.1),
    (107, 183, 6, 14, 0xFFFFFFFF, 153, 3.8, 1.4),
    (312, 160, 6, 14, 0xFFFFC23D, 132, 4.3, 0.0),
    (349, 103, 10, 14, 0xFFFF8FB1, 117, 4.1, 1.7),
    (52, 190, 6, 14, 0xFF7EE0B5, 80, 2.8, 0.2),
    (298, 115, 6, 14, 0xFF8FB7FF, 102, 4.0, 0.2),
    (18, 60, 6, 10, 0xFFFFFFFF, 54, 4.3, 1.2),
    (213, 274, 10, 10, 0xFFFFC23D, 18, 4.9, 0.8),
    (182, 104, 8, 10, 0xFFFF8FB1, 79, 4.1, 0.3),
    (78, 186, 6, 10, 0xFF7EE0B5, 180, 2.9, 1.4),
    (259, 150, 10, 10, 0xFF8FB7FF, 174, 4.2, 1.6),
    (107, 127, 10, 14, 0xFFFFFFFF, 107, 3.1, 1.2),
    (225, 168, 8, 14, 0xFFFFC23D, 0, 2.8, 0.6),
    (105, 261, 10, 10, 0xFFFF8FB1, 154, 2.9, 0.4),
    (119, 286, 6, 14, 0xFF7EE0B5, 66, 3.7, 1.2),
    (47, 98, 6, 10, 0xFF8FB7FF, 23, 2.8, 1.9),
    (198, 250, 8, 10, 0xFFFFFFFF, 159, 4.6, 1.5),
    (304, 129, 6, 10, 0xFFFFC23D, 98, 3.7, 0.7),
    (322, 187, 6, 10, 0xFFFF8FB1, 48, 4.9, 1.2),
    (257, 100, 6, 10, 0xFF7EE0B5, 107, 3.1, 0.1),
    (272, 190, 10, 14, 0xFF8FB7FF, 61, 3.6, 1.3),
    (315, 311, 10, 10, 0xFFFFFFFF, 75, 3.0, 0.4),
    (126, 305, 10, 10, 0xFFFFC23D, 143, 3.6, 0.6),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) {
          final k = box.maxWidth / 390;
          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final secs = _c.value * 12;
              return Stack(clipBehavior: Clip.none, children: [for (final p in _pieces) _piece(p, k, secs)]);
            },
          );
        },
      ),
    );
  }

  // Each piece eases back and forth (CSS "alternate"): down 18px and a
  // quarter turn, then back.
  Widget _piece((double, double, double, double, int, double, double, double) p, double k, double secs) {
    final (left, top, w, h, color, rot, period, delay) = p;
    final t = math.max(0.0, secs - delay) / period;
    final phase = t % 2;
    final lin = phase <= 1 ? phase : 2 - phase;
    final e = (1 - math.cos(math.pi * lin)) / 2; // ease-in-out
    return Positioned(
      left: left * k,
      top: top - 44,
      child: Transform.translate(
        offset: Offset(0, -8 + 18 * e),
        child: Transform.rotate(
          angle: (rot + 90 * e) * math.pi / 180,
          child: Opacity(
            opacity: 0.85,
            child: Container(
              width: w,
              height: h,
              decoration: BoxDecoration(color: Color(color), borderRadius: BorderRadius.circular(2)),
            ),
          ),
        ),
      ),
    );
  }
}
