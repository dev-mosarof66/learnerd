import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/widgets.dart';
import 'resource_cards.dart';
import 'resources_api.dart';
import 'resources_widgets.dart';

/// Words for work, filtered by topic. Opens on `?topic=` when a pick sent the learner here.
class VocabularyScreen extends ConsumerStatefulWidget {
  const VocabularyScreen({super.key, this.topic});

  final String? topic;

  static const all = 'All';

  @override
  ConsumerState<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends ConsumerState<VocabularyScreen> {
  String? _filter;

  @override
  Widget build(BuildContext context) {
    final filter = _filter ??= widget.topic ?? routeParam(context, 'topic') ?? VocabularyScreen.all;
    final topics = ref.watch(resourcesHubProvider).value?.topics ?? const <String>[];
    final query = ResourceQuery(topic: filter == VocabularyScreen.all ? null : filter);
    final words = ref.watch(wordsProvider(query));
    final list = words.value ?? const <ResourceWord>[];

    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ResourcesSubHeader(
                title: 'Vocabulary',
                subtitle: words.hasValue
                    ? '${list.length} words${filter == VocabularyScreen.all ? ' for work' : ' for $filter'}'
                    : 'Words for work',
              ),
              const SizedBox(height: 9),
              TopicChips(
                labels: [VocabularyScreen.all, ...topics, if (!topics.contains(filter) && filter != VocabularyScreen.all) filter],
                selected: filter,
                onSelected: (t) => setState(() => _filter = t),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: words.hasValue
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 2, AppSpace.screenX, 24),
                        children: [
                          for (final (i, w) in list.indexed) ...[WordCard(word: w, initiallyOpen: i == 0), const SizedBox(height: 10)],
                          if (list.isEmpty) EmptyNote('No words in $filter yet.'),
                        ],
                      )
                    : LoadState(error: words.error, onRetry: words.hasError ? () => ref.invalidate(wordsProvider(query)) : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
