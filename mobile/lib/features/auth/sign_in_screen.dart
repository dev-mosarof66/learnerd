import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../plan/plan_summary.dart';
import 'flow_layout.dart';

/// Board "Login": save the plan just built (or, from "Log in", come back
/// to an existing account) with a phone number. Google and Apple are upcoming.
/// No email, no password. Signing in leads to the Plus paywall, then Home.
class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(onboardingProvider);
    final level = o.levelShort;
    final saving = o.planBuilt;
    return FlowScaffold(
      top: TopBar(onBack: () => goBackOr(context, saving ? Routes.forecast : Routes.name)),
      crossAxisAlignment: CrossAxisAlignment.center,
      bodyPadding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 24),
      bottom: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          // TODO(legal): open the Terms and Privacy Policy pages once they exist.
          child: Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'By continuing you agree to our '),
                TextSpan(
                  text: 'Terms',
                  style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                ),
                const TextSpan(text: ' and '),
                TextSpan(
                  text: 'Privacy Policy',
                  style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                ),
                const TextSpan(text: '.'),
              ],
            ),
            textAlign: TextAlign.center,
            style: AppText.small.copyWith(fontSize: 13, height: 1.5),
          ),
        ),
      ],
      children: [
        SizedBox(
          width: 240,
          height: 150,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Positioned(left: 64, top: 0, child: Sora(mood: SoraMood.happy, width: 112, height: 150)),
              if (saving)
                Positioned(
                  left: 151,
                  top: 22,
                  child: Transform.rotate(
                    angle: 0.105,
                    child: Semantics(
                      label: 'Your result: $level, ${o.scoreOrDefault} percent',
                      excludeSemantics: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border, width: 2),
                        ),
                        child: Text(
                          '$level · ${o.scoreOrDefault}%',
                          style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk, height: 1.2),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: saving
              ? ScreenTitle(
                  center: true,
                  line1: 'Save your',
                  line2: '${o.modeOrDefault.short} plan',
                  sub: 'Sign in to keep your plan, level and streak. No password needed.',
                )
              : const ScreenTitle(
                  center: true,
                  line1: 'Welcome',
                  line2: 'back!',
                  sub: 'Sign in to pick up where you left off. No password needed.',
                ),
        ),
        const SizedBox(height: 50),
        _AuthButton(
          label: 'Continue with phone number',
          icon: AppIcon(AppIconPaths.phone, size: 22, color: AppColors.primaryInk),
          background: AppColors.surface,
          border: AppColors.primaryEdge,
          edge: AppColors.tint300,
          foreground: AppColors.primaryInk,
          onPressed: () => context.push(Routes.phone),
        ),
        const SizedBox(height: 14),
        _AuthButton(
          label: 'Continue with Google',
          icon: SvgPicture.string(_googleSvg, width: 22, height: 22),
          background: AppColors.surface,
          border: AppColors.border,
          edge: AppColors.soft(const Color(0xFFD9D5E8)),
          foreground: AppColors.ink,
          upcoming: true,
          onPressed: null,
        ),
        const SizedBox(height: 14),
        _AuthButton(
          label: 'Continue with Apple',
          icon: SvgPicture.string(_appleSvg, width: 20, height: 22),
          background: const Color(0xFF111111),
          border: const Color(0xFF111111),
          edge: Colors.black,
          foreground: Colors.white,
          upcoming: true,
          onPressed: null,
        ),
      ],
    );
  }
}

/// The 56px sign-in buttons: mixed-case label, brand mark, solid 4px edge.
class _AuthButton extends StatefulWidget {
  const _AuthButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.border,
    required this.edge,
    required this.foreground,
    required this.onPressed,
    this.upcoming = false,
  });

  final String label;
  final Widget icon;
  final Color background;
  final Color border;
  final Color edge;
  final Color foreground;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Shown faded with an "Upcoming" tag.
  final bool upcoming;

  @override
  State<_AuthButton> createState() => _AuthButtonState();
}

class _AuthButtonState extends State<_AuthButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final button = Semantics(
      button: true,
      enabled: enabled,
      label: widget.upcoming ? '${widget.label}. Upcoming' : widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onPressed,
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed?.call())},
          child: SizedBox(
            height: 60,
            width: double.infinity,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 70),
              margin: EdgeInsets.only(top: _down ? 4 : 0, bottom: _down ? 0 : 4),
              decoration: BoxDecoration(
                color: widget.background,
                borderRadius: BorderRadius.circular(AppSpace.radiusButton),
                border: Border.all(color: widget.border, width: 2),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  widget.icon,
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      widget.label,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.button.copyWith(color: widget.foreground),
                    ),
                  ),
                  if (widget.upcoming) ...[
                    const SizedBox(width: 10),
                    TagChip('Upcoming', color: AppColors.muted, background: AppColors.tint50),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return widget.upcoming ? Opacity(opacity: 0.55, child: button) : button;
  }
}

const _googleSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<path d="M21.6 12.2c0-.7-.1-1.3-.2-2H12v3.8h5.4a4.6 4.6 0 0 1-2 3v2.5h3.2c1.9-1.7 3-4.3 3-7.3z" fill="#4285F4"/>'
    '<path d="M12 22c2.7 0 5-.9 6.6-2.5l-3.2-2.5c-.9.6-2 1-3.4 1-2.6 0-4.8-1.8-5.6-4.1H3.1v2.6A10 10 0 0 0 12 22z" fill="#34A853"/>'
    '<path d="M6.4 13.9a6 6 0 0 1 0-3.8V7.5H3.1a10 10 0 0 0 0 9z" fill="#FBBC05"/>'
    '<path d="M12 6c1.5 0 2.8.5 3.8 1.5l2.9-2.9A10 10 0 0 0 3.1 7.5l3.3 2.6C7.2 7.8 9.4 6 12 6z" fill="#EA4335"/></svg>';

const _appleSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 24">'
    '<path d="M16.4 12.7c0-2.6 2.1-3.8 2.2-3.9-1.2-1.8-3.1-2-3.7-2-1.6-.2-3.1.9-3.9.9-.8 0-2-.9-3.4-.9C5.8 6.9 4.2 7.9 3.3 9.4c-1.9 3.2-.5 8 1.3 10.6.9 1.3 1.9 2.7 3.3 2.6 1.3-.1 1.8-.8 3.4-.8 1.6 0 2 .8 3.4.8 1.4 0 2.3-1.3 3.2-2.6 1-1.5 1.4-2.9 1.4-3-.1 0-2.8-1.1-2.9-4.3zM13.8 5c.7-.9 1.2-2.1 1.1-3.3-1 0-2.3.7-3 1.6-.7.8-1.3 2-1.1 3.2 1.1.1 2.3-.6 3-1.5z" fill="#fff"/></svg>';
