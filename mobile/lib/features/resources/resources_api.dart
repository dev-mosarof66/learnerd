import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../state/auth_session.dart';

/// Resources content, saved items and past mistakes, all from `/resources` on the server.

// ───────────────────────── Words ─────────────────────────

@immutable
class ResourceWord {
  const ResourceWord({
    required this.id,
    required this.word,
    required this.ipa,
    required this.partOfSpeech,
    required this.meaning,
    required this.bangla,
    required this.example,
    required this.topic,
    this.saved = false,
  });

  factory ResourceWord.fromJson(Map<String, dynamic> j) => ResourceWord(
    id: j['id'] as String,
    word: j['word'] as String,
    ipa: j['ipa'] as String? ?? '',
    partOfSpeech: j['partOfSpeech'] as String? ?? '',
    meaning: j['meaning'] as String? ?? '',
    bangla: j['bangla'] as String? ?? '',
    example: j['example'] as String? ?? '',
    topic: j['topic'] as String? ?? '',
    saved: j['saved'] == true,
  );

  /// e.g. `word:deadline`.
  final String id;
  final String word;
  final String ipa;
  final String partOfSpeech;
  final String meaning;
  final String bangla;
  final String example;
  final String topic;

  /// As the server last said; [savedResourcesProvider] holds changes made since.
  final bool saved;

  /// Text for text-to-speech: the word, then the example without quotes.
  String get speakText => '$word. ${example.replaceAll(RegExp('[“”]'), '')}';
}

// ───────────────────────── Phrases ─────────────────────────

/// Where a phrase fits.
enum PhraseUsage {
  casual('Casual'),
  work('Work'),
  both('Both');

  const PhraseUsage(this.label);

  final String label;

  static PhraseUsage fromName(String? n) => values.firstWhere((u) => u.name == n, orElse: () => both);

  Color get color => switch (this) {
    casual => AppColors.dark ? const Color(0xFFFF8A4C) : const Color(0xFFE8590C),
    work => AppColors.dark ? const Color(0xFF3CC4B2) : const Color(0xFF0F8C7E),
    both => AppColors.primaryLight,
  };

  Color get background => switch (this) {
    casual => AppColors.soft(const Color(0xFFFFF0E6)),
    work => AppColors.soft(const Color(0xFFE3F5F2)),
    both => AppColors.tint100,
  };
}

/// The three tabs on the Phrases screen. [key] is the server's `kind` and the `?tab=` value.
enum PhraseKind {
  daily('daily', 'Daily'),
  idioms('idioms', 'Idioms'),
  verbs('verbs', 'Phrasal verbs');

  const PhraseKind(this.key, this.label);

  final String key;
  final String label;

  static PhraseKind fromKey(String? key) => PhraseKind.values.firstWhere((k) => k.key == key, orElse: () => PhraseKind.daily);
}

@immutable
class Phrase {
  const Phrase({
    required this.id,
    required this.phrase,
    required this.meaning,
    required this.bangla,
    required this.example,
    required this.usage,
    required this.kind,
    required this.topic,
    this.saved = false,
  });

  factory Phrase.fromJson(Map<String, dynamic> j) => Phrase(
    id: j['id'] as String,
    phrase: j['phrase'] as String,
    meaning: j['meaning'] as String? ?? '',
    bangla: j['bangla'] as String? ?? '',
    example: j['example'] as String? ?? '',
    usage: PhraseUsage.fromName(j['usage'] as String?),
    kind: PhraseKind.fromKey(j['kind'] as String?),
    topic: j['topic'] as String? ?? '',
    saved: j['saved'] == true,
  );

  final String id;
  final String phrase;
  final String meaning;
  final String bangla;
  final String example;
  final PhraseUsage usage;
  final PhraseKind kind;
  final String topic;
  final bool saved;

  String get speakText => example.replaceAll(RegExp('[“”]'), '');
}

// ───────────────────────── Hub, picks, mistakes ─────────────────────────

/// A suggestion from the recommendation engine, pointing at a topic.
@immutable
class ResourcePick {
  const ResourcePick({required this.id, required this.title, required this.reason, required this.topic, required this.phrases});

  factory ResourcePick.fromJson(Map<String, dynamic> j) => ResourcePick(
    id: j['id'] as String,
    title: j['title'] as String,
    reason: j['reason'] as String? ?? '',
    topic: j['topic'] as String? ?? '',
    phrases: j['target'] != 'words',
  );

  final String id;
  final String title;
  final String reason;
  final String topic;

  /// Opens the phrase list when true, otherwise the word list.
  final bool phrases;
}

@immutable
class ResourceCounts {
  const ResourceCounts({this.words = 0, this.daily = 0, this.idioms = 0, this.verbs = 0, this.mistakes = 0, this.saved = 0});

  factory ResourceCounts.fromJson(Map<String, dynamic>? j) => ResourceCounts(
    words: (j?['words'] as num?)?.toInt() ?? 0,
    daily: (j?['daily'] as num?)?.toInt() ?? 0,
    idioms: (j?['idioms'] as num?)?.toInt() ?? 0,
    verbs: (j?['verbs'] as num?)?.toInt() ?? 0,
    mistakes: (j?['mistakes'] as num?)?.toInt() ?? 0,
    saved: (j?['saved'] as num?)?.toInt() ?? 0,
  );

  final int words;
  final int daily;
  final int idioms;
  final int verbs;
  final int mistakes;
  final int saved;

  int get phrases => daily + idioms + verbs;
}

/// The top card: one word, phrase or past mistake chosen for today by the server.
@immutable
class TodayPick {
  const TodayPick({this.word, this.phrase, this.mistake});

  static TodayPick? fromJson(Map<String, dynamic>? j) {
    if (j == null) return null;
    Map<String, dynamic>? m(String k) => j[k] == null ? null : Map<String, dynamic>.from(j[k] as Map);
    final pick = switch (j['type']) {
      'word' when m('word') != null => TodayPick(word: ResourceWord.fromJson(m('word')!)),
      'phrase' when m('phrase') != null => TodayPick(phrase: Phrase.fromJson(m('phrase')!)),
      'mistake' when m('mistake') != null => TodayPick(mistake: Mistake.fromJson(m('mistake')!)),
      _ => null,
    };
    return pick;
  }

  final ResourceWord? word;
  final Phrase? phrase;
  final Mistake? mistake;
}

/// The Resources tab in one call.
@immutable
class ResourcesHub {
  const ResourcesHub({
    required this.wordOfTheDay,
    required this.phraseOfTheDay,
    this.todayPick,
    required this.picks,
    required this.counts,
    required this.topics,
  });

  factory ResourcesHub.fromJson(Map<String, dynamic> j) => ResourcesHub(
    wordOfTheDay: j['wordOfTheDay'] == null ? null : ResourceWord.fromJson(Map<String, dynamic>.from(j['wordOfTheDay'] as Map)),
    phraseOfTheDay: j['phraseOfTheDay'] == null ? null : Phrase.fromJson(Map<String, dynamic>.from(j['phraseOfTheDay'] as Map)),
    todayPick: TodayPick.fromJson(j['todayPick'] == null ? null : Map<String, dynamic>.from(j['todayPick'] as Map)),
    picks: [for (final p in (j['picks'] as List? ?? const [])) ResourcePick.fromJson(Map<String, dynamic>.from(p as Map))],
    counts: ResourceCounts.fromJson(j['counts'] == null ? null : Map<String, dynamic>.from(j['counts'] as Map)),
    topics: [for (final t in (j['topics'] as List? ?? const [])) t as String],
  );

  final ResourceWord? wordOfTheDay;
  final Phrase? phraseOfTheDay;

  /// Falls back to the word of the day when the server sends none.
  final TodayPick? todayPick;
  final List<ResourcePick> picks;
  final ResourceCounts counts;
  final List<String> topics;
}

/// Something the learner wrote and how it reads better. Today these come from Polish.
@immutable
class Mistake {
  const Mistake({required this.id, required this.source, required this.before, required this.after, required this.why, this.at});

  factory Mistake.fromJson(Map<String, dynamic> j) => Mistake(
    id: j['id'] as String,
    source: j['source'] as String? ?? '',
    before: j['before'] as String? ?? '',
    after: j['after'] as String? ?? '',
    why: j['why'] as String? ?? '',
    at: DateTime.tryParse(j['createdAt'] as String? ?? '')?.toLocal(),
  );

  final String id;
  final String source;
  final String before;
  final String after;
  final String why;
  final DateTime? at;
}

/// Filters for a word or phrase list.
@immutable
class ResourceQuery {
  const ResourceQuery({this.topic, this.kind, this.q, this.saved = false});

  final String? topic;
  final PhraseKind? kind;
  final String? q;
  final bool saved;

  Map<String, String> get params => {
    'topic': ?topic,
    if (kind != null) 'kind': kind!.key,
    if (q != null && q!.isNotEmpty) 'q': q!,
    if (saved) 'saved': '1',
  };

  @override
  bool operator ==(Object other) =>
      other is ResourceQuery && other.topic == topic && other.kind == kind && other.q == q && other.saved == saved;

  @override
  int get hashCode => Object.hash(topic, kind, q, saved);
}

// ───────────────────────── API ─────────────────────────

abstract class ResourcesApi {
  Future<ResourcesHub> hub(AuthSession session);
  Future<List<ResourceWord>> words(AuthSession session, ResourceQuery query);
  Future<List<Phrase>> phrases(AuthSession session, ResourceQuery query);
  Future<void> setSaved(AuthSession session, String id, bool saved);
  Future<List<Mistake>> mistakes(AuthSession session);
}

class HttpResourcesApi implements ResourcesApi {
  HttpResourcesApi(this._api);

  final ApiClient _api;

  static Map<String, dynamic> _map(Object? d) => Map<String, dynamic>.from(d! as Map);
  static List<Map<String, dynamic>> _list(Object? d) => [for (final e in (d as List? ?? const [])) Map<String, dynamic>.from(e as Map)];

  static String _path(String base, Map<String, String> params) => params.isEmpty ? base : '$base?${Uri(queryParameters: params).query}';

  @override
  Future<ResourcesHub> hub(AuthSession session) async =>
      ResourcesHub.fromJson(_map(await _api.get('/resources', headers: session.headers)));

  @override
  Future<List<ResourceWord>> words(AuthSession session, ResourceQuery query) async => [
    for (final j in _list(await _api.get(_path('/resources/words', query.params), headers: session.headers))) ResourceWord.fromJson(j),
  ];

  @override
  Future<List<Phrase>> phrases(AuthSession session, ResourceQuery query) async => [
    for (final j in _list(await _api.get(_path('/resources/phrases', query.params), headers: session.headers))) Phrase.fromJson(j),
  ];

  @override
  Future<void> setSaved(AuthSession session, String id, bool saved) async {
    final path = '/resources/saved/${Uri.encodeComponent(id)}';
    saved ? await _api.put(path, headers: session.headers) : await _api.delete(path, headers: session.headers);
  }

  @override
  Future<List<Mistake>> mistakes(AuthSession session) async => [
    for (final j in _list(await _api.get('/resources/mistakes', headers: session.headers))) Mistake.fromJson(j),
  ];
}

final resourcesApiProvider = Provider<ResourcesApi>((ref) => HttpResourcesApi(ref.watch(apiClientProvider)));

/// The Resources tab's data; null when signed out.
final resourcesHubProvider = FutureProvider<ResourcesHub?>((ref) async {
  if (ref.watch(accountIdProvider) == null) return null;
  final api = ref.read(resourcesApiProvider);
  return ref.read(authSessionProvider.notifier).run(api.hub);
}, retry: (_, _) => null);

final wordsProvider = FutureProvider.autoDispose.family<List<ResourceWord>, ResourceQuery>((ref, query) {
  final api = ref.read(resourcesApiProvider);
  return ref.read(authSessionProvider.notifier).run((s) => api.words(s, query));
}, retry: (_, _) => null);

final phrasesProvider = FutureProvider.autoDispose.family<List<Phrase>, ResourceQuery>((ref, query) {
  final api = ref.read(resourcesApiProvider);
  return ref.read(authSessionProvider.notifier).run((s) => api.phrases(s, query));
}, retry: (_, _) => null);

final mistakesProvider = FutureProvider.autoDispose<List<Mistake>>((ref) {
  final api = ref.read(resourcesApiProvider);
  return ref.read(authSessionProvider.notifier).run(api.mistakes);
}, retry: (_, _) => null);

/// Saves and un-saves made in this session, by id, on top of what the lists say.
/// The star changes at once; it flips back if the server refuses.
class SavedResourcesNotifier extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() {
    ref.watch(accountIdProvider);
    return const {};
  }

  bool isSaved(String id, {required bool server}) => state[id] ?? server;

  Future<void> toggle(String id, {required bool server}) async {
    final next = !isSaved(id, server: server);
    state = {...state, id: next};
    try {
      final api = ref.read(resourcesApiProvider);
      await ref.read(authSessionProvider.notifier).run((s) => api.setSaved(s, id, next));
      ref.invalidate(resourcesHubProvider);
    } catch (_) {
      if (ref.mounted) state = {...state, id: !next};
      rethrow;
    }
  }
}

final savedResourcesProvider = NotifierProvider<SavedResourcesNotifier, Map<String, bool>>(SavedResourcesNotifier.new);
