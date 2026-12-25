import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'resource_cards.dart';
import 'resources_api.dart';
import 'resources_widgets.dart';

/// Resources tab ("Your Library"): today's pick (a word, phrase or past mistake chosen
/// by the server) and the library itself. Everything comes from `/resources`.
class ResourcesScreen extends ConsumerStatefulWidget {
  const ResourcesScreen({super.key});

  @override
  ConsumerState<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends ConsumerState<ResourcesScreen> {
  /// The engine's picks carousel is built but hidden for now.
  static const _showPicks = false;

  final _search = TextEditingController();
  Timer? _debounce;
  String _q = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _q = v.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final hub = ref.watch(resourcesHubProvider);
    final data = hub.value;
    return SafeArea(
      bottom: false,
      child: PhoneFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TabHeader(
              name: 'Your Library',
              trailing: _SavedButton(count: data?.counts.saved ?? 0),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 10, AppSpace.screenX, 10),
              child: _SearchField(controller: _search, onChanged: _onSearch),
            ),
            Expanded(
              child: _q.isNotEmpty
                  ? _SearchResults(q: _q)
                  : data == null
                  ? LoadState(error: hub.error, onRetry: hub.hasError ? () => ref.invalidate(resourcesHubProvider) : null)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 24),
                      children: [
                        if (_showPicks && data.picks.isNotEmpty) ...[_Picks(picks: data.picks), const SizedBox(height: 14)],
                        if (data.todayPick ?? (data.wordOfTheDay == null ? null : TodayPick(word: data.wordOfTheDay)) case final pick?) ...[
                          _TodayCard(pick: pick),
                          const SizedBox(height: 24),
                        ],
                        Semantics(header: true, child: Text('Library', style: AppText.title)),
                        const SizedBox(height: 10),
                        _LibraryGrid(counts: data.counts),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedButton extends StatelessWidget {
  const _SavedButton({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Saved items, $count',
    excludeSemantics: true,
    child: Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.border, width: 1.5),
      ),
      child: InkWell(
        onTap: () => context.push(Routes.saved),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(AppIconPaths.bookmark, size: 18, color: AppColors.primaryInk, fill: AppColors.primaryInk, strokeWidth: 2.2),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.ink, height: 1.2),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 50,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border, width: 1.5),
    ),
    child: Row(
      children: [
        AppIcon(AppIconPaths.search, size: 20, color: AppColors.subtle, strokeWidth: 2.4),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            style: AppText.body.copyWith(height: 1.2),
            decoration: InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              hintText: 'Search words and phrases',
              hintStyle: AppText.body.copyWith(color: AppColors.subtle, height: 1.2),
              semanticCounterText: '',
            ),
          ),
        ),
      ],
    ),
  );
}

/// The recommendation engine's picks, one illustrated card per page.
class _Picks extends StatefulWidget {
  const _Picks({required this.picks});

  final List<ResourcePick> picks;

  @override
  State<_Picks> createState() => _PicksState();
}

class _PicksState extends State<_Picks> {
  int _page = 0;

  static (String, Color) _art(String topic) => switch (topic) {
    'Meetings' => ('meeting', AppColors.accentViolet),
    'Email' => ('email', AppColors.accentPink),
    'Interviews' => ('interview', AppColors.accentBlue),
    'Presentations' => ('presentation', AppColors.accentAmber),
    'Phone calls' => ('call', AppColors.accentTeal),
    'Small talk' => ('small_talk', AppColors.accentTeal),
    _ => ('phrase', AppColors.accentViolet),
  };

  @override
  Widget build(BuildContext context) {
    final picks = widget.picks;
    return Column(
      children: [
        SizedBox(
          height: 150,
          child: PageView.builder(
            itemCount: picks.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) {
              final p = picks[i];
              final (art, color) = _art(p.topic);
              final target = '${p.phrases ? Routes.phrases : Routes.vocabulary}?topic=${Uri.encodeComponent(p.topic)}';
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Semantics(
                  button: true,
                  label: 'Recommended: ${p.title}. ${p.reason}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => context.push(target),
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(LibraryCard.radius + 2),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color.lerp(color, Colors.white, 0.12)!, Color.lerp(color, Colors.black, 0.25)!],
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 16, 4, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Recommended',
                                      style: AppText.small.copyWith(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    p.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.title.copyWith(color: Colors.white, fontSize: 19, height: 1.2),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    p.reason,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.small.copyWith(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.85)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 130,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(0, 18, 12, 18),
                              child: SvgPicture.asset('assets/illustrations/rec_$art.svg', fit: BoxFit.contain),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (picks.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < picks.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page ? AppColors.primaryInk : AppColors.tint300,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Today's pick: a word, a phrase or a past mistake, chosen on the server.
class _TodayCard extends ConsumerWidget {
  const _TodayCard({required this.pick});

  final TodayPick pick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showBangla = ref.watch(onboardingProvider.select((o) => o.language)) == NativeLanguage.bangla;
    final (label, color) = pick.mistake != null
        ? ('Look back at a mistake', AppColors.accentPink)
        : pick.phrase != null
        ? ('Phrase for today', AppColors.accentAmber)
        : ('Word for today', AppColors.accentViolet);

    Widget eyebrow(List<Widget> actions) => Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.readable(color), letterSpacing: 0.3),
          ),
        ),
        ...actions,
      ],
    );

    Widget note(String text) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: AppColors.tint50, borderRadius: BorderRadius.circular(14)),
        child: Text(text, style: AppText.small.copyWith(color: AppColors.ink, height: 1.4)),
      ),
    );

    List<Widget> listenAndSave(String id, String name, bool server, String speak) {
      final saved = ref.watch(savedResourcesProvider.select((m) => m[id] ?? server));
      return [
        IconButton(
          tooltip: 'Hear $name',
          onPressed: () => ref.read(speechProvider).say(speak),
          icon: AppIcon(AppIconPaths.speaker, size: 20, color: AppColors.primaryInk, strokeWidth: 2.3),
        ),
        SaveStar(
          label: name,
          saved: saved,
          size: 44,
          onTap: () => toggleSaved(context, ref, id, server: server),
        ),
      ];
    }

    final List<Widget> body;
    if (pick.mistake case final m?) {
      body = [
        eyebrow(const [SizedBox(height: 44)]),
        Text(
          m.before,
          style: AppText.body.copyWith(
            color: AppColors.muted,
            decoration: TextDecoration.lineThrough,
            decorationColor: AppColors.red.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Text(m.after, style: AppText.title.copyWith(fontSize: 20, height: 1.3)),
        ),
        if (m.why.isNotEmpty) ...[const SizedBox(height: 10), note(m.why)],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(onPressed: () => context.push(Routes.mistakes), child: const Text('See all mistakes')),
        ),
      ];
    } else if (pick.phrase case final p?) {
      body = [
        eyebrow(listenAndSave(p.id, p.phrase, p.saved, p.speakText)),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Text(p.phrase, style: AppText.h1.copyWith(fontSize: 26, height: 1.15)),
        ),
        const SizedBox(height: 6),
        Text(p.meaning, style: AppText.body.copyWith(height: 1.4)),
        if (showBangla && p.bangla.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(p.bangla, style: AppText.body.copyWith(color: AppColors.amberText)),
        ],
        if (p.example.isNotEmpty) ...[const SizedBox(height: 10), note(p.example)],
      ];
    } else {
      final w = pick.word!;
      body = [
        eyebrow(listenAndSave(w.id, w.word, w.saved, w.speakText)),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 10,
          runSpacing: 2,
          children: [
            Text(w.word, style: AppText.h1.copyWith(fontSize: 28, height: 1.1)),
            Text('${w.ipa} · ${w.partOfSpeech}', style: AppText.small.copyWith(height: 1.6)),
          ],
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Text(w.meaning, style: AppText.body.copyWith(height: 1.4)),
        ),
        if (showBangla && w.bangla.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(w.bangla, style: AppText.body.copyWith(color: AppColors.amberText)),
        ],
        if (w.example.isNotEmpty) ...[const SizedBox(height: 10), note(w.example)],
      ];
    }
    return LibraryCard(
      color: color,
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: body),
    );
  }
}

/// Vocabulary, Phrases, Listening and Reading two by two, Review Mistakes across the bottom.
class _LibraryGrid extends StatelessWidget {
  const _LibraryGrid({required this.counts});

  final ResourceCounts counts;

  @override
  Widget build(BuildContext context) {
    // Listening and Reading are shown as upcoming until their recordings and scenarios are on the server.
    Widget tile(String icon, Color color, String name, String sub, {String? route}) => LibraryCard(
      color: color,
      label: route == null ? '$name, upcoming' : '$name, $sub',
      onTap: route == null ? null : () => context.push(route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GradientTile(icon: icon, color: color, size: 42),
              const SizedBox(width: 8),
              if (route == null)
                Flexible(
                  child: Align(
                    alignment: Alignment.topRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.soft(color), borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          'Upcoming',
                          style: AppText.small.copyWith(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.readable(color)),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(name, style: AppText.body.copyWith(fontWeight: FontWeight.w900, height: 1.2)),
          const SizedBox(height: 2),
          Text(sub, style: AppText.small.copyWith(fontSize: 12.5, height: 1.3)),
        ],
      ),
    );

    Widget pair(Widget a, Widget b) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ],
      ),
    );

    return Column(
      children: [
        pair(
          tile(AppIconPaths.book, AppColors.accentTeal, 'Vocabulary', '${counts.words} words for work', route: Routes.vocabulary),
          tile(AppIconPaths.chat, AppColors.accentAmber, 'Phrases', '${counts.phrases} phrases and idioms', route: Routes.phrases),
        ),
        const SizedBox(height: 12),
        pair(
          tile(AppIconPaths.headphones, AppColors.accentBlue, 'Listening', 'Recorded talks at work'),
          tile(AppIconPaths.reading, AppColors.accentViolet, 'Reading', 'Real work scenarios'),
        ),
        const SizedBox(height: 12),
        LibraryCard(
          color: AppColors.accentPink,
          label: 'Review mistakes, ${counts.mistakes} to review',
          onTap: () => context.push(Routes.mistakes),
          child: Row(
            children: [
              const GradientTile(icon: AppIconPaths.review, color: AppColors.accentPink, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Review Mistakes', style: AppText.body.copyWith(fontWeight: FontWeight.w900, height: 1.2)),
                    const SizedBox(height: 2),
                    Text(
                      counts.mistakes == 0 ? 'Your past mistakes show up here' : '${counts.mistakes} to look back on',
                      style: AppText.small.copyWith(fontSize: 12.5, height: 1.3),
                    ),
                  ],
                ),
              ),
              AppIcon(AppIconPaths.chev, size: 18, color: AppColors.faint, strokeWidth: 2.2),
            ],
          ),
        ),
      ],
    );
  }
}

/// Search across words and phrases on the server.
class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.q});

  final String q;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ResourceQuery(q: q);
    final words = ref.watch(wordsProvider(query));
    final phrases = ref.watch(phrasesProvider(query));
    if (words.isLoading || phrases.isLoading) return const LoadState();
    final error = words.error ?? phrases.error;
    if (error != null) {
      return LoadState(
        error: error,
        onRetry: () {
          ref.invalidate(wordsProvider(query));
          ref.invalidate(phrasesProvider(query));
        },
      );
    }
    final w = words.value ?? const [];
    final p = phrases.value ?? const [];
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 24),
      children: [
        if (w.isEmpty && p.isEmpty) EmptyNote('Nothing matches “$q” yet. Try a word like “meeting”.'),
        for (final x in w) ...[WordCard(word: x), const SizedBox(height: 10)],
        for (final x in p) ...[PhraseCard(phrase: x), const SizedBox(height: 10)],
      ],
    );
  }
}
