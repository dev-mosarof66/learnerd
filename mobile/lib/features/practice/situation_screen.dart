import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/widgets/widgets.dart';
import 'practice_api.dart';

/// Prepare for a work situation: key phrases with Bangla meanings, then a
/// short model conversation to read through.
class SituationScreen extends ConsumerWidget {
  const SituationScreen({super.key, required this.situation});

  final Situation situation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pack = ref.watch(situationPackProvider(situation));
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              TopBar(title: situation.title),
              Expanded(
                child: pack.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(AppSpace.screenX),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          e is ApiException ? e.message : "Couldn't load this practice.",
                          textAlign: TextAlign.center,
                          style: AppText.body,
                        ),
                        const SizedBox(height: 16),
                        RetryButton(onPressed: () => ref.invalidate(situationPackProvider(situation))),
                      ],
                    ),
                  ),
                  data: (p) => ListView(
                    padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 24),
                    children: [
                      Text(p.intro.isEmpty ? situation.blurb : p.intro, style: AppText.small.copyWith(fontSize: 15)),
                      const SizedBox(height: 20),
                      Text('Key phrases', style: AppText.title),
                      const SizedBox(height: 8),
                      for (final ph in p.phrases)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ph.phrase, style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w800)),
                                if (ph.meaning.isNotEmpty) ...[const SizedBox(height: 4), Text(ph.meaning, style: AppText.small)],
                                if (ph.bangla.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(ph.bangla, style: AppText.small.copyWith(color: AppColors.primaryInk)),
                                ],
                              ],
                            ),
                          ),
                        ),
                      if (p.dialogue.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text('Practice conversation', style: AppText.title),
                        const SizedBox(height: 4),
                        Text('Read your lines out loud.', style: AppText.small),
                        const SizedBox(height: 10),
                        for (final d in p.dialogue) _Bubble(you: d.you, line: d.line),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.you, required this.line});

  final bool you;
  final String line;

  @override
  Widget build(BuildContext context) => Align(
    alignment: you ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 290),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: you ? AppColors.primary : AppColors.surface,
        border: you ? null : Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            you ? 'You' : 'Them',
            style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800, color: you ? AppColors.onBrand : AppColors.muted),
          ),
          const SizedBox(height: 2),
          Text(line, style: AppText.body.copyWith(fontSize: 15, color: you ? AppColors.onBrand : AppColors.ink)),
        ],
      ),
    ),
  );
}
