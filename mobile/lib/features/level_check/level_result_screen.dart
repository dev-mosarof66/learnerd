import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'level_check_sora.dart';
import 'level_check_state.dart';

const _demo = demoSectionScores;

const _levelNames = {
  'A1': 'Beginner',
  'A2': 'Elementary',
  'B1': 'Intermediate',
  'B2': 'Upper intermediate',
  'C1': 'Advanced',
  'C2': 'Proficient',
};

/// CEFR bands as used by [levelLabel]: (label, low, high).
const _bands = [('A1', 0, 20), ('A2', 20, 40), ('B1', 40, 60), ('B2', 60, 75), ('C1', 75, 90), ('C2', 90, 101)];

/// Darker text colour for each mode's tag (readable on the mode tint).
const _modeInk = {
  LearningMode.everyday: Color(0xFFC2410C),
  LearningMode.academic: Color(0xFF1D4FC4),
  LearningMode.professional: Color(0xFF0B6B60),
  LearningMode.ielts: Color(0xFFB02A5B),
};

/// Rough offsets between modes, for previews only (the server sends the real estimates).
const _modeOffset = {LearningMode.everyday: 6, LearningMode.academic: -10, LearningMode.professional: 0, LearningMode.ielts: 0};

/// The level-check result. Opens on Sora's drumroll, then reveals the
/// level with confetti, Sora cheering and the Explorer badge for finishing.
class LevelResultScreen extends ConsumerStatefulWidget {
  const LevelResultScreen({super.key});

  @override
  ConsumerState<LevelResultScreen> createState() => _LevelResultScreenState();
}

class _LevelResultScreenState extends ConsumerState<LevelResultScreen> {
  /// The server's score; demo values only when the screen opens without a check (previews).
  int get _score =>
      ref.read(levelCheckProvider).result?.overall ?? ((_demo.grammar + _demo.listening + _demo.speaking + _demo.writing) / 4).round();

  String _label(LearningMode mode) => ref.read(levelCheckProvider).result?.levelLabel ?? levelLabel(mode, _score);

  late final Speech _speech;
  bool _revealed = LevelCheckFx.instant || LevelCheckFx.revealed;
  bool _talking = false;
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(onboardingProvider.notifier).setLevelScore(_score);
    });
    if (!_revealed) {
      // Fetched during the drumroll so Sora can greet the learner by name.
      _greeting = _fetchGreeting();
      _later(300, () => _talk('Drumroll, please!'));
      _later(2600, () {
        LevelCheckFx.revealed = true;
        setState(() => _revealed = true);
        _announce();
      });
    }
  }

  Future<Uint8List?>? _greeting;

  Future<Uint8List?> _fetchGreeting() async {
    final name = ref.read(onboardingProvider).name.trim();
    if (name.isEmpty || !ref.read(appPrefsProvider).sound) return null;
    return ref.read(apiClientProvider).postForBytes('/sora/greeting', body: {'name': name});
  }

  /// "You're B1, Intermediate!" (recorded), then "Great work, Rafi!" (made on the server for the name).
  void _announce() {
    final o = ref.read(onboardingProvider);
    final label = _label(o.mode ?? LearningMode.professional);
    if (label.startsWith('Band')) {
      _talk(_announcement());
      return;
    }
    final level = _talk("You're $label, ${_levelNames[label]}!");
    if (level == Duration.zero) return;
    _later(level.inMilliseconds + 150, () async {
      final bytes = await _greeting;
      if (!mounted) return;
      final length = bytes == null ? null : await _speech.playBytes(bytes);
      if (!mounted) return;
      if (length == null || length == Duration.zero) {
        _talk(o.name.isEmpty ? 'Great work!' : 'Great work, ${o.name}!');
        return;
      }
      setState(() => _talking = true);
      _later(length.inMilliseconds, () => setState(() => _talking = false));
    });
  }

  void _later(int ms, VoidCallback f) => _timers.add(
    Timer(Duration(milliseconds: ms), () {
      if (mounted) f();
    }),
  );

  /// Sora says [line]; returns how long the talking lasts (zero with sound off).
  Duration _talk(String line) {
    final d = soraSay(ref, _speech, line);
    if (d == Duration.zero) return d;
    setState(() => _talking = true);
    _later(d.inMilliseconds, () => setState(() => _talking = false));
    return d;
  }

  /// "You're B1, Intermediate! Great work, Rafi."
  String _announcement() {
    final o = ref.read(onboardingProvider);
    final label = _label(o.mode ?? LearningMode.professional);
    final name = o.name.isEmpty ? '' : ', ${o.name}';
    final level = label.startsWith('Band') ? 'at $label' : '$label, ${_levelNames[label]}';
    return "You're $level! Great work$name.";
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final check = ref.watch(levelCheckProvider);
    final o = ref.watch(onboardingProvider);
    final mode = o.mode ?? LearningMode.professional;
    final score = _score;
    final label = _label(mode);
    final name = o.name.isEmpty ? 'Sam' : o.name;

    final isIelts = mode == LearningMode.ielts;
    final double bar;
    final String progressText;
    final String big;
    final String levelName;
    if (isIelts) {
      big = label.replaceFirst('Band ', '');
      levelName = 'IELTS band';
      bar = score / 100;
      final next = (double.parse(big) + 0.5).clamp(3.5, 9.0);
      progressText = 'On your way to Band ${next.toStringAsFixed(1)}';
    } else {
      big = label;
      levelName = _levelNames[label] ?? '';
      final b = _bands.firstWhere((b) => b.$1 == label);
      bar = ((score - b.$2) / (b.$3 - b.$2)).clamp(0.0, 1.0);
      final idx = _bands.indexOf(b);
      progressText = idx == _bands.length - 1
          ? 'You are at the top level. Keep it sharp!'
          : '${(bar * 100).round()}% of the way through $label, on your way to ${_bands[idx + 1].$1}';
    }

    final sections = sectionScores(check);

    String short(LearningMode m, String l) => m == LearningMode.ielts ? '~${l.replaceFirst('Band ', '')}' : l;
    final estimates = check.result?.estimates;
    final others = estimates != null
        ? [for (final e in estimates) (e.$1, short(e.$1, e.$3))]
        : LearningMode.values.where((m) => m != mode).map((m) {
            final est = (score + _modeOffset[m]! - _modeOffset[mode]!).clamp(0, 100);
            return (m, short(m, levelLabel(m, est)));
          }).toList();

    if (!_revealed) {
      return PopScope(
        canPop: false,
        child: Scaffold(
          body: SafeArea(
            child: PhoneFrame(child: _Drumroll(talking: _talking)),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 12, AppSpace.screenX, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 168,
                        child: Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            const Positioned.fill(child: _Confetti()),
                            TalkingSora(mood: SoraMood.excited, talking: _talking, width: 116, height: 160, label: 'Sora celebrating'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'LEVEL CHECK COMPLETE',
                        textAlign: TextAlign.center,
                        style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 10),
                      Semantics(
                        header: true,
                        child: Text('Great work, $name!', textAlign: TextAlign.center, style: AppText.display.copyWith(fontSize: 28)),
                      ),
                      const SizedBox(height: 18),
                      AppCard(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(color: mode.tint, borderRadius: BorderRadius.circular(8)),
                                    child: Text(
                                      mode.title.toUpperCase(),
                                      style: AppText.eyebrow.copyWith(letterSpacing: 1, color: AppColors.readable(_modeInk[mode]!)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('$score%', style: AppText.small.copyWith(fontWeight: FontWeight.w900)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Semantics(
                              label: 'Your level: $big $levelName',
                              excludeSemantics: true,
                              child: _PopIn(
                                child: Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.end,
                                  spacing: 10,
                                  children: [
                                    Text(big, style: AppText.display.copyWith(fontSize: 48, height: 1.1, color: AppColors.primaryInk)),
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Text(levelName, style: AppText.h2.copyWith(fontSize: 20)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            _GradientBar(value: bar),
                            const SizedBox(height: 6),
                            Text(progressText, style: AppText.small.copyWith(fontSize: 13)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const _ExplorerBadge(),
                      const SizedBox(height: 12),
                      AppCard(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Column(
                          children: [
                            for (var r = 0; r < 4; r += 2) ...[
                              if (r > 0) const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(child: _SectionScore(sections[r].$1, sections[r].$2, sections[r].$3)),
                                  const SizedBox(width: 16),
                                  Expanded(child: _SectionScore(sections[r + 1].$1, sections[r + 1].$2, sections[r + 1].$3)),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          'ESTIMATED LEVEL IN UPCOMING MODES',
                          style: AppText.eyebrow.copyWith(letterSpacing: 1, color: AppColors.muted),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (var i = 0; i < others.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                decoration: BoxDecoration(color: others[i].$1.tint, borderRadius: BorderRadius.circular(14)),
                                child: Column(
                                  children: [
                                    Text(
                                      others[i].$1.short,
                                      style: AppText.small.copyWith(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.readable(_modeInk[others[i].$1]!),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(others[i].$2, style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w900)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 16),
                child: ChunkyButton(
                  label: 'Continue',
                  onPressed: () {
                    ref.read(onboardingProvider.notifier).setLevelScore(score);
                    context.go(Routes.interests);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GradientBar extends StatelessWidget {
  const _GradientBar({required this.value, this.color, this.height = 10, this.label = 'Progress through your level'});

  final double value;

  /// Solid fill; null uses the violet gradient.
  final Color? color;
  final double height;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    value: '${(value * 100).round()}%',
    child: Container(
      height: height,
      decoration: BoxDecoration(color: AppColors.soft(const Color(0xFFE3EEEF)), borderRadius: BorderRadius.circular(height / 2)),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height / 2),
            color: color,
            gradient: color == null ? LinearGradient(colors: [AppColors.primaryLight, AppColors.primaryDeep]) : null,
          ),
        ),
      ),
    ),
  );
}

class _SectionScore extends StatelessWidget {
  const _SectionScore(this.label, this.pct, this.color);

  final String label;

  /// Null when the section was skipped.
  final int? pct;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = AppText.small.copyWith(fontWeight: FontWeight.w800, color: AppColors.ink);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: style)),
            Text(pct == null ? 'Skipped' : '$pct%', style: style.copyWith(color: AppColors.muted)),
          ],
        ),
        const SizedBox(height: 6),
        _GradientBar(value: (pct ?? 0) / 100, color: color, height: 8, label: label),
      ],
    );
  }
}

/// Confetti that bursts out from behind Sora when the level is revealed.
class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce || LevelCheckFx.instant) {
      _burst.value = 1;
    } else if (!_burst.isAnimating && _burst.value == 0) {
      _burst.forward();
    }
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  // (x, y) in the design's 390-wide board relative to the hero area, size, radius-ish shape, colour, rotation.
  static List<(double, double, double, double, Color, double)> get _bits => [
    (70.0, 40.0, 8.0, 16.0, const Color(0xFFFFC23D), 20.0),
    (100.0, 120.0, 10.0, 10.0, AppColors.primary, 0.0),
    (300.0, 30.0, 8.0, 16.0, const Color(0xFFE8590C), -30.0),
    (290.0, 125.0, 9.0, 9.0, const Color(0xFF2BB39E), 0.0),
    (56.0, 168.0, 7.0, 7.0, const Color(0xFFD6336C), 0.0),
    (322.0, 82.0, 7.0, 14.0, const Color(0xFF2563EB), 40.0),
    (130.0, 20.0, 7.0, 7.0, const Color(0xFF2BB39E), 0.0),
    (250.0, 150.0, 8.0, 14.0, const Color(0xFFFFC23D), -50.0),
    (40.0, 95.0, 6.0, 12.0, const Color(0xFF2563EB), 70.0),
    (345.0, 150.0, 8.0, 8.0, const Color(0xFFD6336C), 0.0),
  ];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, c) {
        // Board is 390 wide with 24 padding each side.
        final dx = (c.maxWidth - 342) / 2 - 24;
        final cx = c.maxWidth / 2;
        const cy = 100.0;
        return AnimatedBuilder(
          animation: _burst,
          builder: (context, _) {
            final t = Curves.easeOutBack.transform(_burst.value);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (final b in _bits)
                  Positioned(
                    left: cx + (b.$1 + dx - cx) * t,
                    top: cy + (b.$2 - cy) * t,
                    child: Opacity(
                      opacity: _burst.value.clamp(0.0, 1.0),
                      child: Transform.rotate(
                        angle: (b.$6 + 180 * (1 - _burst.value)) * math.pi / 180,
                        child: Container(
                          width: b.$3,
                          height: b.$4,
                          decoration: BoxDecoration(color: b.$5, borderRadius: BorderRadius.circular(b.$3 == b.$4 ? b.$3 : 3)),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    ),
  );
}

/// The level grows in with a little overshoot.
class _PopIn extends StatelessWidget {
  const _PopIn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = (MediaQuery.maybeDisableAnimationsOf(context) ?? false) || LevelCheckFx.instant;
    if (reduce) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.elasticOut,
      builder: (context, v, child) => Transform.scale(scale: 0.4 + 0.6 * v, alignment: Alignment.bottomLeft, child: child),
      child: child,
    );
  }
}

/// Reward for finishing the check (never for the score).
class _ExplorerBadge extends StatelessWidget {
  const _ExplorerBadge();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Explorer badge earned. Plus 50 XP for finishing the level check.',
    excludeSemantics: true,
    child: AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      color: AppColors.soft(const Color(0xFFFFF8E6)),
      borderColor: AppColors.soft(const Color(0xFFFFE1A3)),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.yellow,
              shape: BoxShape.circle,
              boxShadow: const [BoxShadow(color: AppColors.yellowEdge, offset: Offset(0, 3))],
            ),
            child: const AppIcon(AppIconPaths.trophy, size: 22, color: Color(0xFF5A3B00), strokeWidth: 2.4),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Explorer badge', style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                Text('For finishing your level check', style: AppText.small.copyWith(fontSize: 13)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
            child: Text(
              '+50 XP',
              style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: AppColors.onBrand),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Sora's drumroll before the level shows.
class _Drumroll extends StatefulWidget {
  const _Drumroll({required this.talking});

  final bool talking;

  @override
  State<_Drumroll> createState() => _DrumrollState();
}

class _DrumrollState extends State<_Drumroll> with SingleTickerProviderStateMixin {
  late final AnimationController _dots = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _dots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenX),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('LEVEL CHECK COMPLETE', textAlign: TextAlign.center, style: AppText.eyebrow.copyWith(fontSize: 13, letterSpacing: 1.2)),
        const SizedBox(height: 24),
        TalkingSora(mood: SoraMood.clap, talking: widget.talking, width: 150, height: 196, label: 'Sora drumming'),
        const SizedBox(height: 24),
        const SpeechBubble(text: 'Drumroll, please!', tail: BubbleTail.top, fontSize: 20, center: true),
        const SizedBox(height: 22),
        ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _dots,
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  Transform.translate(
                    offset: Offset(0, -8 * math.max(0, math.sin((_dots.value - i * 0.18) * 2 * math.pi))),
                    child: Container(
                      width: 12,
                      height: 12,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Sora is adding up your answers', textAlign: TextAlign.center, style: AppText.small.copyWith(fontSize: 15)),
      ],
    ),
  );
}
