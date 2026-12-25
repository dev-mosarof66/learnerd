import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

/// A flat card: surface fill, 1px border, radius 16.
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

  /// Kept for callers; cards are flat and no longer draw an edge.
  final Color? edgeColor;
  final Color color;
  final double radius;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor, width: borderColor == AppColors.border ? 1 : 1.5),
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
    if (semanticLabel != null) card = Semantics(label: semanticLabel, button: onTap != null, child: card);
    return card;
  }
}

/// Rounded progress bar.
class AppProgressBar extends StatelessWidget {
  AppProgressBar({super.key, required this.value, Color? color, Color? track, this.height = 8, this.label = 'Progress'})
    : color = color ?? AppColors.primaryInk,
      track = track ?? AppColors.locked;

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

/// Segmented progress used in the level check (done and current filled).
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
              height: 6,
              decoration: BoxDecoration(
                color: i <= current ? AppColors.primaryInk : AppColors.locked,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Header of the five tabs: the learner's name and an optional widget on the
/// right. Screens opened on top of a tab use [TopBar] with a title instead.
class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.name, this.trailing});

  final String name;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, 18, 0),
    child: SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(name.isEmpty ? 'Learner' : name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h1),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    ),
  );
}

/// Top bar for onboarding and inner screens: back (or close), then the screen
/// name, a progress bar or segments, and an optional trailing widget.
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    this.title,
    this.onBack,
    this.progress,
    this.segments,
    this.steps,
    this.trailing,
    this.close = false,
    this.back = true,
  });

  /// The screen's name, on screens opened from a tab.
  final String? title;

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
                  color: close ? AppColors.muted : AppColors.ink,
                  strokeWidth: 2.4,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: title != null
                  ? Semantics(
                      header: true,
                      child: Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h1.copyWith(fontSize: 22)),
                    )
                  : steps != null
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
/// current one is filled, later ones are outlined.
class SetupSteps extends StatelessWidget {
  const SetupSteps({super.key, required this.current});

  static const labels = ['Name', 'Language', 'Level'];

  /// 1-based.
  final int current;

  @override
  Widget build(BuildContext context) {
    Widget dot(int i) {
      final done = i < current;
      final now = i == current;
      return Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done || now ? AppColors.primaryInk : AppColors.surface,
          border: done || now ? null : Border.all(color: AppColors.border, width: 1.5),
        ),
        child: done
            ? AppIcon(AppIconPaths.check, size: 13, color: AppColors.onBrand, strokeWidth: 3)
            : Text(
                '$i',
                style: AppText.small.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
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
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: i <= current ? AppColors.primaryInk : AppColors.border,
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
                    fontWeight: FontWeight.w700,
                    color: i == current ? AppColors.ink : AppColors.subtle,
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

/// Onboarding-style title: one or two lines in ink and an optional muted
/// subtitle. [eyebrow] is accepted for older callers and not shown.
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
        Semantics(
          header: true,
          child: Text(
            line2 == null ? line1 : '$line1 $line2',
            textAlign: ta,
            style: AppText.display.copyWith(fontSize: size > 28 ? 28 : size),
          ),
        ),
        if (sub != null) ...[
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              sub!,
              textAlign: ta,
              style: AppText.body.copyWith(fontSize: 15, height: 1.5, color: AppColors.muted),
            ),
          ),
        ],
      ],
    );
  }
}

/// Small neutral tag ("Speaking", "New", "Work"). [color] and
/// [background] are accepted for older callers; tags are always neutral.
class TagChip extends StatelessWidget {
  const TagChip(this.text, {super.key, required this.color, required this.background});

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: AppColors.locked, borderRadius: BorderRadius.circular(6)),
    child: Text(
      text,
      style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted, height: 1.4),
    ),
  );
}

/// Segmented tabs on a neutral track.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.labels, required this.selected, required this.onChanged});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.locked, borderRadius: BorderRadius.circular(12)),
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
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      labels[i],
                      style: AppText.small.copyWith(fontWeight: FontWeight.w700, color: i == selected ? AppColors.ink : AppColors.muted),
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
                style: AppText.small.copyWith(fontWeight: FontWeight.w700, color: AppColors.primaryInk),
              ),
              AppIcon(AppIconPaths.chev, size: 16, color: AppColors.primaryInk, strokeWidth: 2.4),
            ],
          ),
        ),
    ],
  );
}

/// A plain line icon in a fixed box (used in rows, tiles and cards).
/// [color] and [background] are accepted for older callers; icons are
/// always drawn in the muted ink colour with no tile behind them.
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
    child: AppIcon(path, size: iconSize, color: AppColors.muted, strokeWidth: 2),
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
              Expanded(child: Text(label, style: AppText.body)),
              if (trailing != null)
                trailing!
              else ...[
                if (value != null) Text(value!, style: AppText.small),
                const SizedBox(width: 4),
                AppIcon(AppIconPaths.chev, size: 18, color: AppColors.chevron, strokeWidth: 2.2),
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
              child: Divider(height: 1, thickness: 1, color: AppColors.divider),
            ),
          children[i],
        ],
      ],
    ),
  );
}

/// The muted footnote used under lists ("Only tomorrow is shown...").
class FootNote extends StatelessWidget {
  const FootNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Expanded(child: Text(text, style: AppText.small.copyWith(fontSize: 13, height: 1.45)))],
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

/// "Try again" after a failed load: a text button, so it never crowds the screen.
class RetryButton extends StatelessWidget {
  const RetryButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    style: TextButton.styleFrom(foregroundColor: AppColors.primaryInk, minimumSize: const Size(48, 44)),
    icon: AppIcon(AppIconPaths.review, size: 18, color: AppColors.primaryInk, strokeWidth: 2.3),
    label: Text(
      'Try again',
      style: AppText.body.copyWith(fontWeight: FontWeight.w800, color: AppColors.primaryInk),
    ),
  );
}
