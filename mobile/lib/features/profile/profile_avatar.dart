import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';

/// Which look an account gets. Worked out from the ID, so it is the same on
/// every phone and launch ([String.hashCode] doesn't promise that).
@visibleForTesting
int avatarVariant(String userId, int count) {
  var h = 0x811C9DC5;
  for (final c in userId.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  // The low bits alone spread badly.
  return (h ^ (h >> 16)) % count;
}

/// The learner's initial on their own background, with the edit icon.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.name, required this.userId});

  final String name;

  /// Null for guests, who get the brand colour.
  final String? userId;

  static const _colors = [AppColors.accentViolet, AppColors.accentTeal, AppColors.accentPink, AppColors.accentBlue, AppColors.accentAmber];
  static const _lights = [Alignment.topLeft, Alignment.topRight, Alignment.bottomLeft, Alignment.centerLeft];

  @override
  Widget build(BuildContext context) {
    final id = userId;
    final variant = id == null || id.isEmpty ? 0 : avatarVariant(id, _colors.length * _lights.length);
    final color = _colors[variant % _colors.length];
    // Darkened so the white initial stays readable on every colour.
    final top = Color.lerp(color, Colors.black, 0.18)!;
    final edge = Color.lerp(color, Colors.black, 0.5)!;
    void edit() => context.push('${Routes.name}?edit=1');
    return Semantics(
      container: true,
      label: 'Edit profile',
      button: true,
      excludeSemantics: true,
      onTap: edit,
      child: GestureDetector(
        onTap: edit,
        child: SizedBox(
          width: 68,
          height: 68,
          child: Stack(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Color.lerp(color, Colors.black, 0.38)),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // A disc of light from one side.
                    Align(
                      alignment: _lights[variant ~/ _colors.length],
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: top),
                      ),
                    ),
                    Text(
                      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                      textScaler: TextScaler.noScaling,
                      style: AppText.h1.copyWith(
                        fontSize: 28,
                        color: AppColors.onBrand,
                        shadows: [Shadow(color: edge, blurRadius: 4)],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.yellow,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 3),
                  ),
                  child: AppIcon(
                    // Dark on yellow in both themes.
                    AppIconPaths.edit,
                    size: 13,
                    color: Theme.of(context).brightness == Brightness.dark ? AppColors.background : AppColors.ink,
                    strokeWidth: 2.6,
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
