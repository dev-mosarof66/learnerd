import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/services/speech.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../../state/auth_session.dart';
import '../auth/sign_in_flow.dart' show showApiError;
import '../auth/flow_layout.dart' show isEditing;
import '../home/home_api.dart';

/// Sora's first line, before a name is typed.
const _intro = "Hi! I'm Sora. I'll be learning English with you.";

/// "morning" (5 to 11), "afternoon" (12 to 16) or "evening" (17 to 4, so
/// late night is still evening) for the learner's local time.
String partOfDay(DateTime now) => switch (now.hour) {
  >= 5 && < 12 => 'morning',
  >= 12 && < 17 => 'afternoon',
  _ => 'evening',
};

/// What Sora says once it knows the learner's name.
String greetingFor(String name, DateTime now) => "Hello $name, good ${partOfDay(now)}! It's a pleasure to meet you.";

/// Asks for the learner's first name. Sora waves, says hello out loud, and
/// greets the learner by name once they have typed it.
class NameScreen extends ConsumerStatefulWidget {
  const NameScreen({super.key});

  @override
  ConsumerState<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends ConsumerState<NameScreen> with SingleTickerProviderStateMixin {
  late final TextEditingController _name = TextEditingController(text: ref.read(onboardingProvider).name);

  /// Sora's talking bounce while a line is being spoken.
  late final AnimationController _talk = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late final Speech _speech = ref.read(speechProvider);
  Timer? _typingPause;
  Timer? _talkEnd;
  String _spokenName = '';

  String get _typed => _name.text.trim();

  String get _line => _typed.isEmpty ? _intro : greetingFor(_typed, DateTime.now());

  @override
  void initState() {
    super.initState();
    _speech; // read the service while ref is valid
    _name.addListener(_onNameChanged);
    // Say hello once the screen has settled in.
    _typingPause = Timer(const Duration(milliseconds: 700), () => _say(_line, name: _typed));
  }

  void _onNameChanged() {
    setState(() {});
    // Greet once the learner pauses typing, and only for a new name.
    _typingPause?.cancel();
    _greeting++; // a greeting still loading is for an older name: drop it
    if (_typed.isEmpty || _typed == _spokenName) return;
    _typingPause = Timer(const Duration(milliseconds: 600), () => _say(_line, name: _typed));
  }

  /// Sora's recorded fallback when the named greeting can't be made in time.
  static const _niceToMeet = "It's a pleasure to meet you!";

  /// Counts greetings asked for; one that comes back after a newer one (or more typing) is dropped.
  int _greeting = 0;

  /// The server takes ~3 s the first time it says a name; past this, Sora uses device speech.
  static const _greetingWait = Duration(seconds: 4);

  Future<void> _say(String line, {required String name}) async {
    if (!mounted) return;
    _spokenName = name;
    if (!ref.read(appPrefsProvider).sound) return;
    if (name.isEmpty) {
      unawaited(_speech.saySora(line)); // the recorded intro
      _bounce(Duration(milliseconds: 380 * line.split(' ').length));
      return;
    }
    // "Hello Rafi, good evening! ..." is made on the server for the name; Sora bounces while it loads.
    final id = ++_greeting;
    _bounce(_greetingWait);
    final bytes = await ref
        .read(apiClientProvider)
        .postForBytes(
          '/sora/greeting',
          body: {'kind': 'hello', 'name': name, 'partOfDay': partOfDay(DateTime.now())},
          timeout: _greetingWait,
        );
    if (!mounted || id != _greeting) return;
    final length = bytes == null ? null : await _speech.playBytes(bytes);
    if (!mounted || id != _greeting) return;
    if (length == null || length == Duration.zero) {
      // The server couldn't make it in time: a recorded line in Sora's own voice, never device speech.
      unawaited(_speech.saySora(_niceToMeet));
      _bounce(const Duration(milliseconds: 1800));
    } else {
      _bounce(length);
    }
  }

  /// Sora's talking bounce for [length].
  void _bounce(Duration length) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _talk.repeat(reverse: true);
    _talkEnd?.cancel();
    _talkEnd = Timer(length, () {
      if (mounted) _talk.animateTo(0, duration: const Duration(milliseconds: 160));
    });
  }

  @override
  void dispose() {
    _typingPause?.cancel();
    _talkEnd?.cancel();
    _speech.stop();
    _talk.dispose();
    _name.dispose();
    super.dispose();
  }

  bool get _valid => _name.text.trim().isNotEmpty;

  bool _saving = false;

  void _continue() {
    if (!_valid || _saving) return;
    if (isEditing(context)) {
      unawaited(_save());
      return;
    }
    ref.read(onboardingProvider.notifier).setName(_name.text);
    context.go(Routes.language);
  }

  /// Opened from Settings: saves the new name, then goes back there.
  Future<void> _save() async {
    final name = _typed;
    setState(() => _saving = true);
    try {
      if (ref.read(accountIdProvider) != null) {
        final api = ref.read(homeApiProvider);
        await ref.read(authSessionProvider.notifier).run((s) => api.saveName(s, name));
      }
      if (!mounted) return;
      ref.read(onboardingProvider.notifier).setName(name);
      ref.read(learnerProvider.notifier).rename(name);
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showApiError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    // With the keyboard up, keep Sora and the speech bubble in view: Sora
    // shrinks and the title (the bubble already asks) and log-in row hide.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    const quick = Duration(milliseconds: 200);
    final editing = isEditing(context);
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              editing ? const TopBar(title: 'Edit profile') : const TopBar(steps: 1, back: false),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 16, AppSpace.screenX, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedBuilder(
                            animation: _talk,
                            builder: (_, child) {
                              final t = Curves.easeInOut.transform(_talk.value);
                              return Transform.translate(
                                offset: Offset(0, -4 * t),
                                child: Transform.scale(scaleY: 1 + 0.03 * t, alignment: Alignment.bottomCenter, child: child),
                              );
                            },
                            child: AnimatedContainer(
                              duration: quick,
                              curve: Curves.easeOut,
                              width: typing ? 78 : 112,
                              height: typing ? 104 : 150,
                              child: const FittedBox(child: SoraWave(width: 112, height: 150)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(top: typing ? 8 : 24),
                              child: Semantics(
                                liveRegion: true,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  layoutBuilder: (current, previous) =>
                                      Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
                                  child: _Bubble(key: ValueKey(_typed.isEmpty), text: _line),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      AnimatedSize(
                        duration: quick,
                        curve: Curves.easeOut,
                        child: typing
                            ? const SizedBox(width: double.infinity, height: 20)
                            : const Padding(
                                padding: EdgeInsets.fromLTRB(4, 32, 4, 24),
                                child: ScreenTitle(line1: 'What should I', line2: 'call you?', sub: 'Just your first name is fine.'),
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text('First name', style: AppText.small.copyWith(fontWeight: FontWeight.w900)),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
                        child: TextField(
                          controller: _name,
                          autofillHints: const [AutofillHints.givenName],
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _continue(),
                          style: AppText.body.copyWith(fontSize: 19, fontWeight: FontWeight.w800),
                          decoration: InputDecoration(
                            hintText: 'Your first name',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: AppColors.primaryEdge, width: 2),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 16),
                child: Column(
                  children: [
                    ChunkyButton(
                      label: editing ? 'Save' : 'Continue',
                      onPressed: _valid && !_saving ? _continue : null,
                      trailing: AppIcon(
                        AppIconPaths.forward,
                        size: 24,
                        color: AppColors.onBrand,
                        tone: AppColors.onBrand.withValues(alpha: 0.28),
                        strokeWidth: 2.2,
                      ),
                    ),
                    if (!typing && !editing) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Already have an account?', style: AppText.small.copyWith(fontSize: 15)),
                          TextButton(
                            onPressed: () => context.go(Routes.signIn),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              foregroundColor: AppColors.primaryInk,
                            ),
                            child: Text(
                              'Log in',
                              style: AppText.small.copyWith(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White speech bubble with a tail pointing left at Sora.
class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border, width: 2),
        ),
        child: Text(text, style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w800, height: 1.4)),
      ),
      Positioned(
        left: -8,
        top: 26,
        child: Transform.rotate(
          angle: 0.785398,
          child: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(
                left: BorderSide(color: AppColors.border, width: 2),
                bottom: BorderSide(color: AppColors.border, width: 2),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
