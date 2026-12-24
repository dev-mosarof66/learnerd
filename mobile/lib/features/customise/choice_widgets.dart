import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

/// Lavender fill behind a selected tile.
Color get selectedTileBg => AppColors.soft(const Color(0xFFF4F1FF));

/// A pill that toggles (interests, learning styles, day letters).
class TogglePill extends StatelessWidget {
  const TogglePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticLabel,
    this.width,
    this.height = 44,
    this.radius = 22,
    this.fontSize = 15,
    this.fontWeight = FontWeight.w800,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? semanticLabel;
  final double? width;
  final double height;
  final double radius;
  final double fontSize;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: selected,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: width,
          height: height,
          margin: const EdgeInsets.only(bottom: 3),
          padding: width == null ? const EdgeInsets.symmetric(horizontal: 16) : EdgeInsets.zero,
          decoration: BoxDecoration(
            color: selected ? AppColors.violet : AppColors.surface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: selected ? AppColors.violet : AppColors.border, width: 2),
            boxShadow: [BoxShadow(color: selected ? AppColors.violetEdge : AppColors.border, offset: const Offset(0, 3))],
          ),
          // Container.alignment would make a pill with no fixed width fill
          // the row; Align with widthFactor 1 centres the label and still
          // hugs it.
          child: Align(
            widthFactor: width == null ? 1 : null,
            child: Text(
              label,
              maxLines: 1,
              style: AppText.body.copyWith(
                fontSize: fontSize,
                fontWeight: fontWeight,
                height: 1.2,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A white tile that becomes lavender with a violet border when chosen
/// (single choice: minutes, reminder times, referral sources).
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.semanticLabel,
    required this.child,
    this.height,
    this.radius = 16,
    this.padding = EdgeInsets.zero,
    this.alignment = Alignment.center,
  });

  final bool selected;
  final VoidCallback onTap;
  final String semanticLabel;
  final Widget child;
  final double? height;
  final double radius;
  final EdgeInsetsGeometry padding;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final bd = selected ? AppColors.violet : AppColors.border;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          height: height,
          margin: const EdgeInsets.only(bottom: 4),
          padding: padding,
          alignment: alignment,
          decoration: BoxDecoration(
            color: selected ? selectedTileBg : AppColors.surface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: bd, width: 2),
            boxShadow: [BoxShadow(color: bd, offset: const Offset(0, 4))],
          ),
          child: child,
        ),
      ),
    );
  }
}
