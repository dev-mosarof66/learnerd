import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'resources_data.dart';
import 'resources_state.dart';
import 'resources_widgets.dart';

/// Vocabulary list for the active mode, with topic filters and saving.
class VocabularyScreen extends ConsumerStatefulWidget {
  const VocabularyScreen({super.key});

  static const all = 'All';
  static const saved = 'Saved';

  @override
  ConsumerState<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends ConsumerState<VocabularyScreen> {
  String _filter = VocabularyScreen.all;
  String? _open = 'agenda';

  @override
  Widget build(BuildContext context) {
    final lib = ref.watch(resourceLibraryProvider);
    final mode = ref.watch(learnerProvider).activeMode;
    final saved = ref.watch(savedResourcesProvider);
    final chips = [VocabularyScreen.all, ...lib.wordTopics, VocabularyScreen.saved];
    final words = lib.words
        .where(
          (w) => switch (_filter) {
            VocabularyScreen.all => true,
            VocabularyScreen.saved => saved.contains(w.id),
            final t => w.topic == t,
          },
        )
        .toList();

    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ResourcesSubHeader(title: 'Vocabulary', subtitle: '${lib.totalWords} words for ${mode.short} · ${lib.learnedWords} learned'),
              const SizedBox(height: 9),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                  itemCount: chips.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) =>
                      _FilterChip(label: chips[i], selected: chips[i] == _filter, onTap: () => setState(() => _filter = chips[i])),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 2, AppSpace.screenX, 16),
                  children: [
                    for (final w in words) ...[
                      _WordCard(
                        word: w,
                        expanded: _open == w.word,
                        saved: saved.contains(w.id),
                        onToggle: () => setState(() => _open = _open == w.word ? null : w.word),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (words.isEmpty)
                      EmptyNote(
                        _filter == VocabularyScreen.saved
                            ? 'No saved words yet. Tap the star on any word to keep it here.'
                            : 'No words in $_filter yet.',
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 16),
                child: ChunkyButton(label: 'Practise with flashcards', onPressed: () => context.push(Routes.lessonQuestion)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Show $label',
    excludeSemantics: true,
    child: Center(
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.primaryEdge : AppColors.border, width: 2)),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Text(
              label,
              style: AppText.small.copyWith(
                fontWeight: FontWeight.w900,
                color: selected ? AppColors.onBrand : AppColors.muted,
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _WordCard extends ConsumerWidget {
  const _WordCard({required this.word, required this.expanded, required this.saved, required this.onToggle});

  final ResourceWord word;
  final bool expanded;
  final bool saved;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appPrefsProvider).explanationLanguage;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: expanded ? AppColors.tint400 : AppColors.border, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  expanded: expanded,
                  child: InkWell(
                    onTap: onToggle,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 64),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.end,
                              spacing: 8,
                              children: [
                                Text(word.word, style: AppText.title),
                                Text(word.ipa, style: AppText.small.copyWith(fontSize: 13, height: 1.4)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(word.meaning, style: AppText.small.copyWith(height: 1.35)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: SaveStar(label: word.word, saved: saved, onTap: () => ref.read(savedResourcesProvider.notifier).toggle(word.id)),
              ),
            ],
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TagChip(word.partOfSpeech, color: AppColors.primaryInk, background: AppColors.tint100),
                      const SizedBox(width: 6),
                      TagChip(word.topic, color: const Color(0xFF0F8C7E), background: AppColors.soft(const Color(0xFFE3F5F2))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(lang, style: AppText.eyebrow.copyWith(color: AppColors.muted, letterSpacing: 0.6)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(word.bangla, style: AppText.body)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ExampleRow(
                    text: word.example,
                    listenLabel: 'Hear ${word.word}',
                    onListen: () => ref.read(speechProvider).say(word.speakText),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
