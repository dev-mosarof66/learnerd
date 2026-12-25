import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/widgets/widgets.dart';

/// Top bar with the screen name, then a muted subtitle, used by the inner Resources screens.
class ResourcesSubHeader extends StatelessWidget {
  const ResourcesSubHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TopBar(title: title),
      if (subtitle.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 0),
          child: Text(subtitle, style: AppText.small),
        ),
    ],
  );
}

/// The save button (44px target): a bookmark, filled when saved. Stars mean popular, so saving uses a bookmark.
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
            AppIconPaths.bookmark,
            size: 22,
            strokeWidth: 2.2,
            color: saved ? AppColors.primaryInk : outline,
            fill: saved ? AppColors.primaryInk : null,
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

/// The Library's card: a hairline gradient edge in the card's colour and a soft sheen
/// along the top, instead of a texture. A light shadow in light mode, none in dark.
class LibraryCard extends StatelessWidget {
  const LibraryCard({super.key, required this.child, required this.color, this.onTap, this.label, this.padding = const EdgeInsets.all(14)});

  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  final String? label;
  final EdgeInsetsGeometry padding;

  static const radius = 20.0;

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.dark;
    final inner = BorderRadius.circular(radius - 1.4);
    final card = Container(
      padding: const EdgeInsets.all(1.4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: dark ? 0.75 : 0.55),
            AppColors.border,
            color.withValues(alpha: dark ? 0.25 : 0.18),
          ],
          stops: const [0, 0.5, 1],
        ),
        boxShadow: dark
            ? null
            : [BoxShadow(color: color.withValues(alpha: 0.10), blurRadius: 16, spreadRadius: -4, offset: const Offset(0, 6))],
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: inner,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(color.withValues(alpha: dark ? 0.14 : 0.07), AppColors.surface),
              AppColors.surface,
            ],
            stops: const [0, 0.55],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: inner,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
    if (onTap == null) return card;
    return Semantics(button: true, label: label, excludeSemantics: label != null, child: card);
  }
}

/// A rounded tile with a two-tone gradient of [color] and a white icon.
class GradientTile extends StatelessWidget {
  const GradientTile({super.key, required this.icon, required this.color, this.size = 44});

  final String icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.32),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(color, Colors.white, 0.28)!, color],
      ),
    ),
    child: AppIcon(icon, size: size * 0.5, color: Colors.white, strokeWidth: 2.3),
  );
}

/// Loading spinner or an error with Try again, for lists that come from the server.
class LoadState extends StatelessWidget {
  const LoadState({super.key, this.error, this.onRetry});

  final Object? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (error == null) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primaryInk, semanticsLabel: 'Loading'),
        ),
      );
    }
    final message = error is ApiException ? (error! as ApiException).message : 'Something went wrong. Try again.';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center, style: AppText.body),
          const SizedBox(height: 12),
          if (onRetry != null) RetryButton(onPressed: onRetry),
        ],
      ),
    );
  }
}
