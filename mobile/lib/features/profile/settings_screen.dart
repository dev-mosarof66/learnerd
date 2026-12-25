import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../state/auth_session.dart';
import '../../state/session.dart';
import '../auth/sign_in_flow.dart';
import '../notifications/notifications_state.dart';

/// "8:00 PM" for a reminder time, or "Off".
String formatReminder(TimeOfDay? t) {
  if (t == null) return 'Off';
  final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
}

/// Settings (design board "Settings").
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    final reminder = ref.watch(onboardingProvider.select((o) => o.reminder));
    final logins = ref.watch(linkedLoginsProvider).value;
    final notifier = ref.read(appPrefsProvider.notifier);
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              const TopBar(title: 'Settings'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 6, AppSpace.screenX, 28),
                  children: [
                    const _GroupLabel('Account', top: 10),
                    RowGroup(
                      children: [
                        ListRow(icon: AppIconPaths.edit, label: 'Edit profile', onTap: () => context.push('${Routes.name}?edit=1')),
                        // TODO(backend): linking another sign-in method. Read only until then.
                        ListRow(
                          icon: AppIconPaths.phone,
                          label: 'Phone number',
                          trailing: Text(_maskedPhone(logins?.phone), style: AppText.small),
                        ),
                        ListRow(
                          icon: AppIconPaths.link,
                          label: 'Linked accounts',
                          trailing: Text(_providerNames(logins?.providers), style: AppText.small),
                        ),
                      ],
                    ),
                    const _GroupLabel('APP'),
                    RowGroup(
                      children: [
                        ListRow(
                          icon: AppIconPaths.globe,
                          label: 'Your language',
                          value: ref.watch(onboardingProvider.select((o) => o.language)).native,
                          onTap: () => context.push('${Routes.language}?edit=1'),
                        ),
                        _ThemeRow(value: prefs.themeMode, onChanged: notifier.setTheme),
                        ListRow(
                          icon: AppIconPaths.clock,
                          label: 'Daily reminder',
                          value: formatReminder(reminder),
                          onTap: () => context.push('${Routes.reminder}?edit=1'),
                        ),
                        ListRow(
                          icon: AppIconPaths.sound,
                          label: 'Sound effects',
                          onTap: notifier.toggleSound,
                          trailing: _GreenSwitch(value: prefs.sound, label: 'Sound effects', onChanged: (_) => notifier.toggleSound()),
                        ),
                      ],
                    ),
                    const _GroupLabel('About'),
                    // TODO(settings): open the terms and privacy pages.
                    RowGroup(
                      children: [
                        // TODO(help): a help & support screen.
                        ListRow(
                          icon: AppIconPaths.help,
                          label: 'Help & support',
                          trailing: Text('Upcoming', style: AppText.small),
                        ),
                        ListRow(icon: AppIconPaths.doc, label: 'Terms of service', onTap: () {}),
                        ListRow(icon: AppIconPaths.shield, label: 'Privacy policy', onTap: () {}),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _LogOutButton(onPressed: () => _confirmLogOut(context, ref)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _maskedPhone(String? phone) => phone == null ? 'Not added' : '•••• ${phone.substring(phone.length - 4)}';

  static String _providerNames(List<String>? providers) {
    const names = {'google': 'Google', 'apple': 'Apple', 'phone': 'Phone'};
    return providers == null || providers.isEmpty ? 'None' : providers.map((p) => names[p] ?? p).join(', ');
  }

  Future<void> _confirmLogOut(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpace.radiusCard)),
        title: Text('Log out?', style: AppText.h2),
        content: Text('Your progress is saved to your account. You can sign back in any time.', style: AppText.small),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(
              'Cancel',
              style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(
              'Log out',
              style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await ref.read(pushSyncProvider.notifier).stop();
    await ref.read(authSessionProvider.notifier).signOut();
    if (!context.mounted) return;
    clearLearner(ref);
    context.go(Routes.splash);
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text, {this.top = 20});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(4, top, 4, 8),
    child: Semantics(
      header: true,
      child: Text(text, style: AppText.eyebrow.copyWith(fontSize: 13, color: AppColors.muted)),
    ),
  );
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({required this.value, required this.onChanged});

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  static const _options = [(ThemeMode.light, 'Light'), (ThemeMode.dark, 'Dark'), (ThemeMode.system, 'System')];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(AppIconPaths.moon),
              const SizedBox(width: 12),
              Text('Theme', style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            label: 'Theme',
            container: true,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  for (var i = 0; i < _options.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: _ThemeOption(label: _options[i].$2, selected: value == _options[i].$1, onTap: () => onChanged(_options[i].$1)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: selected ? AppColors.surface : Colors.transparent, borderRadius: BorderRadius.circular(11)),
          child: Text(
            label,
            style: AppText.small.copyWith(fontWeight: FontWeight.w900, color: selected ? AppColors.primaryInk : AppColors.muted),
          ),
        ),
      ),
    );
  }
}

/// The design's switch: 52x32, green when on.
class _GreenSwitch extends StatelessWidget {
  const _GreenSwitch({required this.value, required this.label, required this.onChanged});

  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 52,
            height: 32,
            padding: const EdgeInsets.all(4),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            decoration: BoxDecoration(
              color: value ? AppColors.green : AppColors.soft(const Color(0xFFD2CEE0)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 3, offset: Offset(0, 1))],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LogOutButton extends StatelessWidget {
  const _LogOutButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.soft(const Color(0xFFF7C9CB)), width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(AppIconPaths.logout, size: 20, color: AppColors.red, strokeWidth: 2.4),
              const SizedBox(width: 8),
              Text(
                'Log out',
                style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.red),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
