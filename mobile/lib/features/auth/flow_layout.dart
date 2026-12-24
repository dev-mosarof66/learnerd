import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';

/// Pops when there is somewhere to go back to, otherwise goes to [fallback]
/// (flow steps reached with `context.go` have no stack under them).
void goBackOr(BuildContext context, String fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

/// True when a screen was opened from "Your profile" to change one answer
/// (`?edit=1`): its CTA then saves and returns instead of moving on.
bool isEditing(BuildContext context) {
  try {
    return GoRouterState.of(context).uri.queryParameters['edit'] == '1';
  } catch (_) {
    return false;
  }
}

/// Layout shared by the sign-in, customise and plan screens: an optional top
/// bar, a scrolling body, and the main CTA(s) pinned at the bottom (above the
/// keyboard when it is open).
class FlowScaffold extends StatelessWidget {
  const FlowScaffold({
    super.key,
    this.top,
    required this.children,
    this.bottom = const [],
    this.bodyPadding = const EdgeInsets.fromLTRB(AppSpace.screenX, 16, AppSpace.screenX, 24),
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
  });

  final Widget? top;
  final List<Widget> children;
  final List<Widget> bottom;
  final EdgeInsetsGeometry bodyPadding;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // The design keeps 36px under the CTA; part of that is the home indicator.
    final keyboard = mq.viewInsets.bottom > 0;
    final bottomGap = keyboard ? 12.0 : math.max(12.0, 32 - mq.viewPadding.bottom);
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              ?top,
              Expanded(
                child: SingleChildScrollView(
                  padding: bodyPadding,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(crossAxisAlignment: crossAxisAlignment, children: children),
                ),
              ),
              if (bottom.isNotEmpty)
                Padding(
                  padding: EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, bottomGap),
                  child: Column(mainAxisSize: MainAxisSize.min, children: bottom),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "1 of 4" next to the setup progress bar.
class StepCount extends StatelessWidget {
  const StepCount(this.step, {super.key, this.of = 4});

  final int step;
  final int of;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 44),
    child: Text(
      '$step of $of',
      textAlign: TextAlign.right,
      style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.muted),
    ),
  );
}

/// Left-aligned onboarding title with the design's 4px extra inset (28 vs 24).
class FlowTitle extends StatelessWidget {
  const FlowTitle({super.key, required this.line1, this.line2, this.sub, this.size = 30});

  final String line1;
  final String? line2;
  final String? sub;
  final double size;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Align(
      alignment: Alignment.centerLeft,
      child: ScreenTitle(line1: line1, line2: line2, sub: sub, size: size),
    ),
  );
}

/// Uppercase grey section label ("DAYS EACH WEEK", "PREVIEW").
class FlowLabel extends StatelessWidget {
  const FlowLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Semantics(
      header: true,
      child: Text(text.toUpperCase(), style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 1.2, color: AppColors.muted)),
    ),
  );
}

/// Violet uppercase text link ("NOT NOW", "SKIP", "EDIT").
class FlowTextLink extends StatelessWidget {
  const FlowTextLink(this.label, {super.key, required this.onPressed, this.fontSize = 15, this.semanticLabel, this.expand = false});

  final String label;
  final VoidCallback? onPressed;
  final double fontSize;
  final String? semanticLabel;
  final bool expand;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    excludeSemantics: semanticLabel != null,
    button: true,
    child: TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: Size(expand ? double.infinity : 44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: AppColors.primaryInk,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppText.button.copyWith(fontSize: fontSize, color: AppColors.primaryInk, letterSpacing: 0.6),
      ),
    ),
  );
}
