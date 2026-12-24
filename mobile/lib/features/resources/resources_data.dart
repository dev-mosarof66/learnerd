import 'package:flutter/material.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_icon.dart';

/// Resources content: words, grammar rules, phrases and topic tiles.
///
/// Everything here is picked per learning mode. Until the backend serves it
/// (`GET /resources/{mode}/words`, `/rules`, `/phrases`, `/tiles`), every
/// mode falls back to the demo Professional library below. Field names match
/// the planned API payloads so a `fromJson` can be added without UI changes.

// ───────────────────────── Vocabulary ─────────────────────────

@immutable
class ResourceWord {
  const ResourceWord({
    required this.word,
    required this.ipa,
    required this.partOfSpeech,
    required this.meaning,
    required this.bangla,
    required this.example,
    required this.topic,
  });

  final String word;
  final String ipa;
  final String partOfSpeech;
  final String meaning;
  final String bangla;

  /// Example sentence, with curly quotes as shown in the design.
  final String example;

  /// Topic filter label, e.g. "Meetings".
  final String topic;

  /// Stable id for saving.
  String get id => 'word:$word';

  /// Text for text-to-speech: the word, then the example without quotes.
  String get speakText => '$word. ${example.replaceAll(RegExp('[“”]'), '')}';
}

// ───────────────────────── Grammar rules ─────────────────────────

enum RuleStatus {
  fresh('New'),
  practising('Practising'),
  learned('Learned');

  const RuleStatus(this.label);

  final String label;

  Color get color => switch (this) {
    fresh => AppColors.dark ? const Color(0xFF7DA7FF) : const Color(0xFF2563EB),
    practising => AppColors.amberText,
    learned => AppColors.greenDark,
  };

  Color get background => switch (this) {
    fresh => AppColors.soft(const Color(0xFFE8EFFE)),
    practising => AppColors.amberBg,
    learned => AppColors.greenBg,
  };
}

@immutable
class GrammarRule {
  const GrammarRule({
    required this.name,
    required this.hint,
    required this.status,
    required this.explanation,
    required this.form,
    required this.correct,
    required this.wrong,
    required this.bangla,
  });

  final String name;
  final String hint;
  final RuleStatus status;
  final String explanation;

  /// The pattern pill, e.g. "Could you + verb …?".
  final String form;
  final String correct;
  final String wrong;

  /// Short tip in the learner's explanation language.
  final String bangla;

  String get id => 'rule:$name';
}

// ───────────────────────── Phrases ─────────────────────────

/// Where a phrase fits.
enum PhraseUsage {
  casual('Casual'),
  work('Work'),
  both('Both');

  const PhraseUsage(this.label);

  final String label;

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

/// The three tabs on the Phrases screen. [key] is the `?tab=` query value.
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
  const Phrase({required this.phrase, required this.meaning, required this.bangla, required this.example, required this.usage});

  final String phrase;
  final String meaning;
  final String bangla;
  final String example;
  final PhraseUsage usage;

  String get id => 'phrase:$phrase';

  String get speakText => example.replaceAll(RegExp('[“”]'), '');
}

// ───────────────────────── Topic tiles ─────────────────────────

enum ResourceTarget { vocabulary, grammarRules, phrases }

@immutable
class ResourceTile {
  const ResourceTile({
    required this.name,
    required this.sub,
    required this.icon,
    required this.color,
    required this.tint,
    required this.target,
    this.phraseTab,
  });

  final String name;
  final String sub;
  final String icon;
  final Color color;
  final Color tint;
  final ResourceTarget target;

  /// Which Phrases tab to open, when [target] is phrases.
  final PhraseKind? phraseTab;

  /// The route to push for this tile.
  String get location => switch (target) {
    ResourceTarget.vocabulary => Routes.vocabulary,
    ResourceTarget.grammarRules => Routes.grammarRules,
    ResourceTarget.phrases => phraseTab == null ? Routes.phrases : '${Routes.phrases}?tab=${phraseTab!.key}',
  };

  bool matches(String q) => q.isEmpty || '$name $sub'.toLowerCase().contains(q);
}

// ───────────────────────── Library (one per mode) ─────────────────────────

@immutable
class ResourceLibrary {
  const ResourceLibrary({
    required this.wordOfTheDay,
    required this.words,
    required this.wordTopics,
    required this.totalWords,
    required this.learnedWords,
    required this.rules,
    required this.rulesSubtitle,
    required this.totalRules,
    required this.learnedRules,
    required this.phrases,
    required this.tiles,
    required this.footnote,
  });

  final ResourceWord wordOfTheDay;
  final List<ResourceWord> words;

  /// Topic chips shown between "All" and "Saved".
  final List<String> wordTopics;
  final int totalWords;
  final int learnedWords;

  final List<GrammarRule> rules;
  final String rulesSubtitle;
  final int totalRules;
  final int learnedRules;

  final Map<PhraseKind, List<Phrase>> phrases;
  final List<ResourceTile> tiles;
  final String footnote;
}

/// Library for [mode]. TODO(api): load from `GET /resources/{mode}`.
ResourceLibrary resourceLibraryFor(LearningMode mode) => professionalLibrary;

const _words = [
  ResourceWord(
    word: 'agenda',
    ipa: '/əˈdʒen.də/',
    partOfSpeech: 'noun',
    meaning: 'A list of things to discuss at a meeting.',
    bangla: 'আলোচ্যসূচি',
    example: '“Let’s stick to the agenda.”',
    topic: 'Meetings',
  ),
  ResourceWord(
    word: 'follow up',
    ipa: '/ˌfɒl.əʊ ˈʌp/',
    partOfSpeech: 'verb',
    meaning: 'To contact someone again about something.',
    bangla: 'পরে আবার খোঁজ নেওয়া',
    example: '“I’ll follow up by email tomorrow.”',
    topic: 'Emails',
  ),
  ResourceWord(
    word: 'deadline',
    ipa: '/ˈded.laɪn/',
    partOfSpeech: 'noun',
    meaning: 'The latest time by which something must be done.',
    bangla: 'শেষ সময়সীমা',
    example: '“Can we move the deadline to Friday?”',
    topic: 'Office',
  ),
  ResourceWord(
    word: 'attach',
    ipa: '/əˈtætʃ/',
    partOfSpeech: 'verb',
    meaning: 'To add a file to an email.',
    bangla: 'সংযুক্ত করা',
    example: '“I’ve attached the report.”',
    topic: 'Emails',
  ),
  ResourceWord(
    word: 'postpone',
    ipa: '/pəʊstˈpəʊn/',
    partOfSpeech: 'verb',
    meaning: 'To move something to a later time.',
    bangla: 'স্থগিত করা',
    example: '“We need to postpone the meeting.”',
    topic: 'Meetings',
  ),
  ResourceWord(
    word: 'colleague',
    ipa: '/ˈkɒl.iːɡ/',
    partOfSpeech: 'noun',
    meaning: 'A person you work with.',
    bangla: 'সহকর্মী',
    example: '“My colleague will join the call.”',
    topic: 'Office',
  ),
  ResourceWord(
    word: 'minutes',
    ipa: '/ˈmɪn.ɪts/',
    partOfSpeech: 'noun',
    meaning: 'Written notes of what was said at a meeting.',
    bangla: 'সভার কার্যবিবরণী',
    example: '“Who is taking the minutes today?”',
    topic: 'Meetings',
  ),
];

const _rules = [
  GrammarRule(
    name: 'Polite requests',
    hint: 'Could you / Would you …?',
    status: RuleStatus.fresh,
    explanation: 'At work, a plain order can sound rude. Start a request with “Could you” or “Would you mind”.',
    form: 'Could you + verb …?',
    correct: '“Could you send me the file?”',
    wrong: '“Send me the file.”',
    bangla: 'অফিসে অনুরোধ করতে Could you দিয়ে শুরু করুন।',
  ),
  GrammarRule(
    name: 'Third person -s',
    hint: 'He works · She sends',
    status: RuleStatus.practising,
    explanation: 'With he, she or it in the present simple, add -s to the verb.',
    form: 'he / she / it + verb-s',
    correct: '“She works in sales.”',
    wrong: '“She work in sales.”',
    bangla: 'he/she/it এর পরে verb এ -s যোগ করুন।',
  ),
  GrammarRule(
    name: 'Present perfect for updates',
    hint: 'I’ve sent it',
    status: RuleStatus.practising,
    explanation: 'Use it for news that matters now. With a finished time like “yesterday”, use the past simple.',
    form: 'have / has + past participle',
    correct: '“I’ve sent the invoice.”',
    wrong: '“I have sent it yesterday.”',
    bangla: 'এখনকার খবরের জন্য have/has + V3।',
  ),
  GrammarRule(
    name: 'A, an and the',
    hint: 'I have a meeting',
    status: RuleStatus.learned,
    explanation: 'Use a or an before one thing you mention for the first time.',
    form: 'a / an + singular noun',
    correct: '“I have a meeting at 3.”',
    wrong: '“I have meeting at 3.”',
    bangla: 'একটি জিনিসের আগে a/an বসান।',
  ),
  GrammarRule(
    name: 'Passive voice in reports',
    hint: 'It was completed',
    status: RuleStatus.fresh,
    explanation: 'Use the passive when the action matters more than who did it.',
    form: 'was / were + past participle',
    correct: '“The project was completed on time.”',
    wrong: '“The project completed on time.”',
    bangla: 'কে করেছে তার চেয়ে কাজটি জরুরি হলে passive।',
  ),
];

const _phrases = {
  PhraseKind.daily: [
    Phrase(
      phrase: 'How’s it going?',
      meaning: 'A friendly way to say hello.',
      bangla: 'কেমন চলছে?',
      example: '“Hey Rafi, how’s it going?”',
      usage: PhraseUsage.casual,
    ),
    Phrase(
      phrase: 'Sorry, could you say that again?',
      meaning: 'Ask someone to repeat.',
      bangla: 'দুঃখিত, আবার বলবেন?',
      example: '“Sorry, could you say that again? The line is bad.”',
      usage: PhraseUsage.both,
    ),
    Phrase(
      phrase: 'Let me get back to you.',
      meaning: 'I will answer you later.',
      bangla: 'আমি পরে জানাচ্ছি।',
      example: '“Good question. Let me get back to you.”',
      usage: PhraseUsage.work,
    ),
    Phrase(
      phrase: 'I’m running late.',
      meaning: 'I will arrive later than planned.',
      bangla: 'আমার দেরি হচ্ছে।',
      example: '“I’m running late, start without me.”',
      usage: PhraseUsage.both,
    ),
    Phrase(
      phrase: 'No worries.',
      meaning: 'It’s fine, don’t worry.',
      bangla: 'কোনো সমস্যা নেই।',
      example: '“No worries, I’ll wait.”',
      usage: PhraseUsage.casual,
    ),
  ],
  PhraseKind.idioms: [
    Phrase(
      phrase: 'Touch base',
      meaning: 'Make brief contact with someone.',
      bangla: 'যোগাযোগ করা',
      example: '“Let’s touch base on Monday.”',
      usage: PhraseUsage.work,
    ),
    Phrase(
      phrase: 'On the same page',
      meaning: 'Agree or understand things the same way.',
      bangla: 'একমত হওয়া',
      example: '“Are we all on the same page?”',
      usage: PhraseUsage.work,
    ),
    Phrase(
      phrase: 'Call it a day',
      meaning: 'Stop working for today.',
      bangla: 'আজকের মতো শেষ করা',
      example: '“It’s seven. Let’s call it a day.”',
      usage: PhraseUsage.both,
    ),
    Phrase(
      phrase: 'Break the ice',
      meaning: 'Start a friendly conversation.',
      bangla: 'জড়তা কাটানো',
      example: '“He told a joke to break the ice.”',
      usage: PhraseUsage.both,
    ),
    Phrase(
      phrase: 'A piece of cake',
      meaning: 'Very easy.',
      bangla: 'খুব সহজ',
      example: '“The test was a piece of cake.”',
      usage: PhraseUsage.casual,
    ),
  ],
  PhraseKind.verbs: [
    Phrase(
      phrase: 'Set up',
      meaning: 'Arrange or organise something.',
      bangla: 'আয়োজন করা',
      example: '“Can you set up a call for Friday?”',
      usage: PhraseUsage.work,
    ),
    Phrase(
      phrase: 'Look into',
      meaning: 'Find out more about a problem.',
      bangla: 'খতিয়ে দেখা',
      example: '“I’ll look into it today.”',
      usage: PhraseUsage.work,
    ),
    Phrase(
      phrase: 'Run out of',
      meaning: 'Have none left.',
      bangla: 'ফুরিয়ে যাওয়া',
      example: '“We ran out of time.”',
      usage: PhraseUsage.both,
    ),
    Phrase(
      phrase: 'Put off',
      meaning: 'Move to a later time.',
      bangla: 'পিছিয়ে দেওয়া',
      example: '“Don’t put off the report.”',
      usage: PhraseUsage.both,
    ),
    Phrase(
      phrase: 'Figure out',
      meaning: 'Understand or solve something.',
      bangla: 'বুঝে ওঠা',
      example: '“I can’t figure out this form.”',
      usage: PhraseUsage.both,
    ),
  ],
};

final _tiles = [
  ResourceTile(
    name: 'Vocabulary',
    sub: '420 words · meanings',
    icon: AppIconPaths.book,
    color: const Color(0xFF00796D),
    tint: AppColors.soft(const Color(0xFFDDFDF9)),
    target: ResourceTarget.vocabulary,
  ),
  ResourceTile(
    name: 'Grammar rules',
    sub: '18 rules for work',
    icon: AppIconPaths.list,
    color: const Color(0xFF2563EB),
    tint: AppColors.soft(const Color(0xFFE8EFFE)),
    target: ResourceTarget.grammarRules,
  ),
  ResourceTile(
    name: 'Idioms & phrases',
    sub: '120 in daily use',
    icon: AppIconPaths.chat,
    color: const Color(0xFFE8590C),
    tint: AppColors.soft(const Color(0xFFFFF0E6)),
    target: ResourceTarget.phrases,
    phraseTab: PhraseKind.idioms,
  ),
  ResourceTile(
    name: 'Daily phrases',
    sub: '150 ready to say',
    icon: AppIconPaths.sun,
    color: const Color(0xFFE08600),
    tint: AppColors.soft(const Color(0xFFFFF3D6)),
    target: ResourceTarget.phrases,
    phraseTab: PhraseKind.daily,
  ),
  ResourceTile(
    name: 'Phrasal verbs',
    sub: '80 common ones',
    icon: AppIconPaths.swap,
    color: const Color(0xFF0F8C7E),
    tint: AppColors.soft(const Color(0xFFE3F5F2)),
    target: ResourceTarget.phrases,
    phraseTab: PhraseKind.verbs,
  ),
  ResourceTile(
    name: 'Pronunciation',
    sub: '44 sounds · audio',
    icon: AppIconPaths.mic,
    color: const Color(0xFFD6336C),
    tint: AppColors.soft(const Color(0xFFFDE8EF)),
    target: ResourceTarget.vocabulary,
  ),
  ResourceTile(
    name: 'Common mistakes',
    sub: '35 for Bangla speakers',
    icon: AppIconPaths.alert,
    color: const Color(0xFFE5484D),
    tint: AppColors.soft(const Color(0xFFFDECEC)),
    target: ResourceTarget.grammarRules,
  ),
  ResourceTile(
    name: 'Emails & meetings',
    sub: '24 templates',
    icon: AppIconPaths.mail,
    color: const Color(0xFF00796D),
    tint: AppColors.soft(const Color(0xFFDDFDF9)),
    target: ResourceTarget.phrases,
  ),
];

/// Demo library for the Professional mode (matches the design).
final professionalLibrary = ResourceLibrary(
  wordOfTheDay: const ResourceWord(
    word: 'deadline',
    ipa: '/ˈded.laɪn/',
    partOfSpeech: 'noun',
    meaning: 'The latest time by which something must be done.',
    bangla: 'শেষ সময়সীমা',
    example: '“Can we move the deadline to Friday?”',
    topic: 'Office',
  ),
  words: _words,
  wordTopics: const ['Meetings', 'Emails', 'Office'],
  totalWords: 420,
  learnedWords: 318,
  rules: _rules,
  rulesSubtitle: 'Rules that matter at work',
  totalRules: 18,
  learnedRules: 6,
  phrases: _phrases,
  tiles: _tiles,
  footnote: 'Resources follow your mode. Switch to Everyday and you get casual phrases and everyday rules instead.',
);
