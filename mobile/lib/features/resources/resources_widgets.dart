import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

/// Back bar plus a title and muted subtitle, used by the inner Resources screens.
class ResourcesSubHeader extends StatelessWidget {
  const ResourcesSubHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const TopBar(),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: Text(title, style: AppText.h1)),
            const SizedBox(height: 2),
            Text(subtitle, style: AppText.small),
          ],
        ),
      ),
    ],
  );
}

/// The save star (44px target). Filled yellow when saved.
class SaveStar extends StatelessWidget {
  SaveStar({super.key, required this.label, required this.saved, required this.onTap, this.size = 48, Color? outline})
    : outline = outline ?? AppColors.faint;

  /// The item name, e.g. "deadline".
  final String label;
  final bool saved;
  final VoidCallback onTap;
  final double size;
  final Color outline;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: saved,
    label: saved ? 'Remove $label' : 'Save $label',
    excludeSemantics: true,
    child: InkResponse(
      onTap: onTap,
      radius: 24,
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: AppIcon(
            AppIconPaths.star,
            size: 22,
            strokeWidth: 2.2,
            color: saved ? AppColors.yellowEdge : outline,
            fill: saved ? AppColors.yellow : null,
          ),
        ),
      ),
    ),
  );
}

/// The white square speaker button inside example rows.
class ListenButton extends StatelessWidget {
  const ListenButton({super.key, required this.label, required this.onTap});

  /// e.g. "Hear agenda".
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(child: AppIcon(AppIconPaths.speaker, size: 18, color: AppColors.primaryInk, strokeWidth: 2.3)),
        ),
      ),
    ),
  );
}

/// Lavender row with an example sentence and a listen button.
class ExampleRow extends StatelessWidget {
  const ExampleRow({
    super.key,
    required this.text,
    required this.listenLabel,
    required this.onListen,
    this.italic = false,
    this.padding = const EdgeInsets.fromLTRB(12, 8, 8, 8),
  });

  final String text;
  final String listenLabel;
  final VoidCallback onListen;
  final bool italic;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(14)),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: AppText.small.copyWith(color: AppColors.ink, fontStyle: italic ? FontStyle.italic : FontStyle.normal),
          ),
        ),
        const SizedBox(width: 10),
        ListenButton(label: listenLabel, onTap: onListen),
      ],
    ),
  );
}

/// Dashed-looking empty card ("Nothing matches…", "No saved words yet…").
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key, this.padding = const EdgeInsets.all(18)});

  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedBorder(),
    child: Padding(
      padding: padding,
      child: SizedBox(
        width: double.infinity,
        child: Text(text, textAlign: TextAlign.center, style: AppText.small.copyWith(height: 1.45)),
      ),
    ),
  );
}

class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)).deflate(1);
    canvas.drawRRect(rect, Paint()..color = AppColors.surface);
    final paint = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()..addRRect(rect);
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true; // colours follow the theme
}
