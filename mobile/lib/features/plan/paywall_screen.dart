import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../auth/flow_layout.dart';

/// A plan on the paywall. Prices are not set yet: [price] stays null until
/// the founder decides them, and the card shows a dash.
class PlusPlan {
  const PlusPlan({required this.id, required this.name, required this.blurb, this.price, this.was, this.badge});

  final String id;
  final String name;
  final String blurb;

  /// Display price such as "৳499", or null while prices are undecided.
  final String? price;

  /// Struck-through full price next to a discounted one.
  final String? was;

  /// Corner badge, e.g. "Best value".
  final String? badge;
}

// TODO(pricing): set prices; nothing charges yet.
const plusPlans = [
  PlusPlan(id: 'month', name: '1 month', blurb: 'Try every feature'),
  PlusPlan(id: 'quarter', name: '3 months', blurb: 'Build a daily habit'),
  PlusPlan(id: 'year', name: '12 months', blurb: 'Speak with confidence at work', badge: 'Best value'),
];

/// What Plus adds: (icon, title, detail). TODO(product): confirm which features are Plus-only.
const _perks = [
  (AppIconPaths.mic, 'Feedback', 'On every answer you record'),
  (AppIconPaths.edit, 'Writing reviews', 'Fixes for your emails'),
  (AppIconPaths.adapt, 'Adaptive plan', 'Changes as you improve'),
  (AppIconPaths.brief, 'Interviews', 'Mock interviews and meetings'),
];

/// Board "Paywall": LearNerd Plus, shown right after sign-in. The close
/// button and back go to Home on the free plan.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String _picked = plusPlans[1].id;
  bool _showPerks = true;

  void _skip() => context.go(Routes.home);

  void _continue() {
    // TODO(billing): start the store purchase for $_picked, then unlock Plus.
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _skip();
      },
      child: Scaffold(
        body: PhoneFrame(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Hero(onClose: _skip),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                'Speak English at work with confidence',
                                textAlign: TextAlign.center,
                                style: AppText.h1.copyWith(fontSize: 24, height: 1.2),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Feedback on every answer and a plan that keeps up with you.',
                              textAlign: TextAlign.center,
                              style: AppText.small.copyWith(fontSize: 15),
                            ),
                            const SizedBox(height: 10),
                            Center(
                              child: TextButton(
                                onPressed: () => setState(() => _showPerks = !_showPerks),
                                style: TextButton.styleFrom(foregroundColor: AppColors.muted, minimumSize: const Size(44, 40)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text("What's included", style: AppText.small.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                                    const SizedBox(width: 4),
                                    AnimatedRotation(
                                      turns: _showPerks ? 0.5 : 0,
                                      duration: const Duration(milliseconds: 180),
                                      child: AppIcon(AppIconPaths.chevDown, size: 16, color: AppColors.muted, strokeWidth: 2.4),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                              alignment: Alignment.topCenter,
                              child: _showPerks
                                  ? Padding(padding: const EdgeInsets.only(top: 6, bottom: 16), child: _PerkGrid())
                                  : const SizedBox(width: double.infinity, height: 8),
                            ),
                            for (final p in plusPlans) ...[
                              _PlanCard(plan: p, selected: p.id == _picked, onTap: () => setState(() => _picked = p.id)),
                              const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _GetPlusButton(onPressed: _continue),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Cancel anytime', style: AppText.small.copyWith(fontSize: 13)),
                          const SizedBox(width: 6),
                          // TODO(billing): restore an earlier purchase from the store.
                          FlowTextLink('Restore', fontSize: 13, onPressed: () {}, semanticLabel: 'Restore purchase'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Violet glow with a big yellow "Plus", a ribbon stroke and the close button.
class _Hero extends StatelessWidget {
  const _Hero({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: 230 + top,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.heroDeep, AppColors.hero.withValues(alpha: 0.55), AppColors.background.withValues(alpha: 0)],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: ExcludeSemantics(child: CustomPaint(painter: _Ribbon())),
          ),
          Positioned(
            left: AppSpace.screenX,
            top: top + 40,
            child: Semantics(
              label: 'LearNerd Plus',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('LearNerd', style: AppText.title.copyWith(color: Colors.white.withValues(alpha: 0.85), fontSize: 20)),
                  Text('Plus', style: AppText.display.copyWith(color: AppColors.yellow, fontSize: 84, height: 1, letterSpacing: -2)),
                ],
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: top + 10,
            child: Material(
              color: Colors.white.withValues(alpha: 0.16),
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Not now',
                onPressed: onClose,
                style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                icon: const AppIcon(AppIconPaths.close, size: 20, color: Colors.white, strokeWidth: 2.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A loose looping ribbon on the right of the hero.
class _Ribbon extends CustomPainter {
  const _Ribbon();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.52, h * 0.82)
      ..cubicTo(w * 0.62, h * 0.55, w * 0.70, h * 0.62, w * 0.66, h * 0.40)
      ..cubicTo(w * 0.62, h * 0.18, w * 0.84, h * 0.10, w * 0.86, h * 0.30)
      ..cubicTo(w * 0.88, h * 0.50, w * 0.70, h * 0.55, w * 0.78, h * 0.70)
      ..cubicTo(w * 0.86, h * 0.84, w * 1.02, h * 0.62, w * 1.08, h * 0.48);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(16, w * 0.05)
      ..shader = const LinearGradient(colors: [Color(0x339479FF), Color(0xCCFFC23D)]).createShader(Rect.fromLTWH(w * 0.5, 0, w * 0.5, h));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_Ribbon oldDelegate) => false;
}

class _PerkGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget card((String, String, String) p) => Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpace.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(p.$1, size: 18, color: AppColors.primaryInk, strokeWidth: 2.2),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  p.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(p.$3, maxLines: 2, style: AppText.small.copyWith(fontSize: 12, height: 1.25)),
        ],
      ),
    );
    return Column(
      children: [
        for (var i = 0; i < _perks.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: card(_perks[i])),
                const SizedBox(width: 10),
                Expanded(child: card(_perks[i + 1])),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.selected, required this.onTap});

  final PlusPlan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final price = plan.price ?? '—';
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: '${plan.name}, ${plan.blurb}, ${plan.price ?? 'price not set'}${plan.badge == null ? '' : ', ${plan.badge}'}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              constraints: const BoxConstraints(minHeight: 70),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: selected ? AppColors.tint50 : AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpace.radiusCard),
                border: Border.all(color: selected ? AppColors.primaryInk : AppColors.border, width: selected ? 2 : 1),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: selected ? AppColors.primaryInk : AppColors.faint, width: 2),
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: selected ? 12 : 0,
                      height: selected ? 12 : 0,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primaryInk),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${plan.name} Plus', style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(plan.blurb, style: AppText.small.copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        price,
                        style: AppText.body.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: plan.price == null ? AppColors.faint : AppColors.ink,
                        ),
                      ),
                      if (plan.was != null)
                        Text(plan.was!, style: AppText.small.copyWith(fontSize: 12, decoration: TextDecoration.lineThrough)),
                    ],
                  ),
                ],
              ),
            ),
            if (plan.badge != null)
              Positioned(
                top: -11,
                right: 14,
                child: Transform.rotate(
                  angle: -0.05,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.yellow, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      plan.badge!,
                      style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFF5A3B00)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The big pill call to action.
class _GetPlusButton extends StatelessWidget {
  const _GetPlusButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 58,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.yellow,
        foregroundColor: const Color(0xFF3D2800),
        shape: const StadiumBorder(),
        textStyle: AppText.button.copyWith(fontSize: 17),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Get Plus'),
          SizedBox(width: 10),
          AppIcon(AppIconPaths.launch, size: 22, color: Color(0xFF3D2800), tone: Color(0x473D2800), strokeWidth: 2.2),
        ],
      ),
    ),
  );
}
