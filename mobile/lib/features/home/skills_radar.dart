import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

/// Four-axis radar: the inner shape is the learner's skills now, the outer
/// shell is the score where the next level starts.
class SkillsRadar extends StatelessWidget {
  const SkillsRadar({super.key, required this.skills, required this.target, this.focus, this.size = 270});

  final Map<String, int?> skills;
  final int target;
  final String? focus;
  final double size;

  /// Clockwise from the top.
  static const axes = [('speaking', 'Speaking'), ('listening', 'Listening'), ('writing', 'Writing'), ('grammar', 'Grammar')];

  /// Where each level starts on the 0..100 score (same cuts as the server).
  static const _starts = {'A1': 0, 'A2': 20, 'B1': 40, 'B2': 60, 'C1': 75, 'C2': 90};

  /// The level above [current] and the score it starts at. C2 aims at full marks.
  static ({String label, int score}) nextLevel(String? current) {
    const order = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
    final i = order.indexOf(current ?? 'A1');
    if (i == order.length - 1) return (label: 'C2', score: 100);
    final label = order[i < 0 ? 1 : i + 1];
    return (label: label, score: _starts[label]!);
  }

  @override
  Widget build(BuildContext context) {
    final summary = [for (final (k, name) in axes) '$name ${skills[k] ?? 0}'].join(', ');
    return Semantics(
      label: 'Your skills: $summary. Target $target for each.',
      excludeSemantics: true,
      child: SizedBox(
        height: size,
        child: CustomPaint(
          size: Size.infinite,
          painter: _RadarPainter(
            values: [for (final (k, _) in axes) (skills[k] ?? 0) / 100],
            target: target / 100,
            labels: [for (final (k, name) in axes) (name, skills[k], k == focus)],
            now: AppColors.primaryInk,
            goal: AppColors.yellow,
            grid: AppColors.border,
            ink: AppColors.ink,
            muted: AppColors.muted,
            focusInk: AppColors.amberText,
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.values,
    required this.target,
    required this.labels,
    required this.now,
    required this.goal,
    required this.grid,
    required this.ink,
    required this.muted,
    required this.focusInk,
  });

  final List<double> values;
  final double target;
  final List<(String, int?, bool)> labels;
  final Color now, goal, grid, ink, muted, focusInk;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    // Room for the labels left and right of the chart.
    final r = math.min(size.height / 2 - 40, size.width / 2 - 74);
    Offset at(int i, double v) {
      final a = -math.pi / 2 + i * math.pi / 2;
      return c + Offset(math.cos(a), math.sin(a)) * r * v.clamp(0.0, 1.0);
    }

    Path shape(List<double> vs) {
      final p = Path()..moveTo(at(0, vs[0]).dx, at(0, vs[0]).dy);
      for (var i = 1; i < vs.length; i++) {
        p.lineTo(at(i, vs[i]).dx, at(i, vs[i]).dy);
      }
      return p..close();
    }

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = grid
      ..strokeWidth = 1;
    for (final step in [0.25, 0.5, 0.75, 1.0]) {
      canvas.drawPath(shape(List.filled(4, step)), line);
    }
    for (var i = 0; i < 4; i++) {
      canvas.drawLine(c, at(i, 1), line);
    }

    final outer = shape(List.filled(4, target));
    canvas.drawPath(outer, Paint()..color = goal.withValues(alpha: 0.12));
    canvas.drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = goal
        ..strokeWidth = 2,
    );

    final inner = shape(values);
    canvas.drawPath(inner, Paint()..color = now.withValues(alpha: 0.35));
    canvas.drawPath(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = now
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(at(i, values[i]), 4, Paint()..color = now);
    }

    for (var i = 0; i < 4; i++) {
      final (name, score, isFocus) = labels[i];
      final tp = TextPainter(
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        text: TextSpan(
          children: [
            TextSpan(
              text: name,
              style: AppText.small.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: isFocus ? focusInk : ink),
            ),
            TextSpan(
              text: '\n${score ?? 0}${isFocus ? ' · Focus' : ''}',
              style: AppText.small.copyWith(fontSize: 12, color: isFocus ? focusInk : muted),
            ),
          ],
        ),
      )..layout();
      final edge = at(i, 1);
      final pos = switch (i) {
        0 => Offset(edge.dx - tp.width / 2, edge.dy - tp.height - 4),
        1 => Offset(edge.dx + 8, edge.dy - tp.height / 2),
        2 => Offset(edge.dx - tp.width / 2, edge.dy + 4),
        _ => Offset(edge.dx - tp.width - 8, edge.dy - tp.height / 2),
      };
      tp.paint(canvas, pos);
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.values != values || old.target != target || old.now != now || old.grid != grid;
}
