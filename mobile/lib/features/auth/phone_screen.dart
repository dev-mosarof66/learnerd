import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import 'auth_api.dart';
import 'flow_layout.dart';
import 'sign_in_flow.dart';

/// A dialling code the learner can pick.
class _Country {
  const _Country(this.name, this.code, this.minDigits, this.maxDigits, this.hint);

  final String name;
  final String code;
  final int minDigits;
  final int maxDigits;
  final String hint;
}

const _countries = [
  _Country('Bangladesh', '+880', 10, 10, '1712 345 678'),
  _Country('India', '+91', 10, 10, '9876 543 210'),
  _Country('Pakistan', '+92', 10, 10, '3012 345 678'),
  _Country('Nepal', '+977', 10, 10, '9841 234 567'),
  _Country('Sri Lanka', '+94', 9, 9, '7123 456 78'),
  _Country('United Arab Emirates', '+971', 9, 9, '5012 345 67'),
  _Country('Saudi Arabia', '+966', 9, 9, '5123 456 78'),
  _Country('United Kingdom', '+44', 10, 10, '7400 123 456'),
  _Country('United States', '+1', 10, 10, '2015 550 123'),
];

const _chevDown = AppIconPaths.chevDown;

/// Board "Phone": country code and number; we text a 6-digit code.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  _Country _country = _countries.first;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// National digits without a trunk "0".
  String get _digits {
    final d = _controller.text.replaceAll(RegExp(r'\D'), '');
    return d.startsWith('0') ? d.substring(1) : d;
  }

  bool get _plausible {
    final d = _digits;
    if (d.length < _country.minDigits || d.length > _country.maxDigits) return false;
    if (_country.code == '+880') return d.startsWith('1');
    return true;
  }

  bool _sending = false;

  Future<void> _send() async {
    if (_sending) return;
    final d = _digits;
    final code = _country.code;
    setState(() => _sending = true);
    try {
      await ref.read(authApiProvider).startPhone('$code$d');
      if (!mounted) return;
      ref.read(onboardingProvider.notifier).setPhone('$code ${_group(d)}');
      context.push(Routes.otp);
    } on ApiException catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickCountry() async {
    final picked = await showModalBottomSheet<_Country>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Semantics(header: true, child: Text('Country code', style: AppText.h2)),
            ),
            for (final ct in _countries)
              ListTile(
                minTileHeight: 52,
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                selected: ct == _country,
                selectedColor: AppColors.primaryInk,
                title: Text(
                  ct.name,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w800, color: ct == _country ? AppColors.primaryInk : AppColors.ink),
                ),
                trailing: Text(
                  ct.code,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: ct == _country ? AppColors.primaryInk : AppColors.muted),
                ),
                onTap: () => Navigator.of(c).pop(ct),
              ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _country = picked);
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    return FlowScaffold(
      top: TopBar(onBack: () => goBackOr(context, Routes.signIn)),
      bottom: [ChunkyButton(label: _sending ? 'Sending…' : 'Send code', onPressed: _plausible && !_sending ? _send : null)],
      children: [
        const FlowTitle(line1: "What's your", line2: 'phone number?', sub: "We'll text you a 6-digit code to sign in."),
        const SizedBox(height: 36),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text('Phone number', style: AppText.small.copyWith(fontWeight: FontWeight.w900)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Semantics(
              button: true,
              label: 'Country code, ${_country.name} ${_country.code}',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: _pickCountry,
                child: Container(
                  width: 104,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_country.code, style: AppText.title.copyWith(fontSize: 17)),
                      const SizedBox(width: 6),
                      AppIcon(_chevDown, size: 16, color: AppColors.muted, strokeWidth: 2.6),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: focused ? AppColors.primaryEdge : AppColors.border, width: 2),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.centerLeft,
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.telephoneNumberNational],
                  inputFormatters: [_PhoneFormatter(_country.maxDigits + 1)],
                  onSubmitted: (_) => _plausible ? _send() : null,
                  style: AppText.body.copyWith(fontSize: 19, fontWeight: FontWeight.w800),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: _country.hint,
                    semanticCounterText: '',
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text('Standard SMS rates may apply.', style: AppText.small),
        ),
      ],
    );
  }
}

/// Groups the digits as "1712 345 678" while typing.
String _group(String d) {
  final b = StringBuffer();
  for (var i = 0; i < d.length; i++) {
    if (i == 4 || i == 7) b.write(' ');
    b.write(d[i]);
  }
  return b.toString();
}

class _PhoneFormatter extends TextInputFormatter {
  _PhoneFormatter(this.maxDigits);

  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > maxDigits) d = d.substring(0, maxDigits);
    final text = _group(d);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
