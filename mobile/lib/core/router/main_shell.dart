import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';

/// The signed-in app frame: the current tab above the bottom tab bar.
/// Tabs: Home, Path, Resources, Progress, Profile.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _tabs = [
    (AppIconPaths.home, 'Home'),
    (AppIconPaths.path, 'Path'),
    (AppIconPaths.library, 'Resources'),
    (AppIconPaths.progress, 'Progress'),
    (AppIconPaths.profile, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border, width: 2)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
              child: Row(
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    Expanded(
                      child: _TabButton(icon: _tabs[i].$1, label: _tabs[i].$2, selected: shell.currentIndex == i, onTap: () => _go(i)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.icon, required this.label, required this.selected, required this.onTap});

  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryInk : AppColors.subtle;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 52,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: selected ? AppColors.tint100 : Colors.transparent, borderRadius: BorderRadius.circular(12)),
              child: AppIcon(icon, size: 24, color: color, strokeWidth: 2.4),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: AppText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w900, color: color, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}
