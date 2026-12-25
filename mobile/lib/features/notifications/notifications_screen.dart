import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/services/push.dart';
import '../../core/services/reminders.dart';
import '../../core/widgets/widgets.dart';
import '../../state/auth_session.dart';
import 'notifications_api.dart' show notificationsApiProvider;
import 'notifications_state.dart';
import 'swipe_actions.dart';

/// "Just now", "5 min ago", "3 h ago", "Yesterday", "4 days ago" or "12 Dec".
String timeAgo(DateTime at, DateTime now) {
  final t = at.toLocal();
  final gap = now.difference(t);
  if (gap.inMinutes < 1) return 'Just now';
  if (gap.inHours < 1) return '${gap.inMinutes} min ago';
  final days = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
  if (days == 0) return '${gap.inHours} h ago';
  if (days == 1) return 'Yesterday';
  if (days < 7) return '$days days ago';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${t.day} ${months[t.month - 1]}';
}

/// The notification inbox, opened from the bell on Home.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  /// The entry swiped open, if any.
  String? _swiped;

  @override
  void initState() {
    super.initState();
    // Providers can't change while this widget is being built.
    Future.microtask(() {
      if (mounted) ref.invalidate(inboxProvider);
    });
  }

  Future<void> _change(Future<void> Function(InboxNotifier) change) async {
    setState(() => _swiped = null);
    try {
      await change(ref.read(inboxProvider.notifier));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _tap(AppNotification n) {
    if (_swiped != null) return setState(() => _swiped = null);
    if (!n.read) _change((inbox) => inbox.markRead(n.id));
    _open(n);
  }

  List<SwipeAction> _actions(AppNotification n) => [
    if (!n.read)
      SwipeAction(
        label: 'Mark as read',
        icon: AppIconPaths.check,
        color: AppColors.greenDark,
        background: AppColors.greenBg,
        onPressed: () => _change((inbox) => inbox.markRead(n.id)),
      ),
    SwipeAction(
      label: 'Delete',
      icon: AppIconPaths.trash,
      color: AppColors.redDark,
      background: AppColors.redBg,
      onPressed: () => _change((inbox) => inbox.delete(n.id)),
    ),
  ];

  Future<void> _allow() async {
    final ok = await ref.read(pushProvider).askPermission();
    // Refused before: only the phone's settings can change it.
    if (!ok) await ref.read(remindersProvider).openSettings();
    if (mounted) ref.invalidate(pushBlockedProvider);
  }

  bool _testing = false;

  // TODO(remove): the test button, here and on the server.
  Future<void> _sendTest() async {
    setState(() => _testing = true);
    final api = ref.read(notificationsApiProvider);
    String message;
    try {
      final pushed = await ref.read(authSessionProvider.notifier).run(api.sendTest);
      // A push refreshes the list when it arrives.
      if (!pushed && mounted) ref.invalidate(inboxProvider);
      message = pushed ? 'On its way. It should pop up in a few seconds.' : "Added to this list only. Push isn't set up on this phone yet.";
    } on ApiException catch (e) {
      message = e.message;
    }
    if (!mounted) return;
    setState(() => _testing = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _open(AppNotification n) => switch (n.type) {
    'plan_ready' || 'welcome' => context.go(Routes.path),
    'daily_reminder' => context.go(Routes.home),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final inbox = ref.watch(inboxProvider);
    final blocked = ref.watch(pushBlockedProvider).value ?? false;
    final items = inbox.value?.items;
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Column(
            children: [
              TopBar(
                title: 'Notifications',
                onBack: () => context.canPop() ? context.pop() : context.go(Routes.home),
                trailing: IconButton(
                  tooltip: 'Reminder settings',
                  onPressed: () => context.push('${Routes.reminder}?edit=1'),
                  style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                  icon: AppIcon(AppIconPaths.gear, size: 22, color: AppColors.muted, strokeWidth: 2.2),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => ref.refresh(inboxProvider.future).then((_) {}, onError: (_) {}),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 6, AppSpace.screenX, 28),
                    children: [
                      if (blocked) ...[_AllowCard(onAllow: _allow), const SizedBox(height: 14)],
                      if (items != null && items.isNotEmpty)
                        for (final n in items) ...[
                          SwipeActions(
                            key: ValueKey(n.id),
                            actions: _actions(n),
                            open: _swiped == n.id,
                            onOpenChanged: (open) => setState(() => _swiped = open ? n.id : null),
                            child: _Entry(n, isNew: !n.read, onTap: () => _tap(n)),
                          ),
                          const SizedBox(height: 10),
                        ]
                      else if (inbox.isLoading)
                        Padding(
                          padding: const EdgeInsets.only(top: 80),
                          child: Center(
                            child: CircularProgressIndicator(color: AppColors.primaryInk, semanticsLabel: 'Loading notifications'),
                          ),
                        )
                      else if (inbox.hasError)
                        _Problem(
                          message: switch (inbox.error) {
                            ApiException(:final message) => message,
                            _ => 'Something went wrong. Try again.',
                          },
                          onRetry: () => ref.invalidate(inboxProvider),
                        )
                      else
                        const _Empty(),
                    ],
                  ),
                ),
              ),
              if (ref.watch(accountIdProvider) != null)
                TextButton(
                  onPressed: _testing ? null : _sendTest,
                  style: TextButton.styleFrom(minimumSize: const Size(44, 48), foregroundColor: AppColors.primaryInk),
                  child: Text(
                    'Send test notification',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.primaryInk),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry(this.n, {required this.isNew, required this.onTap});

  final AppNotification n;
  final bool isNew;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final when = timeAgo(n.createdAt, DateTime.now());
    return AppCard(
      onTap: onTap,
      semanticLabel: '${isNew ? 'New. ' : ''}${n.title}. ${n.body} $when',
      padding: const EdgeInsets.all(14),
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(switch (n.type) {
              'plan_ready' => AppIconPaths.path,
              'daily_reminder' => AppIconPaths.clock,
              'welcome' => AppIconPaths.star,
              _ => AppIconPaths.bell,
            }),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.title, style: AppText.title.copyWith(fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(n.body, style: AppText.small),
                  const SizedBox(height: 6),
                  Text(when, style: AppText.small.copyWith(fontSize: 12, color: AppColors.subtle)),
                ],
              ),
            ),
            if (isNew) ...[
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: SizedBox.square(
                  dimension: 10,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AllowCard extends StatelessWidget {
  const _AllowCard({required this.onAllow});

  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        Expanded(child: Text('Turn on notifications so Sora can remind you to practise.', style: AppText.small)),
        const SizedBox(width: 12),
        ChunkyButton(label: 'Turn on', onPressed: onAllow, height: 44, expand: false, fontSize: 15),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 48),
    child: Column(
      children: [
        const Sora(mood: SoraMood.happy, width: 96, height: 132),
        const SizedBox(height: 16),
        Text("You're all caught up", style: AppText.title),
        const SizedBox(height: 4),
        Text('Reminders and plan updates will show up here.', textAlign: TextAlign.center, style: AppText.small),
      ],
    ),
  );
}

class _Problem extends StatelessWidget {
  const _Problem({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 48),
    child: Column(
      children: [
        Text(message, textAlign: TextAlign.center, style: AppText.body),
        const SizedBox(height: 16),
        RetryButton(onPressed: onRetry),
      ],
    ),
  );
}
