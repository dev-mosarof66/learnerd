import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import 'level_check_sora.dart';
import 'level_check_state.dart';
import 'level_check_widgets.dart';

/// Level check step 1: grammar and words (fill the gap).
class GrammarCheckScreen extends ConsumerStatefulWidget {
  const GrammarCheckScreen({super.key});

  @override
  ConsumerState<GrammarCheckScreen> createState() => _GrammarCheckScreenState();
}

class _GrammarCheckScreenState extends ConsumerState<GrammarCheckScreen> {
  int? _picked;

  /// True while an answer is on its way to the server.
  bool _sending = false;

  late final Speech _speech;

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechProvider);
  }

  /// Sora's line after "Not sure"; while set, the buttons wait.
  String? _reaction;
  int _shrugs = 0;
  Timer? _shrugTimer;

  @override
  void dispose() {
    _shrugTimer?.cancel();
    super.dispose();
  }

  void _check() => _send({'choice': _picked!});

  /// Sora shrugs and says it's fine, then the next question comes up.
  /// A "Not sure" counts as not correct.
  void _notSure() {
    final line = notSureLines[_shrugs++ % notSureLines.length];
    setState(() => _reaction = line);
    soraSay(ref, _speech, line);
    _shrugTimer = Timer(const Duration(milliseconds: 1700), () {
      if (!mounted) return;
      setState(() => _reaction = null);
      _send({'notSure': true});
    });
  }

  /// The server scores the answer and picks the next item.
  Future<void> _send(Map<String, Object> answer) async {
    setState(() => _sending = true);
    final ok = await runCheckCall(context, () => ref.read(levelCheckProvider.notifier).answer(answer));
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (ok) _picked = null;
    });
    if (ok) goToNextCheckStep(context, ref, Routes.checkGrammar);
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(levelCheckProvider).item;
    if (q == null || q.section != 'grammar') return const CheckLoading();
    final busy = _reaction != null || _sending;
    final chosen = _picked == null ? null : q.options[_picked!];
    final optionStyle = AppText.body.copyWith(fontSize: 21, height: 1.6, fontWeight: FontWeight.w800);

    Widget option(int i) =>
        OptionButton(label: q.options[i], selected: _picked == i, center: true, onTap: busy ? () {} : () => setState(() => _picked = i));

    return LevelCheckFrame(
      step: 1,
      fraction: (q.index - 1) / q.total,
      reaction: _reaction,
      eyebrow: 'Grammar · ${q.index} of ${q.total}',
      title: 'Choose the word that fits',
      bottom: [NotSureRow(onNotSure: busy ? null : _notSure, onCheck: busy || _picked == null ? null : _check)],
      children: [
        const SizedBox(height: 28),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: Semantics(
            label: '${q.before}${chosen ?? 'blank'}${q.after}',
            excludeSemantics: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: q.before),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 96),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: AppColors.primaryEdge, width: 3)),
                      ),
                      child: Text(
                        chosen ?? ' ',
                        textAlign: TextAlign.center,
                        style: optionStyle.copyWith(color: AppColors.primaryInk, height: 1.35),
                      ),
                    ),
                  ),
                  TextSpan(text: q.after),
                ],
              ),
              style: optionStyle,
            ),
          ),
        ),
        const SizedBox(height: 28),
        Semantics(
          label: 'Answer',
          child: Column(
            children: [
              for (var r = 0; r < q.options.length; r += 2) ...[
                if (r > 0) const SizedBox(height: 8),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: option(r)),
                      const SizedBox(width: 12),
                      Expanded(child: r + 1 < q.options.length ? option(r + 1) : const SizedBox()),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          "Don't know it? Tap Not sure instead of guessing. It helps Sora place you.",
          textAlign: TextAlign.center,
          style: AppText.small,
        ),
      ],
    );
  }
}
