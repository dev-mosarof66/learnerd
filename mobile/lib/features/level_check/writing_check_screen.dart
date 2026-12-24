import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/widgets.dart';
import 'level_check_state.dart';
import 'level_check_widgets.dart';

/// Fewest words the button accepts (the task's own range is shown as a target).
const _minWords = 10;

/// Level check step 4: a short writing task, set by the server for the mode.
class WritingCheckScreen extends ConsumerStatefulWidget {
  const WritingCheckScreen({super.key});

  @override
  ConsumerState<WritingCheckScreen> createState() => _WritingCheckScreenState();
}

class _WritingCheckScreenState extends ConsumerState<WritingCheckScreen> {
  final _text = TextEditingController();
  int _words = 0;

  /// True while the text is on its way to the server.
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() {
      final w = countWords(_text.text);
      if (w != _words) setState(() => _words = w);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Sends the text; the server scores it and returns the result.
  Future<void> _finish() async {
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    final ok = await runCheckCall(context, () => ref.read(levelCheckProvider.notifier).answer({'text': _text.text}));
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) goToNextCheckStep(context, ref, Routes.checkWriting);
  }

  @override
  Widget build(BuildContext context) {
    final item = ref.watch(levelCheckProvider).item;
    if (item == null || item.section != 'writing') return const CheckLoading();
    final inRange = _words >= item.minWords && _words <= item.maxWords;
    final countStyle = AppText.small.copyWith(fontWeight: FontWeight.w800);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: AppColors.primaryEdge, width: 2),
    );

    return LevelCheckFrame(
      step: 4,
      fraction: (_words / item.minWords).clamp(0.0, 1.0) * 0.9,
      eyebrow: 'Writing · last task',
      title: 'Your writing task',
      bottom: [
        ChunkyButton(label: _sending ? 'Scoring…' : 'Finish the check', onPressed: _words >= _minWords && !_sending ? _finish : null),
      ],
      children: [
        const SizedBox(height: 24),
        AppCard(
          color: AppColors.soft(const Color(0xFFFFF8E6)),
          borderColor: AppColors.soft(const Color(0xFFFFE1A3)),
          child: Text(item.task, style: AppText.body.copyWith(fontSize: 16, height: 1.5)),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text('Your answer', style: AppText.small.copyWith(fontWeight: FontWeight.w900)),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: AppColors.tint300, offset: const Offset(0, 4))],
          ),
          child: TextField(
            controller: _text,
            minLines: 8,
            maxLines: 8,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: AppText.body.copyWith(fontSize: 17, height: 1.5),
            decoration: InputDecoration(
              hintText: 'Start writing…',
              hintStyle: AppText.body.copyWith(fontSize: 17, height: 1.5, color: AppColors.faint),
              contentPadding: const EdgeInsets.all(16),
              enabledBorder: border,
              focusedBorder: border,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Expanded(child: Text('Aim for ${item.minWords} to ${item.maxWords} words', style: countStyle)),
              Semantics(
                liveRegion: true,
                child: Text(
                  _words == 1 ? '1 word' : '$_words words',
                  style: countStyle.copyWith(color: inRange ? AppColors.green : AppColors.muted),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
