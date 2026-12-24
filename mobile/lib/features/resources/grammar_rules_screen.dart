import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'resources_data.dart';
import 'resources_state.dart';
import 'resources_widgets.dart';

/// Grammar rules for the active mode, as an accordion.
class GrammarRulesScreen extends ConsumerStatefulWidget {
  const GrammarRulesScreen({super.key});

  @override
  ConsumerState<GrammarRulesScreen> createState() => _GrammarRulesScreenState();
}

class _GrammarRulesScreenState extends ConsumerState<GrammarRulesScreen> {
  String? _open;
  bool _initialised = false;

  @override
  Widget build(BuildContext context) {
    final lib = ref.watch(resourceLibraryProvider);
    final mode = ref.watch(learnerProvider).activeMode;
    if (!_initialised) {
      _initialised = true;
      _open = lib.rules.isEmpty ? null : lib.rules.first.name;
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ResourcesSubHeader(title: 'Grammar rules', subtitle: '${lib.rulesSubtitle} · ${mode.short}'),
              const SizedBox(height: 11),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                child: _ProgressCard(learned: lib.learnedRules, total: lib.totalRules),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(AppSpace.screenX, 2, AppSpace.screenX, 28 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    for (final r in lib.rules) ...[
                      _RuleCard(
                        rule: r,
                        expanded: _open == r.name,
                        onToggle: () => setState(() => _open = _open == r.name ? null : r.name),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.learned, required this.total});

  final int learned;
  final int total;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 56),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border, width: 2),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$learned of $total rules learned',
                style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.ink, height: 1.2),
              ),
              const SizedBox(height: 6),
              _GreenBar(value: total == 0 ? 0 : learned / total),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'Tests mark\na rule learned',
          textAlign: TextAlign.right,
          style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800, height: 1.3),
        ),
      ],
    ),
  );
}

/// Green progress bar. (The shared AppProgressBar's fill collapses to zero
/// height inside its Stack, so this draws the fill with a tight height.)
class _GreenBar extends StatelessWidget {
  const _GreenBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Rules learned',
    value: '${(value * 100).round()}%',
    child: Container(
      height: 8,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(color: AppColors.greenBg, borderRadius: BorderRadius.circular(8)),
      child: FractionallySizedBox(
        widthFactor: value.clamp(0.0, 1.0),
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(8)),
        ),
      ),
    ),
  );
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.rule, required this.expanded, required this.onToggle});

  final GrammarRule rule;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: expanded ? AppColors.tint400 : AppColors.border, width: 2),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: expanded,
          child: InkWell(
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(rule.name, style: AppText.title.copyWith(fontSize: 16)),
                          const SizedBox(height: 2),
                          Text(rule.hint, style: AppText.small.copyWith(fontSize: 13)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    TagChip(rule.status.label, color: rule.status.color, background: rule.status.background),
                    const SizedBox(width: 10),
                    AnimatedRotation(
                      turns: expanded ? 0.25 : 0,
                      duration: const Duration(milliseconds: 160),
                      child: AppIcon(AppIconPaths.chev, size: 18, color: AppColors.faint, strokeWidth: 2.6),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rule.explanation, style: AppText.small.copyWith(color: AppColors.ink, height: 1.45)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.tint100, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    rule.form,
                    style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryEdge),
                  ),
                ),
                const SizedBox(height: 10),
                _ExampleLine(text: rule.correct, ok: true),
                const SizedBox(height: 10),
                _ExampleLine(text: rule.wrong, ok: false),
                const SizedBox(height: 10),
                Text(rule.bangla, style: AppText.small),
                const SizedBox(height: 4),
                Semantics(
                  button: true,
                  label: 'Practise this rule: ${rule.name}',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => context.push(Routes.lessonQuestion),
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 44,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'PRACTISE THIS RULE',
                            style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                          ),
                          const SizedBox(width: 4),
                          AppIcon(AppIconPaths.chev, size: 16, color: AppColors.primaryInk, strokeWidth: 2.8),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
      ],
    ),
  );
}

class _ExampleLine extends StatelessWidget {
  const _ExampleLine({required this.text, required this.ok});

  final String text;
  final bool ok;

  @override
  Widget build(BuildContext context) => Semantics(
    label: ok ? 'Correct: $text' : 'Wrong: $text',
    excludeSemantics: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: ok ? AppColors.greenBg : AppColors.redBg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: ok ? AppColors.green : AppColors.red, shape: BoxShape.circle),
            child: AppIcon(ok ? AppIconPaths.check : 'M7 7l10 10 M17 7L7 17', size: ok ? 14 : 13, color: Colors.white, strokeWidth: 3.2),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppText.small.copyWith(
                fontWeight: FontWeight.w800,
                color: ok ? AppColors.greenDark : AppColors.redDark,
                decoration: ok ? null : TextDecoration.lineThrough,
                decorationColor: AppColors.redDark,
                decorationThickness: 1.5,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
