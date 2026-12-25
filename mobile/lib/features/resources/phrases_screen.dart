import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/widgets.dart';
import 'resource_cards.dart';
import 'resources_api.dart';
import 'resources_widgets.dart';

/// Phrases: Daily / Idioms / Phrasal verbs tabs, with topic chips.
///
/// Opens on `?tab=daily|idioms|verbs` and `?topic=` when given.
class PhrasesScreen extends ConsumerStatefulWidget {
  const PhrasesScreen({super.key, this.initialTab, this.topic});

  final PhraseKind? initialTab;
  final String? topic;

  static const all = 'All';

  @override
  ConsumerState<PhrasesScreen> createState() => _PhrasesScreenState();
}

class _PhrasesScreenState extends ConsumerState<PhrasesScreen> {
  PhraseKind? _tab;
  String? _topic;

  @override
  Widget build(BuildContext context) {
    final tab = _tab ??= widget.initialTab ?? PhraseKind.fromKey(routeParam(context, 'tab'));
    final topic = _topic ??= widget.topic ?? routeParam(context, 'topic') ?? PhrasesScreen.all;
    final topics = ref.watch(resourcesHubProvider).value?.topics ?? const <String>[];
    final query = ResourceQuery(kind: tab, topic: topic == PhrasesScreen.all ? null : topic);
    final phrases = ref.watch(phrasesProvider(query));
    final list = phrases.value ?? const <Phrase>[];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ResourcesSubHeader(title: 'Phrases', subtitle: 'What people really say at work'),
              const SizedBox(height: 11),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
                child: SegmentedTabs(
                  labels: [for (final k in PhraseKind.values) k.label],
                  selected: tab.index,
                  onChanged: (i) => setState(() => _tab = PhraseKind.values[i]),
                ),
              ),
              const SizedBox(height: 10),
              TopicChips(
                labels: [PhrasesScreen.all, ...topics, if (!topics.contains(topic) && topic != PhrasesScreen.all) topic],
                selected: topic,
                onSelected: (t) => setState(() => _topic = t),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: phrases.hasValue
                    ? ListView(
                        padding: EdgeInsets.fromLTRB(AppSpace.screenX, 2, AppSpace.screenX, 28 + MediaQuery.paddingOf(context).bottom),
                        children: [
                          for (final p in list) ...[PhraseCard(phrase: p), const SizedBox(height: 10)],
                          if (list.isEmpty) EmptyNote('No ${tab.label.toLowerCase()} for $topic yet.'),
                        ],
                      )
                    : LoadState(error: phrases.error, onRetry: phrases.hasError ? () => ref.invalidate(phrasesProvider(query)) : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
