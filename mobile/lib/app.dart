import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/starfield.dart';
import 'state/session.dart';

/// Root widget. The theme follows Settings (Light, Dark or System; System by
/// default), so a new learner sees the phone's own light or dark mode.
class LearnerdApp extends ConsumerStatefulWidget {
  const LearnerdApp({super.key});

  @override
  ConsumerState<LearnerdApp> createState() => _LearnerdAppState();
}

class _LearnerdAppState extends ConsumerState<LearnerdApp> with WidgetsBindingObserver {
  bool? _shownDark;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  bool _isDark(ThemeMode mode) => switch (mode) {
    ThemeMode.light => false,
    ThemeMode.dark => true,
    ThemeMode.system => View.of(context).platformDispatcher.platformBrightness == Brightness.dark,
  };

  /// Colour tokens are read when widgets build, so a theme switch rebuilds
  /// every element once (state, scroll positions and the route are kept).
  void _rebuildAll() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
  }

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(ref.watch(appPrefsProvider).themeMode);
    AppColors.dark = dark;
    if (_shownDark != null && _shownDark != dark) {
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _rebuildAll() : null);
    }
    _shownDark = dark;

    final overlay = (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    );
    return MaterialApp.router(
      title: 'LearNerd',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: appRouter,
      // Screens on a fixed dark background (splash, lesson complete) set
      // light icons with their own AnnotatedRegion, which wins over this one.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlay,
        child: PageBackdrop(child: child!),
      ),
    );
  }
}
