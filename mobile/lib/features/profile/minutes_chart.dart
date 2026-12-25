import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';
import '../progress/progress_data.dart';

/// Minutes studied each day this week, as a line that stops at today.
/// Tap or drag to read a day.
class MinutesCard extends StatefulWidget {
  const MinutesCard({super.key, this.now});

  /// For tests; the real date otherwise.
  final DateTime? now;

  @override
  State<MinutesCard> createState() => _MinutesCardState();
}

class _MinutesCardState extends State<MinutesCard> {
  /// Null: today.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final days = weekMinutes.take((widget.now ?? DateTime.now()).weekday).toList();
    final selected = math.min(_picked ?? days.length - 1, days.length - 1);
    final total = days.fold<int>(0, (a, d) => a + d.$2);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final small = AppText.small.copyWith(fontSize: 12, height: 1.2, fontWeight: FontWeight.w800);
    // The plot has a fixed height, so very large text stops growing here.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(header: true, child: Text('Minutes this week', style: AppText.title)),
                ),
                TagChip('$total min', color: AppColors.greenDark, background: AppColors.greenBg),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            label: 'Minutes studied: ${days.map((d) => '${d.$1} ${d.$2}').join(', ')}',
            image: true,
            excludeSemantics: true,
            child: Row(
              children: [
                RotatedBox(
                  quarterTurns: 3,
                  child: Text('Minutes', textScaler: scaler, style: small),
                ),
                Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: 170,
                        child: LayoutBuilder(
                          builder: (context, box) {
                            void pick(Offset p) {
                              final i = _Plot(box.biggest, scaler.scale(1)).dayAt(p.dx).clamp(0, days.length - 1);
                              if (i != selected) setState(() => _picked = i);
                            }

                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (d) => pick(d.localPosition),
                              onHorizontalDragUpdate: (d) => pick(d.localPosition),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: reduce ? 1 : 0, end: 1),
                                duration: reduce ? Duration.zero : const Duration(milliseconds: 700),
                                curve: Curves.easeOutCubic,
                                builder: (context, t, _) => CustomPaint(
                                  size: box.biggest,
                                  painter: _LinePainter(
                                    minutes: [for (final d in days) d.$2],
                                    selected: selected,
                                    grow: t,
                                    scaler: scaler,
                                    text: small,
                                    line: AppColors.primary,
                                    grid: AppColors.border,
                                    ink: AppColors.ink,
                                    surface: AppColors.surface,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Day', textScaler: scaler, style: small),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Where things sit in the chart, shared by painting and touch.
class _Plot {
  _Plot(Size size, double textScale)
    : left = 26 * textScale + 10,
      right = size.width - 14,
      top = 26 * textScale,
      bottom = size.height - 22 * textScale;

  final double left;
  final double right;
  final double top;
  final double bottom;

  double x(int day) => left + (right - left) * day / 6;
  int dayAt(double dx) => ((dx - left) / (right - left) * 6).round();
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.minutes,
    required this.selected,
    required this.grow,
    required this.scaler,
    required this.text,
    required this.line,
    required this.grid,
    required this.ink,
    required this.surface,
  });

  final List<int> minutes;
  final int selected;
  final double grow;
  final TextScaler scaler;
  final TextStyle text;
  final Color line;
  final Color grid;
  final Color ink;
  final Color surface;

  TextPainter _label(String s, {bool strong = false}) => TextPainter(
    text: TextSpan(
      text: s,
      style: strong ? text.copyWith(color: ink, fontWeight: FontWeight.w900) : text,
    ),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final p = _Plot(size, scaler.scale(1));
    // Three round steps up the side: 0, 10, 20, 30.
    final step = math.max(1, (minutes.reduce(math.max) / 15).ceil()) * 5;
    double y(num m) => p.bottom - (p.bottom - p.top) * m / (step * 3);

    final rule = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final at = y(step * i);
      canvas.drawLine(Offset(p.left - 6, at), Offset(size.width, at), rule);
      final l = _label('${step * i}');
      l.paint(canvas, Offset(p.left - 12 - l.width, at - l.height / 2));
    }
    for (var i = 0; i < weekMinutes.length; i++) {
      final l = _label(weekMinutes[i].$1, strong: i == selected);
      l.paint(canvas, Offset(p.x(i) - l.width / 2, p.bottom + 7));
    }

    final points = [for (var i = 0; i < minutes.length; i++) Offset(p.x(i), y(minutes[i] * grow))];
    final path = Path()..addPolygon(points, false);
    canvas.drawPath(
      Path()..addPolygon([Offset(points.first.dx, p.bottom), ...points, Offset(points.last.dx, p.bottom)], true),
      Paint()..color = line.withValues(alpha: 0.12),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    final at = points[selected];
    canvas.drawLine(at, Offset(at.dx, p.bottom), Paint()..color = line.withValues(alpha: 0.5));
    for (var i = 0; i < points.length; i++) {
      final r = i == selected ? 6.0 : 4.0;
      canvas.drawCircle(points[i], r + 2, Paint()..color = surface);
      canvas.drawCircle(points[i], r, Paint()..color = line);
    }
    final value = _label('${minutes[selected]} min', strong: true);
    final dx = (at.dx - value.width / 2).clamp(p.left - 6, size.width - value.width);
    // On the surface colour, so the line never runs through the number.
    final box = Rect.fromLTWH(dx - 4, at.dy - value.height - 13, value.width + 8, value.height + 4);
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(6)), Paint()..color = surface);
    value.paint(canvas, box.topLeft + const Offset(4, 2));
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.selected != selected ||
      old.grow != grow ||
      old.minutes.length != minutes.length ||
      old.scaler != scaler ||
      old.line != line ||
      old.surface != surface;
}
