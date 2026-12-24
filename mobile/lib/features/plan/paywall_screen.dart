import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../auth/flow_layout.dart';

/// A plan on the paywall. Prices are not set yet: [price] stays null until
/// the founder decides them, and the card shows a placeholder.
class PlusPlan {
  const PlusPlan({required this.id, required this.name, required this.period, this.price, this.note, this.badge});

  final String id;
  final String name;

  /// What the price is per, e.g. "week".
  final String period;

  /// Display price such as "৳99", or null while prices are undecided.
  final String? price;

  /// Small line under the card, e.g. how it's billed.
  final String? note;

  /// Corner badge, e.g. "Best value".
  final String? badge;
}

// TODO(pricing): set prices and billing periods; nothing charges yet.
const plusPlans = [
  PlusPlan(id: 'yearly', name: 'Yearly', period: 'week', note: 'Billed once a year', badge: 'Best value'),
  PlusPlan(id: 'weekly', name: 'Weekly', period: 'week', note: 'Billed every week'),
];

/// What Plus adds. TODO(product): confirm which features are Plus-only.
const _perks = [
  (AppIconPaths.mic, Color(0xFFE8590C), 'Speaking feedback on every answer'),
  (AppIconPaths.edit, Color(0xFF0F8C7E), 'Your writing reviewed in detail'),
  (AppIconPaths.adapt, Color(0xFF00BFAE), 'A plan that adapts every week'),
  (AppIconPaths.target, Color(0xFFD6336C), 'Full mock tests and band estimates'),
];

/// Board "Paywall": LearNerd Plus, shown right after sign-in. The close
/// button and "Not now" go to Home on the free plan.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String _picked = plusPlans.first.id;

  void _skip() => context.go(Routes.home);

  void _continue() {
    // TODO(billing): start the store purchase for $_picked, then unlock Plus.
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final plan = plusPlans.firstWhere((p) => p.id == _picked);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _skip();
      },
      child: FlowScaffold(
        top: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, 10, 0),
          child: Row(
            children: [
              const Spacer(),
              IconButton(
                tooltip: 'Not now',
                onPressed: _skip,
                style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                icon: AppIcon(AppIconPaths.close, size: 22, color: AppColors.muted, strokeWidth: 2.8),
              ),
            ],
          ),
        ),
        crossAxisAlignment: CrossAxisAlignment.center,
        bodyPadding: const EdgeInsets.fromLTRB(AppSpace.screenX, 0, AppSpace.screenX, 16),
        bottom: [
          ChunkyButton(label: 'Continue', onPressed: _continue),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  plan.note == null ? 'Cancel anytime' : '${plan.note} · Cancel anytime',
                  style: AppText.small.copyWith(fontSize: 13),
                ),
              ),
              const SizedBox(width: 6),
              // TODO(billing): restore an earlier purchase from the store.
              FlowTextLink('Restore', fontSize: 13, onPressed: () {}, semanticLabel: 'Restore purchase'),
            ],
          ),
        ],
        children: [
          SizedBox(
            height: 132,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                const Sora(mood: SoraMood.excited, width: 96, height: 132, label: 'Sora cheering'),
                Positioned(
                  right: -54,
                  bottom: 18,
                  child: Transform.rotate(
                    angle: 0.12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.yellow,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: const [BoxShadow(color: AppColors.yellowEdge, offset: Offset(0, 3))],
                      ),
                      child: Text(
                        'PLUS',
                        style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 1.4, color: const Color(0xFF5A3B00)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Semantics(
            header: true,
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Learn faster with\n'),
                  TextSpan(
                    text: 'LearNerd Plus',
                    style: TextStyle(color: AppColors.primaryInk),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: AppText.h1.copyWith(fontSize: 28, height: 1.2),
            ),
          ),
          const SizedBox(height: 18),
          AppCard(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
            child: Column(
              children: [
                for (final (icon, color, label) in _perks)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: AppColors.dark ? 0.22 : 0.12),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: AppIcon(icon, size: 19, color: AppColors.readable(color), strokeWidth: 2.3),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(label, style: AppText.body.copyWith(fontSize: 15.5, fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (final p in plusPlans) ...[
            _PlanCard(plan: p, selected: p.id == _picked, onTap: () => setState(() => _picked = p.id)),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 2),
          TextButton(
            onPressed: _skip,
            child: Text('NOT NOW', style: AppText.button.copyWith(fontSize: 14, color: AppColors.muted)),
          ),
        ],
      ),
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
    final bd = selected ? AppColors.primaryEdge : AppColors.border;
    final price = plan.price == null ? 'Price to be set' : '${plan.price} / ${plan.period}';
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: '${plan.name} plan, $price${plan.badge == null ? '' : ', ${plan.badge}'}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              constraints: const BoxConstraints(minHeight: 66),
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: selected ? AppColors.tint50 : AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: bd, width: selected ? 2.5 : 2),
                boxShadow: [BoxShadow(color: bd, offset: const Offset(0, 4))],
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: selected ? AppColors.primaryEdge : AppColors.tint300, width: selected ? 7 : 2.5),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(plan.name.toUpperCase(), style: AppText.button.copyWith(fontSize: 16, color: AppColors.ink)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      price,
                      textAlign: TextAlign.right,
                      style: AppText.body.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: plan.price == null ? AppColors.faint : (selected ? AppColors.primaryInk : AppColors.ink),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (plan.badge != null)
              Positioned(
                top: -10,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    plan.badge!.toUpperCase(),
                    style: AppText.eyebrow.copyWith(fontSize: 11, letterSpacing: 1, color: AppColors.onBrand),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
