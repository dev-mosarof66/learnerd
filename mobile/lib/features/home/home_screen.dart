import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/widgets/widgets.dart';
import '../../state/session.dart';
import '../notifications/notifications_state.dart';
import '../path/path_widgets.dart';
import '../practice/practice_api.dart';
import '../resources/resources_api.dart';
import 'skills_radar.dart';
import 'home_state.dart';

/// The "Home" tab, built for working professionals: today's session, a phrase
/// for work, situation practice, quick actions, the recommendation engine's
/// picks and a skills radar.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learner = ref.watch(learnerProvider);
    final home = ref.watch(homeProvider);
    ref.watch(pushSyncProvider);
    ref.listen(pushOpenedProvider, (_, next) {
      if (next.hasValue) context.push(Routes.notifications);
    });
    final data = home.value;
    final plan = data?.plan;
    final week = plan == null || plan.days.isEmpty ? null : PlanWeek(plan);
    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: PhoneFrame(
          child: Column(
            children: [
              // Stays put while the cards scroll under it.
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 8, AppSpace.screenX, 8),
                child: _Header(learner: learner),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 4, AppSpace.screenX, 24),
                  children: data == null
                      ? [const SizedBox(height: 120), _HomeStatus(home)]
                      : [
                          if (week?.todayLesson case final lesson?)
                            _TodayCard(
                              lesson: lesson,
                              week: learner.week,
                              day: learner.day,
                              days: plan!.days.length,
                              onTap: () => context.push(Routes.lesson),
                            )
                          else
                            _NoPlanCard(data: data),
                          const SizedBox(height: 12),
                          const _PhraseStrip(),
                          const SizedBox(height: 24),
                          const _ComingUp(),
                          const SizedBox(height: 24),
                          const _QuickActions(),
                          const _Recommendations(),
                          const _Skills(),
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

/// Before the learner's data is here: loading, an error with Retry, or signed out.
class _HomeStatus extends ConsumerWidget {
  const _HomeStatus(this.home);

  final AsyncValue<HomeData?> home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (home.isLoading) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.primaryInk, semanticsLabel: 'Loading your plan'),
      );
    }
    final error = home.error;
    return Column(
      children: [
        const Sora(mood: SoraMood.happy, width: 96, height: 132),
        const SizedBox(height: 16),
        Text(
          switch (error) {
            null => 'Log in to see your plan.',
            ApiException(:final message) => message,
            _ => 'Something went wrong. Try again.',
          },
          textAlign: TextAlign.center,
          style: AppText.body,
        ),
        const SizedBox(height: 16),
        error == null
            ? ChunkyButton(label: 'Log in', onPressed: () => context.go(Routes.signIn))
            : RetryButton(onPressed: () => ref.invalidate(homeProvider)),
      ],
    );
  }
}

/// An account without a built plan: take the level check, or wait for the build.
class _NoPlanCard extends ConsumerWidget {
  const _NoPlanCard({required this.data});

  final HomeData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final building = data.planStatus == 'building';
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(building ? 'Sora is writing your plan' : "You don't have a plan yet", style: AppText.title),
          const SizedBox(height: 4),
          Text(
            building ? 'It usually takes less than a minute.' : 'Take a short level check and Sora builds your first week.',
            style: AppText.small,
          ),
          const SizedBox(height: 14),
          building
              ? ChunkyButton(label: 'Check again', onPressed: () => ref.invalidate(homeProvider))
              : ChunkyButton(
                  label: 'Get my plan',
                  onPressed: () => context.go(ref.read(onboardingProvider).name.isEmpty ? Routes.name : Routes.language),
                ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.learner});

  final Learner learner;

  static String _greeting(DateTime now) => switch (now.hour) {
    < 5 => 'Good evening',
    < 12 => 'Good morning',
    < 17 => 'Good afternoon',
    _ => 'Good evening',
  };

  @override
  Widget build(BuildContext context) {
    final name = learner.name.isEmpty ? 'there' : learner.name;
    return Row(
      children: [
        _Avatar(onTap: () => context.go(Routes.profile)),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            header: true,
            label: '${_greeting(DateTime.now())}, $name',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_greeting(DateTime.now()), style: AppText.small.copyWith(fontSize: 14)),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.h1.copyWith(fontSize: 22, height: 1.2, letterSpacing: -0.3),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          label: '${learner.streak} day streak',
          excludeSemantics: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(AppIconPaths.flame, size: 24, color: AppColors.flame, fill: AppColors.yellow, strokeWidth: 2.2),
              const SizedBox(width: 4),
              Text('${learner.streak}', style: AppText.body.copyWith(fontSize: 17, fontWeight: FontWeight.w900, height: 1)),
            ],
          ),
        ),
        const SizedBox(width: 4),
        const _Bell(),
      ],
    );
  }
}

/// The learner's avatar. TODO(profile): show their photo once photos are stored; Sora stands in until then.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Profile',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.tint100,
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        alignment: Alignment.bottomCenter,
        child: const Sora(width: 34, height: 44, label: 'Sora'),
      ),
    ),
  );
}

/// Opens the inbox; shows how many notifications are unread.
class _Bell extends ConsumerWidget {
  const _Bell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(inboxProvider).value?.unread ?? 0;
    final count = unread > 9 ? '9+' : '$unread';
    return Semantics(
      container: true,
      onTap: () => context.push(Routes.notifications),
      button: true,
      label: unread == 0 ? 'Notifications' : 'Notifications, $unread new',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => context.push(Routes.notifications),
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AppIcon(AppIconPaths.bell, size: 24, color: AppColors.ink, strokeWidth: 2.3),
              if (unread > 0)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(9)),
                    child: Text(
                      count,
                      style: AppText.small.copyWith(fontSize: 11, height: 1, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today's lesson as a work task: the main thing to tap on Home.
class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.lesson, required this.week, required this.day, required this.days, required this.onTap});

  final PlannedLesson lesson;
  final int week;
  final int day;
  final int days;
  final VoidCallback onTap;

  static String _art(String? skill) => switch (skill?.toLowerCase()) {
    'grammar' || 'vocabulary' => 'phrase',
    'writing' => 'email',
    'speaking' => 'presentation',
    'listening' => 'call',
    _ => 'check',
  };

  @override
  Widget build(BuildContext context) {
    final skill = lesson.skills.isEmpty ? null : lesson.skills.first.label;
    const onYellow = Color(0xFF3D2800);
    final radius = BorderRadius.circular(AppSpace.radiusCard + 6);
    return Semantics(
      button: true,
      label: "Today's session, ${lesson.minutes} minutes: ${lesson.title}. Week $week, day $day of $days",
      excludeSemantics: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: const LinearGradient(
            colors: [AppColors.accentViolet, AppColors.hero, AppColors.heroDeep],
            stops: [0, 0.45, 1],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: AppColors.dark
              ? null
              : [BoxShadow(color: AppColors.hero.withValues(alpha: 0.25), blurRadius: 20, spreadRadius: -6, offset: const Offset(0, 10))],
        ),
        child: CustomPaint(
          painter: _HeroTexture(),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _HeroChip(icon: AppIconPaths.clock, text: "Today · ${lesson.minutes} min"),
                        if (skill != null) _HeroChip(text: skill),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lesson.title,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.h1.copyWith(fontSize: 22, height: 1.2, color: Colors.white, letterSpacing: -0.3),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 100,
                          height: 72,
                          child: SvgPicture.asset('assets/illustrations/rec_${_art(skill)}.svg', fit: BoxFit.contain),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Week $week · Day $day of $days',
                                style: AppText.small.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.heroSoft),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  for (var i = 1; i <= days; i++) ...[
                                    if (i > 1) const SizedBox(width: 4),
                                    Expanded(
                                      child: Container(
                                        height: 6,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(3),
                                          color: i < day
                                              ? Colors.white
                                              : i == day
                                              ? AppColors.yellow
                                              : Colors.white.withValues(alpha: 0.22),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Container(
                          height: 44,
                          padding: const EdgeInsets.fromLTRB(18, 0, 8, 0),
                          decoration: BoxDecoration(
                            color: AppColors.yellow,
                            borderRadius: BorderRadius.circular(22),
                            border: Border(bottom: BorderSide(color: AppColors.yellowEdge, width: 3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Start', style: AppText.button.copyWith(fontSize: 15, color: onYellow)),
                              const SizedBox(width: 8),
                              Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(color: onYellow, shape: BoxShape.circle),
                                child: const AppIcon(
                                  AppIconPaths.play,
                                  size: 12,
                                  color: AppColors.yellow,
                                  fill: AppColors.yellow,
                                  strokeWidth: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small frosted label on the hero card.
class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.text, this.icon});

  final String text;
  final String? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[AppIcon(icon!, size: 13, color: Colors.white, strokeWidth: 2.4), const SizedBox(width: 5)],
        Text(
          text,
          style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1),
        ),
      ],
    ),
  );
}

/// The hero card's texture: a fine dot grid, a warm glow behind the art and soft rings in the corner.
class _HeroTexture extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final glowAt = Offset(size.width - 60, 46);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(colors: [AppColors.yellow.withValues(alpha: 0.30), AppColors.yellow.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: glowAt, radius: 110)),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.10);
    for (final r in [70.0, 110.0, 150.0]) {
      canvas.drawCircle(Offset(-10, size.height + 20), r, ring);
    }
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.10);
    const gap = 10.0;
    for (var y = gap / 2; y < size.height; y += gap) {
      for (var x = size.width * 0.35; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 0.9, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_HeroTexture old) => false;
}

/// Section heading on Home.
class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(header: true, child: Text(text, style: AppText.title)),
  );
}

/// A card surface: a soft gradient and a hairline edge. A light shadow in light mode, none in dark.
BoxDecoration _raised({double radius = AppSpace.radiusCard + 2}) {
  final dark = AppColors.dark;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: dark
          ? [Color.alphaBlend(Colors.white.withValues(alpha: 0.06), AppColors.surface), AppColors.surface]
          : [AppColors.surface, AppColors.tint50],
    ),
    border: Border.all(color: dark ? Colors.white.withValues(alpha: 0.08) : AppColors.border),
    boxShadow: dark
        ? null
        : [BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 16, spreadRadius: -4, offset: const Offset(0, 6))],
  );
}

/// The card texture: a fine dot grid with a wash of the card's colour in the top corner.
class _Texture extends CustomPainter {
  _Texture({required this.tint, required this.dot});

  final Color tint;
  final Color dot;

  @override
  void paint(Canvas canvas, Size size) {
    final corner = Offset(size.width, 0);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(colors: [tint.withValues(alpha: 0.22), tint.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: corner, radius: size.shortestSide * 0.9)),
    );
    final paint = Paint()..color = dot;
    const gap = 9.0;
    for (var y = gap / 2; y < size.height; y += gap) {
      for (var x = gap / 2; x < size.width; x += gap) {
        // Dots fade out away from the corner so the texture never fights the text.
        final fade = 1 - ((Offset(x, y) - corner).distance / (size.longestSide * 1.1)).clamp(0.0, 1.0);
        if (fade > 0.05) canvas.drawCircle(Offset(x, y), 0.9, paint..color = dot.withValues(alpha: dot.a * fade));
      }
    }
  }

  @override
  bool shouldRepaint(_Texture old) => old.tint != tint || old.dot != dot;
}

/// A rounded icon tile filled with a two-tone gradient of [color].
class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.color, this.size = 44});

  final String icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final light = Color.lerp(color, Colors.white, 0.28)!;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [light, color]),
        boxShadow: AppColors.dark
            ? null
            : [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 10, spreadRadius: -3, offset: const Offset(0, 4))],
      ),
      child: AppIcon(icon, size: size * 0.5, color: Colors.white, strokeWidth: 2.3),
    );
  }
}

/// A tappable raised card.
class _Tap extends StatelessWidget {
  const _Tap({required this.label, required this.onTap, required this.child, this.glow, this.height, this.padding});

  final String label;
  final VoidCallback onTap;
  final Widget child;
  final Color? glow;
  final double? height;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    // A plain Container, not Ink: Ink paints above the scroll view and slides over the sticky header.
    child: Container(
      height: height,
      decoration: _raised(),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _Texture(
          tint: glow ?? AppColors.primary,
          dot: (AppColors.dark ? Colors.white : AppColors.primary).withValues(alpha: AppColors.dark ? 0.10 : 0.12),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSpace.radiusCard + 2),
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ),
        ),
      ),
    ),
  );
}

/// The phrase of the day from the server, as a strip under the hero card.
class _PhraseStrip extends ConsumerWidget {
  const _PhraseStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The server picks the phrase of the day, so Home and Resources agree.
    final p = ref.watch(resourcesHubProvider).value?.phraseOfTheDay;
    if (p == null) return const SizedBox.shrink();
    final showBangla = ref.watch(onboardingProvider.select((o) => o.language)) == NativeLanguage.bangla && p.bangla.isNotEmpty;
    return _Tap(
      label: 'Phrase for today: ${p.phrase}. ${p.meaning}',
      onTap: () => context.push(Routes.phrases),
      glow: AppColors.accentAmber,
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      child: Row(
        children: [
          const _IconTile(icon: AppIconPaths.chat, color: AppColors.accentAmber, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Phrase for today',
                  style: AppText.small.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.amberText,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  '“${p.phrase}”',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w800, fontSize: 15, height: 1.3),
                ),
                Text(
                  showBangla ? p.bangla : p.meaning,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.small.copyWith(fontSize: 12.5),
                ),
              ],
            ),
          ),
          AppIcon(AppIconPaths.chev, size: 16, color: AppColors.faint, strokeWidth: 2.2),
        ],
      ),
    );
  }
}

/// Practise for a real work moment: all six situations, three to a row.
class _ComingUp extends StatelessWidget {
  const _ComingUp();

  static const _cards = {
    Situation.meeting: (AppIconPaths.users, 'Meeting', AppColors.accentViolet),
    Situation.interview: (AppIconPaths.brief, 'Interview', AppColors.accentBlue),
    Situation.clientEmail: (AppIconPaths.mail, 'Email', AppColors.accentPink),
    Situation.presentation: (AppIconPaths.tv, 'Presenting', AppColors.accentAmber),
    Situation.phoneCall: (AppIconPaths.phone, 'Call', AppColors.accentTeal),
    Situation.smallTalk: (AppIconPaths.chat, 'Small talk', AppColors.accentViolet),
  };

  @override
  Widget build(BuildContext context) {
    Widget card(Situation s) {
      final (icon, label, color) = _cards[s]!;
      return Expanded(
        child: _Tap(
          label: '${s.title} practice',
          onTap: () => context.push(Routes.situationPage(s.id)),
          glow: color,
          height: 100,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _IconTile(icon: icon, color: color),
              const SizedBox(height: 10),
              Text(
                label,
                style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink),
              ),
            ],
          ),
        ),
      );
    }

    Widget row(Iterable<Situation> three) => Row(
      children: [
        for (final (i, s) in three.indexed) ...[if (i > 0) const SizedBox(width: 10), card(s)],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [const _Heading('Coming Up'), row(Situation.values.take(3)), const SizedBox(height: 10), row(Situation.values.skip(3))],
    );
  }
}

/// Four equal shortcuts to the tools learners use most.
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final actions = [
      (AppIconPaths.edit, 'Polish', AppColors.accentPink, () => context.push(Routes.polish)),
      (AppIconPaths.chat, 'Phrases', AppColors.accentAmber, () => context.push(Routes.phrases)),
      (AppIconPaths.book, 'Words', AppColors.accentTeal, () => context.push(Routes.vocabulary)),
      (AppIconPaths.plan, 'My plan', AppColors.accentViolet, () => context.go(Routes.path)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading('Quick Actions'),
        Row(
          children: [
            for (final (i, (icon, label, color, onTap)) in actions.indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: _Tap(
                  label: label,
                  onTap: onTap,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  glow: color,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(icon, size: 28, color: AppColors.readable(color), strokeWidth: 2.3),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: AppText.small.copyWith(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.ink),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// The recommendation engine's picks, as a sideways carousel of illustrated cards. Hidden until it has something.
class _Recommendations extends ConsumerWidget {
  const _Recommendations();

  /// Illustration and panel colour for each pick.
  static (String, Color) _art(Recommendation r) => switch (r.kind) {
    'polish' => ('polish', AppColors.accentPink),
    'phrase' => ('phrase', AppColors.accentAmber),
    'check' => ('check', AppColors.accentViolet),
    'situation' => switch (r.situation) {
      Situation.meeting => ('meeting', AppColors.accentViolet),
      Situation.interview => ('interview', AppColors.accentBlue),
      Situation.clientEmail => ('email', AppColors.accentPink),
      Situation.presentation => ('presentation', AppColors.accentAmber),
      Situation.phoneCall => ('call', AppColors.accentTeal),
      Situation.smallTalk => ('small_talk', AppColors.accentTeal),
      null => ('meeting', AppColors.accentViolet),
    },
    _ => ('check', AppColors.accentViolet),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(recommendationsProvider).value?.items ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    void open(Recommendation r) {
      switch (r.kind) {
        case 'situation' when r.situation != null:
          context.push(Routes.situationPage(r.situation!.id));
        case 'polish':
          context.push(Routes.polish);
        case 'phrase':
          context.push(Routes.phrases);
        case 'check':
          context.go(Routes.levelCheck);
        default:
          context.go(r.route ?? Routes.path);
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Heading('Recommendations'),
          SizedBox(
            height: 208,
            // Bleeds to the screen edges so cards slide out of view, not into a margin.
            child: OverflowBox(
              maxWidth: MediaQuery.sizeOf(context).width.clamp(0, 520).toDouble(),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 0, AppSpace.screenX, 12),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final r = items[i];
                  final (art, color) = _art(r);
                  return SizedBox(
                    width: 236,
                    child: _Tap(
                      label: '${r.title}. ${r.reason}',
                      onTap: () => open(r),
                      glow: color,
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            height: 118,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppSpace.radiusCard - 2),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color.lerp(color, Colors.white, 0.35)!, color],
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: SvgPicture.asset('assets/illustrations/rec_$art.svg', fit: BoxFit.contain),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 10, 6, 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body.copyWith(fontWeight: FontWeight.w800, height: 1.25),
                                ),
                                if (r.reason.isNotEmpty)
                                  Text(
                                    r.reason,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.small.copyWith(fontSize: 12.5, height: 1.3),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The four skills from the latest level check against the next level, as a radar.
class _Skills extends ConsumerWidget {
  const _Skills();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rec = ref.watch(recommendationsProvider).value;
    final skills = rec?.skills;
    if (skills == null) return const SizedBox.shrink();
    final next = SkillsRadar.nextLevel(rec?.levelLabel);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Heading('Your Skills'),
          Container(
            decoration: _raised(),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(
              painter: _Texture(
                tint: AppColors.yellow,
                dot: (AppColors.dark ? Colors.white : AppColors.primary).withValues(alpha: AppColors.dark ? 0.10 : 0.12),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                child: Column(
                  children: [
                    SkillsRadar(skills: skills, target: next.score, focus: rec?.focus),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Key(color: AppColors.primaryInk, label: rec?.levelLabel == null ? 'Now' : 'Now · ${rec!.levelLabel}'),
                        const SizedBox(width: 18),
                        _Key(color: AppColors.yellow, label: 'Target · ${next.label}', outline: true),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.color, required this.label, this.outline = false});

  final Color color;
  final String label;
  final bool outline;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: outline ? color.withValues(alpha: 0.18) : color.withValues(alpha: 0.55),
          border: Border.all(color: color, width: 2),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: AppText.small.copyWith(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
      ),
    ],
  );
}
