import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import 'resources_data.dart';
import 'resources_state.dart';
import 'resources_widgets.dart';

/// Idioms & phrases: Daily / Idioms / Phrasal verbs tabs.
///
/// Opens on the tab named by `?tab=daily|idioms|verbs`, or [initialTab].
class PhrasesScreen extends ConsumerStatefulWidget {
  const PhrasesScreen({super.key, this.initialTab});

  final PhraseKind? initialTab;

  @override
  ConsumerState<PhrasesScreen> createState() => _PhrasesScreenState();
}

class _PhrasesScreenState extends ConsumerState<PhrasesScreen> {
  PhraseKind? _tab;

  PhraseKind _initialTab(BuildContext context) {
    if (widget.initialTab != null) return widget.initialTab!;
    if (GoRouter.maybeOf(context) == null) return PhraseKind.daily;
    return PhraseKind.fromKey(GoRouterState.of(context).uri.queryParameters['tab']);
  }

  @override
  Widget build(BuildContext context) {
    final tab = _tab ??= _initialTab(context);
    final lib = ref.watch(resourceLibraryProvider);
    final saved = ref.watch(savedResourcesProvider);
    final items = lib.phrases[tab] ?? const <Phrase>[];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ResourcesSubHeader(title: 'Idioms & phrases', subtitle: 'What people really say, every day'),
              const SizedBox(height: 11),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                child: SegmentedTabs(
                  labels: [for (final k in PhraseKind.values) k.label],
                  selected: tab.index,
                  onChanged: (i) => setState(() => _tab = PhraseKind.values[i]),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView(
                  key: ValueKey(tab),
                  padding: EdgeInsets.fromLTRB(AppSpace.screenX, 2, AppSpace.screenX, 28 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    for (final p in items) ...[_PhraseCard(phrase: p, saved: saved.contains(p.id)), const SizedBox(height: 10)],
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

class _PhraseCard extends ConsumerWidget {
  const _PhraseCard({required this.phrase, required this.saved});

  final Phrase phrase;
  final bool saved;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border, width: 2),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(phrase.phrase, style: AppText.title),
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      TagChip(phrase.usage.label, color: phrase.usage.color, background: phrase.usage.background),
                      Text(phrase.meaning, style: AppText.small),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Transform.translate(
              offset: const Offset(0, -6),
              child: SaveStar(
                label: phrase.phrase,
                saved: saved,
                size: 44,
                onTap: () => ref.read(savedResourcesProvider.notifier).toggle(phrase.id),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(phrase.bangla, style: AppText.small.copyWith(color: AppColors.ink)),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ExampleRow(
            text: phrase.example,
            italic: true,
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
            listenLabel: 'Hear ${phrase.phrase}',
            onListen: () => ref.read(speechProvider).say(phrase.speakText),
          ),
        ),
      ],
    ),
  );
}
