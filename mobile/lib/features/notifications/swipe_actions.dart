import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/widgets/widgets.dart';

@immutable
class SwipeAction {
  const SwipeAction({required this.label, required this.icon, required this.color, required this.background, required this.onPressed});

  /// Read out, not shown.
  final String label;
  final String icon;
  final Color color;
  final Color background;
  final VoidCallback onPressed;
}

/// Swiping [child] left uncovers icon buttons on its right. The parent keeps
/// track of which one is [open], so only one is at a time.
class SwipeActions extends StatefulWidget {
  const SwipeActions({super.key, required this.child, required this.actions, required this.open, required this.onOpenChanged});

  final Widget child;
  final List<SwipeAction> actions;
  final bool open;
  final ValueChanged<bool> onOpenChanged;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions> with SingleTickerProviderStateMixin {
  static const _button = 52.0;
  static const _gap = 8.0;

  late final _shown = AnimationController(vsync: this, duration: const Duration(milliseconds: 200), value: widget.open ? 1 : 0);

  double get _extent => widget.actions.length * (_button + _gap);

  void _settle(bool open) => _shown.animateTo(open ? 1 : 0, curve: Curves.easeOut);

  @override
  void didUpdateWidget(SwipeActions old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) _settle(widget.open);
  }

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  void _end(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final open = v.abs() > 300 ? v < 0 : _shown.value > 0.5;
    _settle(open);
    if (open != widget.open) widget.onOpenChanged(open);
  }

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        // Screen readers offer these without the swipe.
        customSemanticsActions: {for (final a in widget.actions) CustomSemanticsAction(label: a.label): a.onPressed},
        child: GestureDetector(
          onHorizontalDragUpdate: (d) => _shown.value -= d.primaryDelta! / _extent,
          onHorizontalDragEnd: _end,
          child: AnimatedBuilder(
            animation: _shown,
            child: widget.child,
            builder: (context, child) => Stack(
              children: [
                if (_shown.value > 0)
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          for (final a in widget.actions)
                            Padding(
                              padding: const EdgeInsets.only(left: _gap),
                              child: IconButton(
                                tooltip: a.label,
                                onPressed: a.onPressed,
                                style: IconButton.styleFrom(
                                  fixedSize: const Size.square(_button),
                                  backgroundColor: a.background,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                icon: AppIcon(a.icon, size: 22, color: a.color, strokeWidth: 2.4),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                Transform.translate(offset: Offset(-_extent * _shown.value, 0), child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
