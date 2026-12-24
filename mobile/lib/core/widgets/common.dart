import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

/// White card with the design's 2px border and radius 20.
class AppCard extends StatelessWidget {
  AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    Color? borderColor,
    this.edgeColor,
    Color? color,
    this.radius = AppSpace.radiusCard,
    this.onTap,
    this.semanticLabel,
  }) : borderColor = borderColor ?? AppColors.border,
       color = color ?? AppColors.surface;

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;

  /// When set, draws a solid 4px "edge" under the card like the buttons.
  final Color? edgeColor;
  final Color color;
  final double radius;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor, width: 2),
    );
    Widget card = Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
    if (edgeColor != null) {
      card = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [BoxShadow(color: edgeColor!, offset: const Offset(0, 4))],
        ),
        child: card,
      );
    }
    if (semanticLabel != null) card = Semantics(label: semanticLabel, button: onTap != null, child: card);
    return card;
  }
}

/// Rounded progress bar.
class AppProgressBar extends StatelessWidget {
  AppProgressBar({super.key, required this.value, Color? color, Color? track, this.height = 10, this.label = 'Progress'})
    : color = color ?? AppColors.primary,
      track = track ?? AppColors.tint200;

  /// 0..1
  final double value;
  final Color color;
  final Color track;
  final double height;
  final String label;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return Semantics(
      label: label,
      value: '${(v * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: track)),
              FractionallySizedBox(
                widthFactor: v,
                heightFactor: 1,
                alignment: Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Segmented progress used in the level check (done = violet, current = yellow).
class SegmentedProgress extends StatelessWidget {
  const SegmentedProgress({super.key, required this.count, required this.current, this.label = 'Level check progress'});

  final int count;

  /// 1-based.
  final int current;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    value: 'Step $current of $count',
    child: Row(
      children: [
        for (var i = 1; i <= count; i++) ...[
          if (i > 1) const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: i < current ? AppColors.primary : (i == current ? AppColors.yellow : AppColors.tint200),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Top bar for onboarding and inner screens: back (or close), an optional
/// progress bar or segments, and an optional trailing widget.
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.onBack, this.progress, this.segments, this.steps, this.trailing, this.close = false, this.back = true});

  /// Defaults to popping the route.
  final VoidCallback? onBack;

  /// 0..1 setup progress.
  final double? progress;

  /// (count, current) for the level check.
  final (int, int)? segments;

  /// Current step (1-based) of the getting-started steps: Name, Mode, Level.
  final int? steps;
  final Widget? trailing;
  final bool close;

  /// False on screens with nowhere to go back to.
  final bool back;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(back ? 14 : AppSpace.screenX, 8, 18, 0),
      child: SizedBox(
        height: steps != null ? 56 : 48,
        child: Row(
          children: [
            if (back) ...[
              IconButton(
                tooltip: close ? 'Leave the level check' : 'Back',
                onPressed: onBack ?? () => context.canPop() ? context.pop() : null,
                style: IconButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: AppIcon(
                  close ? AppIconPaths.close : AppIconPaths.back,
                  size: close ? 22 : 24,
                  color: close ? AppColors.muted : AppColors.primaryInk,
                  strokeWidth: 2.8,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: steps != null
                  ? SetupSteps(current: steps!)
                  : segments != null
                  ? SegmentedProgress(count: segments!.$1, current: segments!.$2)
                  : progress != null
                  ? AppProgressBar(value: progress!, label: 'Setup progress')
                  : const SizedBox.shrink(),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!] else const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

/// Getting-started steps: Name, Mode, Level. Done steps show a tick, the
/// current one is violet, later ones are pale.
class SetupSteps extends StatelessWidget {
  const SetupSteps({super.key, required this.current});

  static const labels = ['Name', 'Mode', 'Level'];

  /// 1-based.
  final int current;

  @override
  Widget build(BuildContext context) {
    Widget dot(int i) {
      final done = i < current;
      final now = i == current;
      return Container(
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? AppColors.primary : (now ? AppColors.primary : AppColors.tint100),
          border: now ? Border.all(color: AppColors.tint300, width: 3, strokeAlign: BorderSide.strokeAlignOutside) : null,
        ),
        child: done
            ? const AppIcon(AppIconPaths.check, size: 14, color: AppColors.onBrand, strokeWidth: 3.4)
            : Text(
                '$i',
                style: AppText.small.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  color: now ? AppColors.onBrand : AppColors.subtle,
                ),
              ),
      );
    }

    return Semantics(
      label: 'Getting started',
      value: 'Step $current of ${labels.length}, ${labels[current - 1]}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 1; i <= labels.length; i++) ...[
            if (i > 1)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 11.5),
                  child: Container(
                    height: 3,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: i <= current ? AppColors.primary : AppColors.tint200,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                dot(i),
                const SizedBox(height: 4),
                Text(
                  labels[i - 1],
                  style: AppText.small.copyWith(
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    color: i <= current ? AppColors.primaryInk : AppColors.subtle,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Onboarding-style title: optional eyebrow, a line in ink, an optional
/// second line in violet, and an optional muted subtitle.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle({super.key, required this.line1, this.line2, this.sub, this.eyebrow, this.center = false, this.size = 30});

  final String line1;
  final String? line2;
  final String? sub;
  final String? eyebrow;
  final bool center;
  final double size;

  @override
  Widget build(BuildContext context) {
    final align = center ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final ta = center ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: align,
      children: [
        if (eyebrow != null) ...[
          Text(eyebrow!.toUpperCase(), textAlign: ta, style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 1.2)),
          const SizedBox(height: 10),
        ],
        Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: line1),
                if (line2 != null)
                  TextSpan(
                    text: '\n$line2',
                    style: TextStyle(color: AppColors.primaryInk),
                  ),
              ],
            ),
            textAlign: ta,
            style: AppText.display.copyWith(fontSize: size),
          ),
        ),
        if (sub != null) ...[
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              sub!,
              textAlign: ta,
              style: AppText.body.copyWith(fontSize: 16, height: 1.5, fontWeight: FontWeight.w600, color: AppColors.muted),
            ),
          ),
        ],
      ],
    );
  }
}

/// Small coloured tag ("Speaking", "New", "Work").
class TagChip extends StatelessWidget {
  const TagChip(this.text, {super.key, required this.color, required this.background});

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: AppColors.soft(background), borderRadius: BorderRadius.circular(8)),
    child: Text(
      text,
      style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.readable(color), height: 1.4),
    ),
  );
}

/// Pill-style segmented tabs on a lavender track.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.labels, required this.selected, required this.onChanged});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.tint100, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected ? AppColors.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: i == selected ? [BoxShadow(color: AppColors.tint300, offset: const Offset(0, 2))] : null,
                    ),
                    child: Text(
                      labels[i],
                      style: AppText.small.copyWith(
                        fontWeight: FontWeight.w900,
                        color: i == selected ? AppColors.primaryInk : AppColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Section header with an optional trailing link ("This week   Path >").
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.linkLabel, this.onLink});

  final String title;
  final String? linkLabel;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(header: true, child: Text(title, style: AppText.h2)),
      ),
      if (linkLabel != null)
        TextButton(
          onPressed: onLink,
          style: TextButton.styleFrom(
            minimumSize: const Size(44, 44),
            foregroundColor: AppColors.primaryInk,
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                linkLabel!,
                style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
              ),
              AppIcon(AppIconPaths.chev, size: 16, color: AppColors.primaryInk, strokeWidth: 2.8),
            ],
          ),
        ),
    ],
  );
}

/// A tinted square holding an icon (used in rows, tiles and cards).
class IconBadge extends StatelessWidget {
  IconBadge(this.path, {super.key, Color? color, Color? background, this.size = 34, this.iconSize = 19, this.radius = 11})
    : color = color ?? AppColors.primaryInk,
      background = background ?? AppColors.tint50;

  final String path;
  final Color color;
  final Color background;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(radius)),
    child: AppIcon(path, size: iconSize, color: color, strokeWidth: 2.3),
  );
}

/// A settings/profile list row: icon, label, optional value, chevron.
class ListRow extends StatelessWidget {
  ListRow({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.trailing,
    Color? iconColor,
    Color? iconBackground,
  }) : iconColor = iconColor ?? AppColors.primaryInk,
       iconBackground = iconBackground ?? AppColors.tint50;

  final String icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  /// Replaces the value and chevron (for example a switch).
  final Widget? trailing;
  final Color iconColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: [
              IconBadge(icon, color: iconColor, background: iconBackground),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
              ),
              if (trailing != null)
                trailing!
              else ...[
                if (value != null) Text(value!, style: AppText.small.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(width: 4),
                AppIcon(AppIconPaths.chev, size: 18, color: AppColors.chevron, strokeWidth: 2.6),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A white rounded group of [ListRow]s with inset dividers.
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.only(left: 60),
              child: Divider(height: 2, thickness: 2, color: AppColors.divider),
            ),
          children[i],
        ],
      ],
    ),
  );
}

/// The yellow-dot footnote used under lists ("Only tomorrow is shown...").
class FootNote extends StatelessWidget {
  const FootNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(top: 6, right: 10),
          decoration: const BoxDecoration(color: AppColors.yellow, shape: BoxShape.circle),
        ),
        Expanded(child: Text(text, style: AppText.small.copyWith(fontSize: 13, height: 1.45))),
      ],
    ),
  );
}

/// A screen body that keeps the phone layout width on tablets and the web.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child, this.maxWidth = 520});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
