import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';

/// A level check in progress. The token is the only way back into a check
/// taken before login; it stays in memory and is used to claim the result
/// after sign-in.
class CheckSession {
  const CheckSession(this.id, this.token);

  final String id;
  final String token;
}

/// What the server asks for next.
sealed class CheckStep {
  const CheckStep();
}

class CheckDone extends CheckStep {
  const CheckDone();
}

/// One item, without its answer: the server scores every answer.
class CheckItem extends CheckStep {
  const CheckItem({required this.id, required this.section, required this.index, required this.total, required this.content});

  factory CheckItem.fromJson(Map<String, dynamic> j) {
    final item = Map<String, dynamic>.from(j['item'] as Map);
    return CheckItem(
      id: item['id'] as String,
      section: j['section'] as String,
      index: j['index'] as int,
      total: j['total'] as int,
      content: item,
    );
  }

  final String id;

  /// "grammar", "listening", "speaking" or "writing".
  final String section;

  /// 1-based position in the section, of [total].
  final int index;
  final int total;
  final Map<String, dynamic> content;

  String _s(String k) => (content[k] ?? '') as String;
  int _i(String k, int fallback) => (content[k] as num?)?.toInt() ?? fallback;

  List<String> get options => [for (final o in (content['options'] as List? ?? const [])) '$o'];

  // Grammar: before ___ after.
  String get before => _s('before');
  String get after => _s('after');

  // Listening: a question about a clip read aloud.
  String get question => _s('question');
  String get script => _s('script');

  /// Server path of the recorded clip (`/audio/listening/...`), or null to read [script] with device speech.
  String? get audioUrl => content['audioUrl'] as String?;

  // Speaking.
  String get prompt => _s('prompt');
  int get maxSeconds => _i('maxSeconds', 45);

  // Writing.
  String get task => _s('task');
  int get minWords => _i('minWords', 25);
  int get maxWords => _i('maxWords', 80);
}

/// The server's verdict.
class CheckResult {
  const CheckResult({
    required this.overall,
    required this.levelLabel,
    required this.rangeLow,
    required this.rangeHigh,
    required this.sections,
    required this.estimates,
  });

  factory CheckResult.fromJson(Map<String, dynamic> j) {
    final s = Map<String, dynamic>.from(j['sections'] as Map);
    final range = Map<String, dynamic>.from(j['range'] as Map);
    return CheckResult(
      overall: (j['overall'] as num).toInt(),
      levelLabel: j['levelLabel'] as String,
      rangeLow: range['low'] as String,
      rangeHigh: range['high'] as String,
      sections: {
        for (final k in ['grammar', 'listening', 'speaking', 'writing']) k: (s[k] as num?)?.toInt(),
      },
      estimates: [
        for (final e in (j['estimates'] as List? ?? const []))
          if (LearningMode.values.any((m) => m.name == e['mode']))
            (LearningMode.values.byName(e['mode'] as String), (e['score'] as num).toInt(), e['levelLabel'] as String),
      ],
    );
  }

  /// 0..100.
  final int overall;

  /// "B1", or "Band 6.5" for IELTS.
  final String levelLabel;
  final String rangeLow;
  final String rangeHigh;

  /// Section scores 0..100; null when skipped.
  final Map<String, int?> sections;

  /// Rough levels in the other modes: (mode, score, label).
  final List<(LearningMode, int, String)> estimates;
}

/// The level-check service. Public: works before login.
abstract class LevelCheckApi {
  Future<CheckSession> start(LearningMode mode, {bool beginner = false});
  Future<CheckStep> next(CheckSession s);

  /// `answer` is one of {choice}, {notSure: true}, {seconds}, {skip: true}, {text}.
  Future<void> answer(CheckSession s, String itemId, Map<String, Object> answer);
  Future<CheckResult> complete(CheckSession s);
  Future<CheckResult> result(CheckSession s);
}

class HttpLevelCheckApi implements LevelCheckApi {
  HttpLevelCheckApi(this._api);

  final ApiClient _api;

  Map<String, String> _auth(CheckSession s) => {'x-assessment-token': s.token};

  @override
  Future<CheckSession> start(LearningMode mode, {bool beginner = false}) async {
    final d = await _api.post('/assessments', body: {'mode': mode.name, 'beginner': beginner}) as Map;
    return CheckSession(d['id'] as String, d['token'] as String);
  }

  @override
  Future<CheckStep> next(CheckSession s) async {
    final d = Map<String, dynamic>.from(await _api.post('/assessments/${s.id}/next-item', headers: _auth(s)) as Map);
    return d['done'] == true ? const CheckDone() : CheckItem.fromJson(d);
  }

  @override
  Future<void> answer(CheckSession s, String itemId, Map<String, Object> answer) =>
      _api.post('/assessments/${s.id}/responses', body: {'itemId': itemId, 'answer': answer}, headers: _auth(s));

  @override
  Future<CheckResult> complete(CheckSession s) async =>
      CheckResult.fromJson(Map<String, dynamic>.from(await _api.post('/assessments/${s.id}/complete', headers: _auth(s)) as Map));

  @override
  Future<CheckResult> result(CheckSession s) async =>
      CheckResult.fromJson(Map<String, dynamic>.from(await _api.get('/assessments/${s.id}/results', headers: _auth(s)) as Map));
}

final levelCheckApiProvider = Provider<LevelCheckApi>((ref) => HttpLevelCheckApi(ref.watch(apiClientProvider)));
