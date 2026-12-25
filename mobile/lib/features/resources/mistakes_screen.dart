import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/widgets.dart';
import 'resources_api.dart';
import 'resources_widgets.dart';

/// Past mistakes: what the learner wrote, the better version and why.
/// Today they come from Polish; lessons will add theirs later.
class MistakesScreen extends ConsumerWidget {
  const MistakesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mistakes = ref.watch(mistakesProvider);
    final list = mistakes.value ?? const <Mistake>[];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ResourcesSubHeader(
                title: 'Review Mistakes',
                subtitle: mistakes.hasValue && list.isNotEmpty ? '${list.length} to look back on' : 'Learn from what you wrote',
              ),
              const SizedBox(height: 12),
              Expanded(
                child: !mistakes.hasValue
                    ? LoadState(error: mistakes.error, onRetry: mistakes.hasError ? () => ref.invalidate(mistakesProvider) : null)
                    : list.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 0, AppSpace.screenX, 60),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SoraWave(width: 150, height: 170),
                              const SizedBox(height: 16),
                              Text('No mistakes to review right now.', textAlign: TextAlign.center, style: AppText.title),
                              const SizedBox(height: 4),
                              Text(
                                'Good work!',
                                textAlign: TextAlign.center,
                                style: AppText.body.copyWith(color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(AppSpace.screenX, 2, AppSpace.screenX, 28 + MediaQuery.paddingOf(context).bottom),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _MistakeCard(mistake: list[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MistakeCard extends StatelessWidget {
  const _MistakeCard({required this.mistake});

  final Mistake mistake;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'You wrote: ${mistake.before}. Better: ${mistake.after}. ${mistake.why}',
    excludeSemantics: true,
    child: LibraryCard(
      color: AppColors.accentPink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Line(icon: AppIconPaths.close, color: AppColors.red, text: mistake.before, struck: true),
          const SizedBox(height: 8),
          _Line(icon: AppIconPaths.check, color: AppColors.green, text: mistake.after),
          if (mistake.why.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: AppColors.tint50, borderRadius: BorderRadius.circular(12)),
              child: Text(mistake.why, style: AppText.small.copyWith(color: AppColors.ink, height: 1.4)),
            ),
          ],
          if (mistake.at case final at?) ...[
            const SizedBox(height: 8),
            Text(
              '${mistake.source == 'polish' ? 'From Polish' : 'From a lesson'} · ${at.day}/${at.month}/${at.year}',
              style: AppText.small.copyWith(fontSize: 12, color: AppColors.subtle),
            ),
          ],
        ],
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.color, required this.text, this.struck = false});

  final String icon;
  final Color color;
  final String text;
  final bool struck;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 22,
        height: 22,
        margin: const EdgeInsets.only(top: 1),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
        child: AppIcon(icon, size: 12, color: color, strokeWidth: 3),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          text,
          style: AppText.body.copyWith(
            height: 1.35,
            color: struck ? AppColors.muted : AppColors.ink,
            fontWeight: struck ? FontWeight.w600 : FontWeight.w800,
            decoration: struck ? TextDecoration.lineThrough : null,
            decorationColor: AppColors.red.withValues(alpha: 0.6),
          ),
        ),
      ),
    ],
  );
}
