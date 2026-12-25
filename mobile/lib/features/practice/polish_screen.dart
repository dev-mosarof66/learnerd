import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/widgets/widgets.dart';
import '../../state/auth_session.dart';
import 'practice_api.dart';

/// Polish a message: paste a work message, get a clear, polite version and
/// why each change was made.
class PolishScreen extends ConsumerStatefulWidget {
  const PolishScreen({super.key});

  @override
  ConsumerState<PolishScreen> createState() => _PolishScreenState();
}

class _PolishScreenState extends ConsumerState<PolishScreen> {
  final _text = TextEditingController();
  String _tone = 'polite';
  bool _busy = false;
  String? _error;
  Polished? _result;

  static const _tones = [('polite', 'Polite'), ('direct', 'Direct'), ('friendly', 'Friendly')];

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _polish() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = ref.read(practiceApiProvider);
      final text = _text.text.trim();
      final r = await ref.read(authSessionProvider.notifier).run((s) => api.polish(s, text, tone: _tone));
      if (mounted) setState(() => _result = r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = _text.text.trim();
    final result = _result;
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              const TopBar(title: 'Polish a message'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 16),
                  children: [
                    Text(
                      'Paste an email or chat message. Sora makes it clear and professional.',
                      style: AppText.small.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _text,
                      minLines: 5,
                      maxLines: 10,
                      maxLength: 1500,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(hintText: 'e.g. Sir, I am not able to come tomorrow because of some problem.'),
                    ),
                    const SizedBox(height: 4),
                    Text('Tone', style: AppText.eyebrow.copyWith(color: AppColors.muted)),
                    const SizedBox(height: 8),
                    SegmentedTabs(
                      labels: [for (final t in _tones) t.$2],
                      selected: _tones.indexWhere((t) => t.$1 == _tone),
                      onChanged: (i) => setState(() => _tone = _tones[i].$1),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        style: AppText.small.copyWith(color: AppColors.red, fontWeight: FontWeight.w700),
                      ),
                    ],
                    if (result != null) ...[const SizedBox(height: 22), _Result(result)],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 16),
                child: ChunkyButton(
                  label: _busy ? 'Polishing…' : 'Polish',
                  trailing: _busy ? null : AppIcon(AppIconPaths.edit, size: 22, color: AppColors.onBrand, strokeWidth: 2.2),
                  onPressed: _busy || text.isEmpty ? null : _polish,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result(this.r);

  final Polished r;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          borderColor: AppColors.primaryEdge,
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Polished', style: AppText.eyebrow.copyWith(color: AppColors.primaryInk)),
                  ),
                  IconButton(
                    tooltip: 'Copy',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: r.text));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied')));
                    },
                    icon: AppIcon(AppIconPaths.doc, size: 20, color: AppColors.primaryInk, strokeWidth: 2.2),
                  ),
                ],
              ),
              SelectableText(r.text, style: AppText.body.copyWith(fontSize: 16, height: 1.45)),
            ],
          ),
        ),
        if (r.changes.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('What changed', style: AppText.title),
          const SizedBox(height: 8),
          for (final c in r.changes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.before, style: AppText.small.copyWith(decoration: TextDecoration.lineThrough)),
                    const SizedBox(height: 4),
                    Text(
                      c.after,
                      style: AppText.body.copyWith(fontWeight: FontWeight.w800, color: AppColors.green),
                    ),
                    const SizedBox(height: 6),
                    Text(c.why, style: AppText.small),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
