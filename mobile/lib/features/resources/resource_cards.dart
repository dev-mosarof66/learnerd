import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'resources_api.dart';
import 'resources_widgets.dart';

/// Saves or un-saves on the server; the save icon flips back and a note shows if it fails.
Future<void> toggleSaved(BuildContext context, WidgetRef ref, String id, {required bool server}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    await ref.read(savedResourcesProvider.notifier).toggle(id, server: server);
  } on ApiException catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text(e.message)));
  } catch (_) {
    messenger?.showSnackBar(const SnackBar(content: Text('Could not save that. Try again.')));
  }
}

/// A word: tap to open its meaning in Bangla and an example.
class WordCard extends ConsumerStatefulWidget {
  const WordCard({super.key, required this.word, this.initiallyOpen = false});

  final ResourceWord word;
  final bool initiallyOpen;

  @override
  ConsumerState<WordCard> createState() => _WordCardState();
}

class _WordCardState extends ConsumerState<WordCard> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final word = widget.word;
    final saved = ref.watch(savedResourcesProvider.select((m) => m[word.id] ?? word.saved));
    final lang = ref.watch(onboardingProvider.select((o) => o.language)).native;
    return LibraryCard(
      color: AppColors.accentTeal,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  expanded: _open,
                  child: InkWell(
                    onTap: () => setState(() => _open = !_open),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.end,
                            spacing: 8,
                            children: [
                              Text(word.word, style: AppText.title),
                              if (word.ipa.isNotEmpty) Text(word.ipa, style: AppText.small.copyWith(fontSize: 13, height: 1.4)),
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
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: SaveStar(
                  label: word.word,
                  saved: saved,
                  onTap: () => toggleSaved(context, ref, word.id, server: word.saved),
                ),
              ),
            ],
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (word.partOfSpeech.isNotEmpty)
                        TagChip(word.partOfSpeech, color: AppColors.primaryInk, background: AppColors.tint100),
                      if (word.topic.isNotEmpty)
                        TagChip(
                          word.topic,
                          color: AppColors.readable(AppColors.accentTeal),
                          background: AppColors.soft(AppColors.accentTeal),
                        ),
                    ],
                  ),
                  if (word.bangla.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(lang, style: AppText.eyebrow.copyWith(color: AppColors.muted)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(word.bangla, style: AppText.body)),
                      ],
                    ),
                  ],
                  if (word.example.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ExampleRow(
                      text: word.example,
                      listenLabel: 'Hear ${word.word}',
                      onListen: () => ref.read(speechProvider).say(word.speakText),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A phrase, idiom or phrasal verb with its meaning, Bangla and an example to hear.
class PhraseCard extends ConsumerWidget {
  const PhraseCard({super.key, required this.phrase});

  final Phrase phrase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedResourcesProvider.select((m) => m[phrase.id] ?? phrase.saved));
    return LibraryCard(
      color: AppColors.accentAmber,
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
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
                  onTap: () => toggleSaved(context, ref, phrase.id, server: phrase.saved),
                ),
              ),
            ],
          ),
          if (phrase.bangla.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(phrase.bangla, style: AppText.small.copyWith(color: AppColors.ink)),
          ],
          if (phrase.example.isNotEmpty) ...[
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
        ],
      ),
    );
  }
}

/// A row of topic chips ("All", then each topic, then optional extras like "Saved").
class TopicChips extends StatelessWidget {
  const TopicChips({super.key, required this.labels, required this.selected, required this.onSelected});

  final List<String> labels;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
      itemCount: labels.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final label = labels[i];
        final on = label == selected;
        return Semantics(
          button: true,
          selected: on,
          label: 'Show $label',
          excludeSemantics: true,
          child: Center(
            child: Material(
              color: on ? AppColors.primary : AppColors.surface,
              shape: StadiumBorder(side: BorderSide(color: on ? AppColors.primaryEdge : AppColors.border, width: 1.5)),
              child: InkWell(
                onTap: () => onSelected(label),
                customBorder: const StadiumBorder(),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  child: Text(
                    label,
                    style: AppText.small.copyWith(
                      fontWeight: FontWeight.w800,
                      color: on ? AppColors.onBrand : AppColors.muted,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// A query value such as `?topic=` from the current route, when there is a router.
String? routeParam(BuildContext context, String name) {
  if (GoRouter.maybeOf(context) == null) return null;
  return GoRouterState.of(context).uri.queryParameters[name];
}
