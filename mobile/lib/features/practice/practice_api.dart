import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../state/auth_session.dart';

/// A work situation to practise. Ids match the server's.
enum Situation {
  meeting('meeting', 'Meeting', 'Give updates and share ideas'),
  interview('interview', 'Interview', 'Answer common questions'),
  clientEmail('client_email', 'Client email', 'Write clear, polite emails'),
  presentation('presentation', 'Presentation', 'Present your work'),
  phoneCall('phone_call', 'Phone call', 'Handle calls with confidence'),
  smallTalk('small_talk', 'Small talk', 'Chat before and after work');

  const Situation(this.id, this.title, this.blurb);

  final String id;
  final String title;
  final String blurb;

  static Situation? fromId(String? id) => values.where((s) => s.id == id).firstOrNull;
}

/// One suggestion from the recommendation engine.
@immutable
class Recommendation {
  const Recommendation({required this.id, required this.kind, required this.title, required this.reason, this.situation, this.route});

  factory Recommendation.fromJson(Map<String, dynamic> j) => Recommendation(
    id: j['id'] as String,
    kind: j['kind'] as String,
    title: j['title'] as String,
    reason: j['reason'] as String? ?? '',
    situation: Situation.fromId(j['situation'] as String?),
    route: j['route'] as String?,
  );

  final String id;

  /// "situation", "lesson", "phrase", "polish" or "check".
  final String kind;
  final String title;
  final String reason;
  final Situation? situation;
  final String? route;
}

/// What the engine suggests for Home, plus the skills it worked from.
@immutable
class Recommendations {
  const Recommendations({this.skills, this.focus, this.levelLabel, this.nextCheckInDays, this.items = const []});

  factory Recommendations.fromJson(Map<String, dynamic> j) {
    final s = j['skills'] as Map?;
    return Recommendations(
      skills: s == null ? null : {for (final e in s.entries) e.key as String: (e.value as num?)?.toInt()},
      focus: j['focus'] as String?,
      levelLabel: j['levelLabel'] as String?,
      nextCheckInDays: (j['nextCheckInDays'] as num?)?.toInt(),
      items: [for (final i in (j['items'] as List? ?? const [])) Recommendation.fromJson(Map<String, dynamic>.from(i as Map))],
    );
  }

  /// grammar, listening, speaking, writing: 0..100, null when skipped. Null with no level check.
  final Map<String, int?>? skills;

  /// The skill to work on most, e.g. "speaking".
  final String? focus;
  final String? levelLabel;
  final int? nextCheckInDays;
  final List<Recommendation> items;
}

/// A polished work message and what changed.
@immutable
class Polished {
  const Polished({required this.text, required this.changes});

  factory Polished.fromJson(Map<String, dynamic> j) => Polished(
    text: j['polished'] as String,
    changes: [
      for (final c in (j['changes'] as List? ?? const []))
        (before: (c as Map)['before'] as String, after: c['after'] as String, why: c['why'] as String),
    ],
  );

  final String text;
  final List<({String before, String after, String why})> changes;
}

/// Phrases and a model dialogue for one situation.
@immutable
class SituationPack {
  const SituationPack({required this.situation, required this.intro, required this.phrases, required this.dialogue});

  factory SituationPack.fromJson(Situation s, Map<String, dynamic> j) => SituationPack(
    situation: s,
    intro: j['intro'] as String? ?? '',
    phrases: [
      for (final p in (j['phrases'] as List? ?? const []))
        (phrase: (p as Map)['phrase'] as String, meaning: p['meaning'] as String? ?? '', bangla: p['bangla'] as String? ?? ''),
    ],
    dialogue: [for (final d in (j['dialogue'] as List? ?? const [])) (you: (d as Map)['speaker'] == 'you', line: d['line'] as String)],
  );

  final Situation situation;
  final String intro;
  final List<({String phrase, String meaning, String bangla})> phrases;
  final List<({bool you, String line})> dialogue;
}

/// Home suggestions and the practice tools on the server.
abstract class PracticeApi {
  Future<Recommendations> recommendations(AuthSession session);

  /// [tone] is "polite", "direct" or "friendly".
  Future<Polished> polish(AuthSession session, String text, {String tone = 'polite'});
  Future<SituationPack> situation(AuthSession session, Situation situation);
}

class HttpPracticeApi implements PracticeApi {
  HttpPracticeApi(this._api);

  final ApiClient _api;

  static Map<String, dynamic> _map(Object? d) => Map<String, dynamic>.from(d! as Map);

  @override
  Future<Recommendations> recommendations(AuthSession session) async =>
      Recommendations.fromJson(_map(await _api.get('/home/recommendations', headers: session.headers)));

  @override
  Future<Polished> polish(AuthSession session, String text, {String tone = 'polite'}) async =>
      Polished.fromJson(_map(await _api.post('/practice/polish', headers: session.headers, body: {'text': text, 'tone': tone})));

  @override
  Future<SituationPack> situation(AuthSession session, Situation situation) async =>
      SituationPack.fromJson(situation, _map(await _api.get('/practice/situations/${situation.id}', headers: session.headers)));
}

final practiceApiProvider = Provider<PracticeApi>((ref) => HttpPracticeApi(ref.watch(apiClientProvider)));

/// Home's suggestions; null when signed out. Reloads when the account changes.
final recommendationsProvider = FutureProvider<Recommendations?>((ref) async {
  if (ref.watch(accountIdProvider) == null) return null;
  final api = ref.read(practiceApiProvider);
  return ref.read(authSessionProvider.notifier).run(api.recommendations);
}, retry: (_, _) => null);

/// One situation's pack, loaded when its screen opens.
final situationPackProvider = FutureProvider.autoDispose.family<SituationPack, Situation>((ref, s) {
  final api = ref.read(practiceApiProvider);
  return ref.read(authSessionProvider.notifier).run((session) => api.situation(session, s));
}, retry: (_, _) => null);
