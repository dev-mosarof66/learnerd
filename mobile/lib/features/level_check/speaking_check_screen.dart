import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/widgets.dart';
import 'level_check_state.dart';
import 'level_check_widgets.dart';

const _micPath = AppIconPaths.mic;
const _recRed = Color(0xFFC9302C);
const _recEdge = Color(0xFF8F1F1C);

/// Level check step 3: answer two prompts out loud.
class SpeakingCheckScreen extends ConsumerStatefulWidget {
  const SpeakingCheckScreen({super.key});

  @override
  ConsumerState<SpeakingCheckScreen> createState() => _SpeakingCheckScreenState();
}

class _SpeakingCheckScreenState extends ConsumerState<SpeakingCheckScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  Timer? _timer;
  int _seconds = 0;
  bool _recording = false;

  /// An answer is recorded and ready to send.
  bool _recorded = false;

  /// True while an answer is on its way to the server.
  bool _sending = false;

  int get _maxSeconds => ref.read(levelCheckProvider).item?.maxSeconds ?? 45;

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  void _toggle() => _recording ? _stop() : _start();

  void _start() {
    // TODO(speech): record the audio and send it for scoring. The server
    // scores the answer's length for now.
    setState(() {
      _recording = true;
      _seconds = 0;
      _recorded = false;
    });
    _pulse.repeat(reverse: true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _seconds++);
      if (_seconds >= _maxSeconds) _stop();
    });
  }

  void _stop() {
    _timer?.cancel();
    _pulse.stop();
    _pulse.value = 0;
    setState(() {
      _recording = false;
      _recorded = true;
    });
  }

  void _next() => _send({'seconds': _seconds});

  /// "I can't speak right now": the server skips the rest of speaking.
  void _skip() {
    _timer?.cancel();
    _pulse.stop();
    setState(() => _recording = false);
    _send({'skip': true});
  }

  Future<void> _send(Map<String, Object> answer) async {
    setState(() => _sending = true);
    final ok = await runCheckCall(context, () => ref.read(levelCheckProvider.notifier).answer(answer));
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (ok) {
        _seconds = 0;
        _recorded = false;
      }
    });
    if (ok) goToNextCheckStep(context, ref, Routes.checkSpeaking);
  }

  @override
  Widget build(BuildContext context) {
    final item = ref.watch(levelCheckProvider).item;
    if (item == null || item.section != 'speaking') return const CheckLoading();
    final time = '0:${_seconds.toString().padLeft(2, '0')}';
    final hint = _recording
        ? 'Listening… tap to stop'
        : _recorded
        ? 'Got it! Tap the mic to try again'
        : 'Tap the mic and speak for up to ${item.maxSeconds} seconds';

    return LevelCheckFrame(
      step: 3,
      fraction: (item.index - 1) / item.total,
      eyebrow: 'Speaking · ${item.index} of ${item.total}',
      title: 'Answer out loud',
      bottom: [
        ChunkyButton(label: 'Continue', onPressed: _recorded && !_recording && !_sending ? _next : null),
        const SizedBox(height: 8),
        LinkAction("I can't speak right now", onPressed: _sending ? () {} : _skip),
      ],
      children: [
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 0),
              child: Sora(mood: SoraMood.happy, width: 82, height: 116),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: AppCard(
                  child: Text(item.prompt, style: AppText.body.copyWith(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 48),
        Center(
          child: SizedBox(
            width: 150,
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, _) => Transform.scale(
                    scale: 1 + _pulse.value * 0.06,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _recording ? _recRed.withValues(alpha: 0.16) : AppColors.primary.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  toggled: _recording,
                  label: _recording ? 'Stop recording' : 'Start recording',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: _sending ? null : _toggle,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 112,
                      height: 112,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _recording ? _recRed : AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: _recording ? _recEdge : AppColors.primaryEdge, offset: const Offset(0, 6))],
                      ),
                      child: AppIcon(_micPath, size: 44, color: _recording ? Colors.white : AppColors.onBrand, strokeWidth: 2.2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Column(
            children: [
              Text(
                time,
                textAlign: TextAlign.center,
                style: AppText.h1.copyWith(fontSize: 22, color: _recording ? _recRed : AppColors.ink),
              ),
              const SizedBox(height: 16),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: AppText.small.copyWith(fontSize: 15, color: _recorded && !_recording ? AppColors.green : AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
