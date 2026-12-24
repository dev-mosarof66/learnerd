import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'resources_data.dart';
import 'resources_state.dart';
import 'resources_widgets.dart';

/// Resources tab: an always-open library picked for the active mode.
class ResourcesScreen extends ConsumerStatefulWidget {
  const ResourcesScreen({super.key});

  @override
  ConsumerState<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends ConsumerState<ResourcesScreen> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final learner = ref.watch(learnerProvider);
    final lib = ref.watch(resourceLibraryProvider);
    final q = _q.trim().toLowerCase();
    final tiles = lib.tiles.where((t) => t.matches(q)).toList();
    final wod = lib.wordOfTheDay;
    final wodHit = q.isEmpty || wod.word.contains(q);

    return SafeArea(
      bottom: false,
      child: PhoneFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, 16, 0),
              child: SizedBox(
                height: 60,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(header: true, child: Text('Resources', style: AppText.h1)),
                          const SizedBox(height: 2),
                          Text(
                            'Picked for ${learner.activeMode.short} · ${learner.level}',
                            style: AppText.small,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _SavedButton(count: ref.watch(savedCountProvider)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 10, AppSpace.screenX, 10),
              child: _SearchField(controller: _search, onChanged: (v) => setState(() => _q = v)),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 24),
                children: [
                  if (wodHit) ...[_WordOfTheDay(word: wod), const SizedBox(height: 12)],
                  if (tiles.isNotEmpty) ...[
                    const SectionHeader('Learn by topic'),
                    const SizedBox(height: 12),
                    _TileGrid(tiles: tiles),
                    const SizedBox(height: 12),
                  ],
                  if (tiles.isEmpty && !wodHit) ...[
                    EmptyNote('Nothing matches “${_q.trim()}” yet. Try a word like “meeting”.'),
                    const SizedBox(height: 12),
                  ],
                  FootNote(lib.footnote),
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
        side: BorderSide(color: AppColors.border, width: 2),
      ),
      child: InkWell(
        onTap: () => context.push(Routes.vocabulary),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(AppIconPaths.bookmark, size: 18, color: AppColors.violet, strokeWidth: 2.4),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.violet, height: 1.2),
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
      border: Border.all(color: AppColors.border, width: 2),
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
              hintText: 'Search words, rules, phrases',
              hintStyle: AppText.body.copyWith(color: AppColors.subtle, height: 1.2),
              semanticCounterText: '',
            ),
          ),
        ),
      ],
    ),
  );
}

class _WordOfTheDay extends ConsumerWidget {
  const _WordOfTheDay({required this.word});

  final ResourceWord word;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedResourcesProvider).contains(word.id);
    final lilac = AppColors.tint300;
    final white15 = AppText.body.copyWith(color: Colors.white);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.violetLight, AppColors.violetDeep],
        ),
        boxShadow: [BoxShadow(color: AppColors.violetEdge, offset: const Offset(0, 5))],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -36,
            top: -46,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.08)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('WORD OF THE DAY', style: AppText.eyebrow.copyWith(color: lilac)),
                    ),
                    _GlassButton(
                      label: 'Hear ${word.word}',
                      onTap: () => ref.read(speechProvider).say(word.speakText),
                      child: const AppIcon(AppIconPaths.speaker, size: 20, color: Colors.white, strokeWidth: 2.3),
                    ),
                    const SizedBox(width: 6),
                    _GlassButton(
                      label: saved ? 'Remove ${word.word}' : 'Save ${word.word}',
                      toggled: saved,
                      onTap: () => ref.read(savedResourcesProvider.notifier).toggle(word.id),
                      child: AppIcon(
                        AppIconPaths.star,
                        size: 22,
                        color: Colors.white,
                        strokeWidth: 2.2,
                        fill: saved ? AppColors.yellow : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 10,
                  runSpacing: 2,
                  children: [
                    Text(word.word, style: AppText.display.copyWith(color: Colors.white, height: 1, letterSpacing: 0)),
                    Text('${word.ipa} · ${word.partOfSpeech}', style: AppText.body.copyWith(color: lilac, height: 1.3)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(word.meaning, style: white15.copyWith(height: 1.4)),
                const SizedBox(height: 6),
                Text(word.bangla, style: AppText.body.copyWith(color: const Color(0xFFFFE08A))),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                  child: Text(word.example, style: AppText.small.copyWith(color: Colors.white)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.label, required this.onTap, required this.child, this.toggled});

  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool? toggled;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    toggled: toggled,
    excludeSemantics: true,
    child: Material(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(width: 44, height: 44, child: Center(child: child)),
      ),
    ),
  );
}

class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.tiles});

  final List<ResourceTile> tiles;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < tiles.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _Tile(tile: tiles[i])),
              const SizedBox(width: 10),
              Expanded(child: i + 1 < tiles.length ? _Tile(tile: tiles[i + 1]) : const SizedBox.shrink()),
            ],
          ),
        ),
      ],
    ],
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.tile});

  final ResourceTile tile;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: AppColors.border, offset: const Offset(0, 3))],
      ),
      child: Semantics(
        button: true,
        label: '${tile.name}, ${tile.sub}',
        excludeSemantics: true,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AppColors.border, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push(tile.location),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 100),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(tile.icon, color: tile.color, background: tile.tint, size: 40, iconSize: 22, radius: 12),
                    const SizedBox(height: 8),
                    Text(tile.name, style: AppText.body.copyWith(fontWeight: FontWeight.w900, height: 1.2)),
                    const SizedBox(height: 1),
                    Text(tile.sub, style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800, height: 1.3)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
