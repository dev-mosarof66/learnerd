import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/widgets/widgets.dart';
import '../../state/auth_session.dart';
import '../../state/session.dart';
import 'auth_api.dart';
import 'flow_layout.dart';
import 'sign_in_flow.dart';

const _codeLength = 6;
const _resendAfter = Duration(seconds: 30);

/// Board "Otp": six boxes driven by one hidden, autofill-friendly field.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  /// Counts down to "Resend code". A ticker (not a Timer) so it stops with the screen.
  late final AnimationController _countdown = AnimationController(vsync: this, duration: _resendAfter)
    ..addListener(_tick)
    ..forward();
  int _secondsLeft = _resendAfter.inSeconds;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  void _tick() {
    final left = ((1 - _countdown.value) * _countdown.duration!.inSeconds).ceil();
    if (left != _secondsLeft) setState(() => _secondsLeft = left);
  }

  @override
  void dispose() {
    _countdown.dispose();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool _busy = false;

  /// "+880 1712 345 678" as the API wants it: "+8801712345678".
  String get _phone => (ref.read(onboardingProvider).phone ?? '').replaceAll(' ', '');

  Future<void> _resend() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final wait = await ref.read(authApiProvider).startPhone(_phone);
      if (!mounted) return;
      _controller.clear();
      _countdown
        ..duration = wait
        ..forward(from: 0);
      _focus.requestFocus();
    } on ApiException catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(authSessionProvider.notifier).signInWithPhone(_phone, _controller.text);
      if (mounted) context.go(afterSignIn);
    } on ApiException catch (e) {
      if (!mounted) return;
      showApiError(context, e);
      if (e.code == 'code_invalid' || e.code == 'code_expired') {
        _controller.clear();
        _focus.requestFocus();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(onboardingProvider).phone ?? 'your phone';
    final code = _controller.text;
    final complete = code.length == _codeLength;
    return FlowScaffold(
      top: TopBar(onBack: () => goBackOr(context, Routes.phone)),
      bottom: [ChunkyButton(label: _busy ? 'Checking…' : 'Verify', onPressed: complete && !_busy ? _verify : null)],
      children: [
        const FlowTitle(line1: 'Enter the', line2: '6-digit code'),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Sent to $phone · ',
                style: AppText.body.copyWith(fontSize: 16, height: 1.5, fontWeight: FontWeight.w600, color: AppColors.muted),
              ),
              Semantics(
                button: true,
                label: 'Change phone number',
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => goBackOr(context, Routes.phone),
                  borderRadius: BorderRadius.circular(8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        'Change',
                        style: AppText.body.copyWith(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 64,
          child: Stack(
            children: [
              ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < _codeLength; i++)
                      _CodeBox(digit: i < code.length ? code[i] : null, current: _focus.hasFocus && i == code.length),
                  ],
                ),
              ),
              // The real input: invisible, on top of the boxes so a tap focuses it.
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(_codeLength)],
                    showCursor: false,
                    enableInteractiveSelection: false,
                    onSubmitted: (_) => complete ? _verify() : null,
                    decoration: const InputDecoration(
                      labelText: '6-digit code',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _secondsLeft > 0
                ? Semantics(
                    liveRegion: false,
                    child: Text(
                      'Resend code in 0:${_secondsLeft.toString().padLeft(2, '0')}',
                      style: AppText.body.copyWith(fontWeight: FontWeight.w800, color: AppColors.muted),
                    ),
                  )
                : FlowTextLink('Resend code', onPressed: _resend),
          ),
        ),
      ],
    );
  }
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.digit, required this.current});

  final String? digit;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final filled = digit != null;
    final border = current ? AppColors.primaryEdge : (filled ? AppColors.tint400 : AppColors.border);
    return Container(
      width: 46,
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 2),
      ),
      alignment: Alignment.center,
      child: filled
          ? Text(digit!, style: AppText.h1.copyWith(fontSize: 24))
          : current
          ? SizedBox(width: 2, height: 26, child: ColoredBox(color: AppColors.primary))
          : null,
    );
  }
}
