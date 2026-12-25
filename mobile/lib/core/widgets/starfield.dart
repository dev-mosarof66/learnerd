import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The app backdrop behind every page: the page background colour, and in
/// dark mode a night sky of small stars spread over it. It sits under the
/// navigator, so the sky stays still while pages move over it.
class PageBackdrop extends StatelessWidget {
  const PageBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bg = ColoredBox(color: AppColors.background);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: AppColors.dark
              ? RepaintBoundary(
                  child: CustomPaint(painter: _StarsPainter(AppColors.background), child: const SizedBox.expand()),
                )
              : bg,
        ),
        child,
      ],
    );
  }
}

/// Static stars: the same sky on every page and every run (fixed seed), so
/// nothing jumps between screens. Painted once per size, never animated.
class _StarsPainter extends CustomPainter {
  _StarsPainter(this.background);

  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final rnd = math.Random(7);
    final count = (size.width * size.height / 2600).round().clamp(80, 420);
    final dot = Paint();
    final glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    for (var i = 0; i < count; i++) {
      final p = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final big = rnd.nextDouble() < 0.06;
      final r = big ? 1.3 + rnd.nextDouble() * 0.7 : 0.4 + rnd.nextDouble() * 0.8;
      final a = big ? 0.75 + rnd.nextDouble() * 0.25 : 0.18 + rnd.nextDouble() * 0.5;
      // Mostly white, some faintly violet or warm, like a real sky.
      final tint = rnd.nextDouble();
      final base = tint < 0.15
          ? const Color(0xFFD9D1FF)
          : tint < 0.22
          ? const Color(0xFFFFE8B0)
          : Colors.white;
      if (big) canvas.drawCircle(p, r * 3, glow..color = base.withValues(alpha: a * 0.35));
      canvas.drawCircle(p, r, dot..color = base.withValues(alpha: a));
    }
    // A few four-point sparkles among the brightest stars.
    final sparkle = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < (count / 60).round(); i++) {
      final p = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final len = 3.0 + rnd.nextDouble() * 3;
      sparkle
        ..color = Colors.white.withValues(alpha: 0.5 + rnd.nextDouble() * 0.3)
        ..strokeWidth = 1;
      canvas.drawLine(p.translate(-len, 0), p.translate(len, 0), sparkle);
      canvas.drawLine(p.translate(0, -len), p.translate(0, len), sparkle);
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) => old.background != background;
}
