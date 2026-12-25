import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/widgets.dart';
import 'resource_cards.dart';
import 'resources_api.dart';
import 'resources_widgets.dart';

/// Everything the learner saved: words and phrases.
class SavedScreen extends ConsumerStatefulWidget {
  const SavedScreen({super.key});

  @override
  ConsumerState<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends ConsumerState<SavedScreen> {
  int _tab = 0;

  static const _query = ResourceQuery(saved: true);

  @override
  Widget build(BuildContext context) {
    final words = ref.watch(wordsProvider(_query));
    final phrases = ref.watch(phrasesProvider(_query));
    final current = _tab == 0 ? words : phrases;
    final count = (words.value?.length ?? 0) + (phrases.value?.length ?? 0);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ResourcesSubHeader(
                title: 'Saved',
                subtitle: words.hasValue && phrases.hasValue ? '$count saved items' : '',
              ),
              const SizedBox(height: 11),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                child: SegmentedTabs(
                  labels: ['Words · ${words.value?.length ?? 0}', 'Phrases · ${phrases.value?.length ?? 0}'],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: !current.hasValue
                    ? LoadState(
                        error: current.error,
                        onRetry: current.hasError
                            ? () => ref.invalidate(_tab == 0 ? wordsProvider(_query) : phrasesProvider(_query))
                            : null,
                      )
                    : ListView(
                        padding: EdgeInsets.fromLTRB(AppSpace.screenX, 2, AppSpace.screenX, 28 + MediaQuery.paddingOf(context).bottom),
                        children: [
                          if (_tab == 0)
                            for (final w in words.value!) ...[WordCard(word: w), const SizedBox(height: 10)]
                          else
                            for (final p in phrases.value!) ...[PhraseCard(phrase: p), const SizedBox(height: 10)],
                          if ((_tab == 0 ? words.value! : phrases.value!).isEmpty)
                            EmptyNote('Nothing saved yet. Tap the save icon on any ${_tab == 0 ? 'word' : 'phrase'} to keep it here.'),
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
