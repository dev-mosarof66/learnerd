import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

enum ChunkyStyle { primary, yellow, outline, white, danger }

/// The chunky 3D button from the design: 56 high, radius 16, and a solid
/// 4px "edge" under it that the button presses into.
class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = ChunkyStyle.primary,
    this.icon,
    this.height = AppSpace.buttonHeight,
    this.expand = true,
    this.fontSize = 16,
    this.iconOnly = false,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final ChunkyStyle style;
  final Widget? icon;
  final double height;
  final bool expand;
  final double fontSize;

  /// A square button showing just [icon]; [label] is still read out.
  final bool iconOnly;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  ({Color bg, Color edge, Color fg, Color? border}) get _colors {
    if (widget.onPressed == null) {
      return (
        bg: AppColors.locked,
        edge: AppColors.dark ? const Color(0xFF1A2E31) : const Color(0xFFD6E0E2),
        fg: AppColors.faint,
        border: null,
      );
    }
    return switch (widget.style) {
      ChunkyStyle.primary => (bg: AppColors.primary, edge: AppColors.primaryEdge, fg: AppColors.onBrand, border: null),
      ChunkyStyle.yellow => (bg: AppColors.yellow, edge: AppColors.yellowEdge, fg: AppColors.ink, border: null),
      ChunkyStyle.outline => (bg: AppColors.surface, edge: AppColors.border, fg: AppColors.primaryInk, border: AppColors.border),
      ChunkyStyle.white => (bg: AppColors.surface, edge: AppColors.tint300, fg: AppColors.primaryInk, border: null),
      ChunkyStyle.danger => (
        bg: AppColors.surface,
        edge: AppColors.soft(const Color(0xFFF7C9CB)),
        fg: AppColors.red,
        border: AppColors.soft(const Color(0xFFF7C9CB)),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = _colors;
    final enabled = widget.onPressed != null;
    final press = _down && enabled;
    final label = Text(
      widget.label.toUpperCase(),
      style: AppText.button.copyWith(color: c.fg, fontSize: widget.fontSize),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: widget.onPressed,
        child: FocusableActionDetector(
          enabled: enabled,
          mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed?.call())},
          child: SizedBox(
            height: widget.height + 4,
            width: widget.iconOnly ? widget.height : (widget.expand ? double.infinity : null),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 70),
              margin: EdgeInsets.only(top: press ? 4 : 0, bottom: press ? 0 : 4),
              padding: EdgeInsets.symmetric(horizontal: widget.iconOnly ? 0 : 20),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(AppSpace.radiusButton),
                border: c.border == null ? null : Border.all(color: c.border!, width: 2),
                boxShadow: press ? const [] : [BoxShadow(color: c.edge, offset: const Offset(0, 4))],
              ),
              alignment: Alignment.center,
              child: widget.iconOnly
                  ? widget.icon
                  : widget.icon == null
                  ? label
                  : Row(mainAxisSize: MainAxisSize.min, children: [widget.icon!, const SizedBox(width: 8), label]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Square outlined back button that sits to the left of a screen's main
/// button, in place of a back arrow in the top bar.
class ChunkyBackButton extends StatelessWidget {
  const ChunkyBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ChunkyButton(
    label: 'Back',
    onPressed: onPressed,
    style: ChunkyStyle.outline,
    iconOnly: true,
    icon: AppIcon(AppIconPaths.back, size: 24, color: AppColors.primaryInk, strokeWidth: 2.8),
  );
}
