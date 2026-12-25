import 'package:learnerd/features/auth/auth_api.dart';
import 'package:learnerd/features/resources/resources_api.dart';

/// A stand-in for `/resources` in tests and screenshots: a small library kept in memory.
class FakeResourcesApi implements ResourcesApi {
  FakeResourcesApi({this.mistakeList = const []});

  final List<Mistake> mistakeList;
  final saved = <String>{'word:deadline'};

  static const topics = ['Meetings', 'Email', 'Interviews', 'Presentations', 'Phone calls', 'Small talk', 'Negotiation', 'Office life'];

  static const _words = [
    ResourceWord(
      id: 'word:agenda',
      word: 'agenda',
      ipa: '/əˈdʒendə/',
      partOfSpeech: 'noun',
      meaning: 'A list of things to discuss in a meeting',
      bangla: 'আলোচ্যসূচি',
      example: '“Let’s stick to the agenda.”',
      topic: 'Meetings',
    ),
    ResourceWord(
      id: 'word:deadline',
      word: 'deadline',
      ipa: '/ˈdedlaɪn/',
      partOfSpeech: 'noun',
      meaning: 'The latest time something must be done',
      bangla: 'শেষ সময়সীমা',
      example: '“The deadline is Friday at noon.”',
      topic: 'Office life',
    ),
    ResourceWord(
      id: 'word:attach',
      word: 'attach',
      ipa: '/əˈtætʃ/',
      partOfSpeech: 'verb',
      meaning: 'To add a file to an email',
      bangla: 'সংযুক্ত করা',
      example: '“I’ve attached the report.”',
      topic: 'Email',
    ),
  ];

  static const _phrases = [
    Phrase(
      id: 'phrase:hows-it-going',
      phrase: 'How’s it going?',
      meaning: 'A friendly hello',
      bangla: 'কেমন চলছে?',
      example: '“Hi Sam, how’s it going?”',
      usage: PhraseUsage.both,
      kind: PhraseKind.daily,
      topic: 'Small talk',
    ),
    Phrase(
      id: 'phrase:touch-base',
      phrase: 'Touch base',
      meaning: 'Talk briefly to catch up',
      bangla: 'সংক্ষেপে যোগাযোগ করা',
      example: '“Let’s touch base on Monday.”',
      usage: PhraseUsage.work,
      kind: PhraseKind.idioms,
      topic: 'Meetings',
    ),
    Phrase(
      id: 'phrase:look-into',
      phrase: 'Look into',
      meaning: 'Find out more about something',
      bangla: 'খতিয়ে দেখা',
      example: '“I’ll look into it today.”',
      usage: PhraseUsage.work,
      kind: PhraseKind.verbs,
      topic: 'Office life',
    ),
  ];

  ResourceWord _w(ResourceWord w) => ResourceWord(
    id: w.id,
    word: w.word,
    ipa: w.ipa,
    partOfSpeech: w.partOfSpeech,
    meaning: w.meaning,
    bangla: w.bangla,
    example: w.example,
    topic: w.topic,
    saved: saved.contains(w.id),
  );

  Phrase _p(Phrase p) => Phrase(
    id: p.id,
    phrase: p.phrase,
    meaning: p.meaning,
    bangla: p.bangla,
    example: p.example,
    usage: p.usage,
    kind: p.kind,
    topic: p.topic,
    saved: saved.contains(p.id),
  );

  bool _match(String text, String? q) => q == null || q.isEmpty || text.toLowerCase().contains(q.toLowerCase());

  @override
  Future<ResourcesHub> hub(AuthSession session) async => ResourcesHub(
    wordOfTheDay: _w(_words[0]),
    phraseOfTheDay: _p(_phrases[0]),
    picks: const [
      ResourcePick(
        id: 'pick-meetings',
        title: 'Phrases for meetings',
        reason: 'Speaking is your lowest skill',
        topic: 'Meetings',
        phrases: true,
      ),
      ResourcePick(id: 'pick-email', title: 'Words for emails', reason: 'Clear emails in seconds', topic: 'Email', phrases: false),
    ],
    counts: ResourceCounts(words: 48, daily: 40, idioms: 12, verbs: 12, mistakes: mistakeList.length, saved: saved.length),
    topics: topics,
  );

  @override
  Future<List<ResourceWord>> words(AuthSession session, ResourceQuery query) async => [
    for (final w in _words)
      if ((query.topic == null || w.topic == query.topic) &&
          (!query.saved || saved.contains(w.id)) &&
          _match('${w.word} ${w.meaning}', query.q))
        _w(w),
  ];

  @override
  Future<List<Phrase>> phrases(AuthSession session, ResourceQuery query) async => [
    for (final p in _phrases)
      if ((query.kind == null || p.kind == query.kind) &&
          (query.topic == null || p.topic == query.topic) &&
          (!query.saved || saved.contains(p.id)) &&
          _match('${p.phrase} ${p.meaning}', query.q))
        _p(p),
  ];

  @override
  Future<void> setSaved(AuthSession session, String id, bool on) async => on ? saved.add(id) : saved.remove(id);

  @override
  Future<List<Mistake>> mistakes(AuthSession session) async => mistakeList;
}
