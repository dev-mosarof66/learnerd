import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/session.dart';
import 'resources_data.dart';

/// The active mode's resource library.
final resourceLibraryProvider = Provider<ResourceLibrary>((ref) => resourceLibraryFor(ref.watch(learnerProvider).activeMode));

/// Ids of saved words, rules and phrases (see `ResourceWord.id`, `Phrase.id`).
/// Shared by the Resources tab and its inner screens.
/// TODO(api): sync with `GET/PUT /resources/saved`.
class SavedResourcesNotifier extends Notifier<Set<String>> {
  /// Demo: items saved earlier from content not in this demo library.
  static const savedElsewhere = 11;

  @override
  Set<String> build() => const {'word:deadline'};

  bool isSaved(String id) => state.contains(id);

  void toggle(String id) => state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
}

final savedResourcesProvider = NotifierProvider<SavedResourcesNotifier, Set<String>>(SavedResourcesNotifier.new);

/// Number shown on the Resources "saved" button.
final savedCountProvider = Provider<int>((ref) => SavedResourcesNotifier.savedElsewhere + ref.watch(savedResourcesProvider).length);
