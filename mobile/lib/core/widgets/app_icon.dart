import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import 'app_icon_paths.dart';

export 'app_icon_paths.dart';

/// An icon from LearNerd's chunky duotone set: a rounded outline in [color]
/// over a soft body in the same colour (see [AppIconPaths.bodies]).
///
/// Use [AppIconPaths] for [path]. [fill] fills the whole shape solid instead
/// (a filled star or flame); [tone] overrides the body colour.
class AppIcon extends StatelessWidget {
  const AppIcon(this.path, {super.key, this.size = 22, this.color, this.strokeWidth = 2.5, this.fill, this.tone});

  final String path;
  final double size;
  final Color? color;
  final double strokeWidth;
  final Color? fill;
  final Color? tone;

  static String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  static String _alpha(Color c) => c.a.toStringAsFixed(3);

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color ?? Colors.black;
    final body = fill == null ? AppIconPaths.bodies[path] : null;
    final t = tone ?? c.withValues(alpha: AppColors.dark ? 0.32 : 0.22);
    final under = body == null ? '' : '<path d="$body" fill="${_hex(t)}" fill-opacity="${_alpha(t)}" stroke="none"/>';
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">$under'
        '<path d="$path" fill="${fill == null ? 'none' : _hex(fill!)}" stroke="${_hex(c)}" stroke-opacity="${_alpha(c)}" '
        'stroke-width="$strokeWidth" stroke-linecap="round" stroke-linejoin="round"/></svg>';
    return ExcludeSemantics(
      child: SvgPicture.string(svg, width: size, height: size),
    );
  }
}
