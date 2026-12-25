import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

enum ChunkyStyle { primary, yellow, outline, white, danger }

/// The app's button: 56 high, radius 12. The primary and yellow styles keep
/// a 3px edge they press into; the others are flat with a 1.5px border.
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
    this.trailing,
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

  /// An icon after the label (for example a forward arrow).
  final Widget? trailing;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  ({Color bg, Color edge, Color fg, Color? border}) get _colors {
    return switch (widget.style) {
      ChunkyStyle.primary => (bg: AppColors.primary, edge: AppColors.primaryEdge, fg: AppColors.onBrand, border: null),
      ChunkyStyle.yellow => (bg: AppColors.yellow, edge: AppColors.yellowEdge, fg: AppColors.ink, border: null),
      ChunkyStyle.outline => (bg: AppColors.surface, edge: Colors.transparent, fg: AppColors.ink, border: AppColors.border),
      ChunkyStyle.white => (bg: AppColors.surface, edge: Colors.transparent, fg: AppColors.ink, border: AppColors.border),
      ChunkyStyle.danger => (bg: AppColors.surface, edge: Colors.transparent, fg: AppColors.red, border: AppColors.border),
    };
  }

  /// Every button carries an icon. Callers can pass [ChunkyButton.trailing];
  /// otherwise the icon comes from the label, so the same words always get
  /// the same icon.
  static String? _iconFor(String label) {
    if (label.startsWith('Start week')) return AppIconPaths.forward;
    return switch (label) {
      'Continue' || "Let's go" || "Let's finish" || 'Keep learning' => AppIconPaths.forward,
      'Get started' || 'Start' || 'Start the check' || 'Build my plan' => AppIconPaths.launch,
      'Check' || 'Verify' || 'Done' || 'Save' || 'Save changes' || 'Save my plan' => AppIconPaths.check,
      'Take check' || 'Retake check' || 'Finish the check' => AppIconPaths.target,
      'Starting…' || 'Scoring…' => AppIconPaths.hourglass,
      'Turn on reminders' => AppIconPaths.bell,
      'Try again' => AppIconPaths.review,
      'Send code' => AppIconPaths.chat,
      'Quit' => AppIconPaths.close,
      'Practise with flashcards' => AppIconPaths.book,
      'Not sure' => AppIconPaths.help,
      _ => null,
    };
  }

  /// Back points the other way, so its icon goes before the label.
  bool get _leads => widget.label == 'Back';

  Widget? _autoIcon(Color fg) {
    final path = widget.label == 'Back' ? AppIconPaths.back : _iconFor(widget.label);
    return path == null ? null : AppIcon(path, size: 22, color: fg, tone: fg.withValues(alpha: 0.28), strokeWidth: 2.2);
  }

  Widget? _leading(Color fg) => widget.icon ?? (widget.trailing == null && _leads ? _autoIcon(fg) : null);

  Widget? _trailing(Color fg) => widget.trailing ?? (widget.icon == null && !_leads ? _autoIcon(fg) : null);

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    // Disabled keeps the style's colours, faded and without the edge.
    final c = enabled ? _colors : (bg: _colors.bg, edge: Colors.transparent, fg: _colors.fg, border: _colors.border);
    final press = _down && enabled;
    final label = Text(
      widget.label,
      style: AppText.button.copyWith(color: c.fg, fontSize: widget.fontSize),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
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
            height: widget.height + 3,
            width: widget.iconOnly ? widget.height : (widget.expand ? double.infinity : null),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: enabled ? 1 : 0.45,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 70),
                margin: EdgeInsets.only(top: press ? 3 : 0, bottom: press ? 0 : 3),
                padding: EdgeInsets.symmetric(horizontal: widget.iconOnly ? 0 : 20),
                decoration: BoxDecoration(
                  color: c.bg,
                  borderRadius: BorderRadius.circular(AppSpace.radiusButton),
                  border: c.border == null ? null : Border.all(color: c.border!, width: 1.5),
                  boxShadow: press || c.edge == Colors.transparent ? const [] : [BoxShadow(color: c.edge, offset: const Offset(0, 3))],
                ),
                alignment: Alignment.center,
                child: widget.iconOnly
                    ? widget.icon
                    : LayoutBuilder(
                        builder: (context, box) {
                          // Narrow buttons keep the words and drop the icon.
                          final roomy = box.maxWidth >= 150;
                          final lead = _leading(c.fg);
                          final trail = _trailing(c.fg);
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (lead != null && (roomy || widget.icon != null)) ...[lead, const SizedBox(width: 8)],
                              Flexible(child: label),
                              if (trail != null && (roomy || widget.trailing != null)) ...[const SizedBox(width: 10), trail],
                            ],
                          );
                        },
                      ),
              ),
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
    icon: AppIcon(AppIconPaths.back, size: 22, color: AppColors.ink, strokeWidth: 2.4),
  );
}
