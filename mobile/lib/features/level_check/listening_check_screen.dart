import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import 'level_check_api.dart';
import 'level_check_sora.dart';
import 'level_check_state.dart';
import 'level_check_widgets.dart';

const _bars = <double>[10, 18, 26, 14, 30, 22, 12, 28, 34, 20, 14, 26, 18, 10, 24, 30, 16, 22, 12, 18, 26, 14];
const _maxPlays = 3;

/// Level check step 2: listen to a clip and answer.
class ListeningCheckScreen extends ConsumerStatefulWidget {
  const ListeningCheckScreen({super.key});

  @override
  ConsumerState<ListeningCheckScreen> createState() => _ListeningCheckScreenState();
}

class _ListeningCheckScreenState extends ConsumerState<ListeningCheckScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(vsync: this)..addListener(() => setState(() {}));
  int? _picked;
  int _playsLeft = _maxPlays;

  /// True while an answer is on its way to the server.
  bool _sending = false;
  late final Speech _speech;

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechProvider);
  }

  CheckItem get _clip => ref.read(levelCheckProvider).item!;

  /// Rough clip length from its word count (text-to-speech has no duration).
  Duration _length({bool slow = false}) {
    final words = _clip.script.split(RegExp(r'\s+')).length;
    return Duration(milliseconds: (words * 380 * (slow ? 1.6 : 1.0)).round());
  }

  /// Sora's line after "Not sure"; while set, the buttons wait.
  String? _reaction;
  int _shrugs = 0;
  Timer? _shrugTimer;

  @override
  void dispose() {
    _shrugTimer?.cancel();
    _progress.dispose();
    _speech.stop();
    super.dispose();
  }

  /// True while a recorded clip is loading, so a second tap doesn't spend another play.
  bool _loading = false;

  Future<void> _play({bool slow = false}) async {
    if (_progress.isAnimating) {
      _speech.stop();
      _progress.stop();
      setState(() {});
      return;
    }
    if (_playsLeft == 0 || _loading) return;
    setState(() {
      _playsLeft--;
      _loading = true;
    });
    final clip = _clip;
    final url = clip.audioUrl;
    Duration? length;
    if (url != null) {
      length = await _speech.playUrl(ref.read(apiClientProvider).resolve(url).toString(), slow: slow, fallbackText: clip.script);
    } else {
      unawaited(_speech.say(clip.script, slow: slow));
    }
    if (!mounted) return;
    setState(() => _loading = false);
    _progress.duration = (length == null || length == Duration.zero) ? _length(slow: slow) : length;
    _progress.forward(from: 0);
  }

  void _check() => _send({'choice': _picked!});

  /// Sora shrugs and says it's fine, then the next clip comes up.
  /// A "Not sure" counts as not correct.
  void _notSure() {
    _progress.stop();
    final line = notSureLines[_shrugs++ % notSureLines.length];
    setState(() => _reaction = line);
    soraSay(ref, _speech, line);
    _shrugTimer = Timer(const Duration(milliseconds: 1700), () {
      if (!mounted) return;
      setState(() => _reaction = null);
      _send({'notSure': true});
    });
  }

  /// The server scores the answer and picks the next clip.
  Future<void> _send(Map<String, Object> answer) async {
    _speech.stop();
    _progress.stop();
    setState(() => _sending = true);
    final ok = await runCheckCall(context, () => ref.read(levelCheckProvider.notifier).answer(answer));
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (ok) {
        _progress.duration = null;
        _progress.value = 0;
        _picked = null;
        _playsLeft = _maxPlays;
      }
    });
    if (ok) goToNextCheckStep(context, ref, Routes.checkListening);
  }

  static String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final clip = ref.watch(levelCheckProvider).item;
    if (clip == null || clip.section != 'listening') return const CheckLoading();
    final total = _progress.duration ?? _length();
    final elapsed = total * _progress.value;
    final playing = _progress.isAnimating;
    final played = (_progress.value * _bars.length).round();
    final canPlay = playing || _playsLeft > 0;
    final busy = _reaction != null || _sending;

    return LevelCheckFrame(
      step: 2,
      fraction: (clip.index - 1) / clip.total,
      reaction: _reaction,
      eyebrow: 'Listening · ${clip.index} of ${clip.total}',
      title: clip.question,
      bottom: [NotSureRow(onNotSure: busy ? null : _notSure, onCheck: busy || _picked == null ? null : _check)],
      children: [
        const SizedBox(height: 28),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Semantics(
                    button: true,
                    enabled: canPlay,
                    label: playing ? 'Stop the clip' : 'Play the clip',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: canPlay ? _play : null,
                      child: Container(
                        width: 64,
                        height: 64,
                        margin: const EdgeInsets.only(bottom: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: canPlay ? AppColors.primary : AppColors.locked,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: canPlay ? AppColors.primaryEdge : AppColors.soft(const Color(0xFFD9D6E4)),
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: playing
                            ? const AppIcon(AppIconPaths.pause, size: 26, color: AppColors.onBrand, fill: AppColors.onBrand, strokeWidth: 1)
                            : AppIcon(
                                AppIconPaths.play,
                                size: 26,
                                color: canPlay ? AppColors.onBrand : AppColors.faint,
                                fill: canPlay ? AppColors.onBrand : AppColors.faint,
                                strokeWidth: 1,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ExcludeSemantics(
                          child: SizedBox(
                            height: 36,
                            child: ClipRect(
                              child: Row(
                                children: [
                                  for (var i = 0; i < _bars.length; i++)
                                    Container(
                                      width: 4,
                                      height: _bars[i],
                                      margin: const EdgeInsets.only(right: 3),
                                      decoration: BoxDecoration(
                                        color: i < played ? AppColors.primary : AppColors.tint300,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              '${_fmt(elapsed)} / ${_fmt(total)}',
                              style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                            const Spacer(),
                            Text(
                              _playsLeft == 1 ? '1 play left' : '$_playsLeft plays left',
                              style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: _playsLeft > 0 && !playing ? () => _play(slow: true) : null,
                  icon: AppIcon(AppIconPaths.turtle, size: 18, color: AppColors.primaryInk, strokeWidth: 2.4),
                  label: Text(
                    'Play slower',
                    style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.background,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    side: BorderSide(color: AppColors.border, width: 2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
        for (var i = 0; i < clip.options.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          OptionButton(label: clip.options[i], selected: _picked == i, onTap: busy ? () {} : () => setState(() => _picked = i)),
        ],
      ],
    );
  }
}
