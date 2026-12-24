import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';

/// Launch screen: droplet icon, wordmark and a loading bar, then Welcome.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _rings = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();
  late final AnimationController _load = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();
  late final AnimationController _float = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))
    ..repeat(reverse: true);
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 650))..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2200), _next);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      _rings.stop();
      _float.stop();
      _load
        ..stop()
        ..value = 0.55;
    }
  }

  void _next() {
    _timer?.cancel();
    if (mounted) context.go(Routes.welcomePage(1));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _intro.dispose();
    _rings.dispose();
    _load.dispose();
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: AppColors.violet,
        body: Semantics(
          button: true,
          label: 'LearNerd is loading. Continue to the welcome screens',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: _next,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.16),
                  radius: 1.1,
                  colors: [const Color(0xFF8466FF), AppColors.violet, AppColors.violetEdge],
                  stops: const [0, 0.45, 1],
                ),
              ),
              child: Stack(
                children: [
                  for (final d in const [
                    (62.0, 210.0, 6.0, 0.5),
                    (318.0, 250.0, 4.0, 0.4),
                    (300.0, 610.0, 5.0, 0.35),
                    (84.0, 640.0, 4.0, 0.4),
                  ])
                    Align(
                      alignment: Alignment(d.$1 / 390 * 2 - 1, d.$2 / 844 * 2 - 1),
                      child: Container(
                        width: d.$3,
                        height: d.$3,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: d.$4),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  SafeArea(
                    child: AnimatedBuilder(
                      animation: _intro,
                      builder: (_, child) {
                        final t = Curves.easeOutBack.transform(_intro.value);
                        return Opacity(
                          opacity: _intro.value,
                          child: Transform.scale(scale: 0.86 + 0.14 * t, child: child),
                        );
                      },
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          children: [
                            const Spacer(flex: 7),
                            SizedBox(
                              width: 200,
                              height: 200,
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  for (final r in const [(220.0, 0.14, 0.0), (330.0, 0.09, 0.16), (450.0, 0.06, 0.31)])
                                    AnimatedBuilder(
                                      animation: _rings,
                                      builder: (_, _) {
                                        final t = (_rings.value - r.$3) % 1.0;
                                        final opacity = (t < 0.3 ? t / 0.3 : 1 - (t - 0.3) / 0.7).clamp(0.0, 1.0);
                                        return OverflowBox(
                                          maxWidth: 500,
                                          maxHeight: 500,
                                          child: Transform.scale(
                                            scale: 0.85 + 0.23 * t,
                                            child: Container(
                                              width: r.$1,
                                              height: r.$1,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(color: Colors.white.withValues(alpha: r.$2 * opacity), width: 2),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  AnimatedBuilder(
                                    animation: _float,
                                    builder: (_, child) =>
                                        Transform.translate(offset: Offset(0, -8 * Curves.easeInOut.transform(_float.value)), child: child),
                                    child: const SoraDroplet(size: 184),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 22),
                            Text(
                              'LearNerd',
                              style: AppText.display.copyWith(fontSize: 40, letterSpacing: -1, color: Colors.white, height: 1.2),
                            ),
                            const SizedBox(height: 14),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                              child: Text(
                                'Learn and Speak English Confidently',
                                textAlign: TextAlign.center,
                                style: AppText.body.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  height: 1.4,
                                  color: const Color(0xFFE4DCFF),
                                ),
                              ),
                            ),
                            const Spacer(flex: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: Container(
                                width: 120,
                                height: 6,
                                color: Colors.white.withValues(alpha: 0.2),
                                child: AnimatedBuilder(
                                  animation: _load,
                                  builder: (_, _) => Stack(
                                    children: [
                                      Positioned(
                                        left: -48 + Curves.easeInOut.transform(_load.value) * 168,
                                        top: 0,
                                        bottom: 0,
                                        width: 48,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(color: AppColors.yellow, borderRadius: BorderRadius.circular(3)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 80),
                          ],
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
    );
  }
}
