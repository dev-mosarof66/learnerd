import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Sora's moods. Each has its own cut-out (body and star layers) and motion.
enum SoraMood { happy, clap, excited, confused }

/// Layer boxes for each mood, as percentages of the full figure
/// (left, top, width, height). Taken from the design's sora_layers.json.
const _layers = <SoraMood, ({double w, double h, List<double> star, List<double> body})>{
  SoraMood.happy: (w: 299, h: 396, star: [35.45, 0, 27.76, 19.95], body: [0, 22.47, 100, 77.53]),
  SoraMood.clap: (w: 221, h: 392, star: [31.22, 0, 38.01, 19.9], body: [0, 21.68, 100, 78.32]),
  SoraMood.excited: (w: 293, h: 402, star: [35.84, 0, 27.99, 19.65], body: [0, 3.73, 100, 96.27]),
  SoraMood.confused: (w: 271, h: 391, star: [30.63, 0, 29.52, 20.46], body: [0, 6.65, 100, 93.35]),
};

/// Sora the mascot, animated per mood (bob, hop, jump or wobble) with the
/// star floating above. Fits inside [width] x [height] with feet on the
/// bottom edge. Motion stops when the system asks for reduced motion.
class Sora extends StatefulWidget {
  const Sora({super.key, this.mood = SoraMood.happy, required this.width, required this.height, this.label = 'Sora'});

  final SoraMood mood;
  final double width;
  final double height;
  final String label;

  @override
  State<Sora> createState() => _SoraState();
}

class _SoraState extends State<Sora> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: _period(widget.mood));

  static Duration _period(SoraMood m) => switch (m) {
    SoraMood.happy => const Duration(milliseconds: 2400),
    SoraMood.clap => const Duration(milliseconds: 900),
    SoraMood.excited => const Duration(milliseconds: 1400),
    SoraMood.confused => const Duration(milliseconds: 2800),
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void didUpdateWidget(Sora old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) {
      _c.duration = _period(widget.mood);
      if (_c.isAnimating) _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // Smooth 0..1..0 wave over one period.
  static double _wave(double t) => (1 - math.cos(2 * math.pi * t)) / 2;

  @override
  Widget build(BuildContext context) {
    final l = _layers[widget.mood]!;
    final ar = l.w / l.h;
    var ih = widget.height;
    var iw = ih * ar;
    if (iw > widget.width) {
      iw = widget.width;
      ih = iw / ar;
    }
    final name = widget.mood.name;
    Rect box(List<double> r) => Rect.fromLTWH(r[0] / 100 * iw, r[1] / 100 * ih, r[2] / 100 * iw, r[3] / 100 * ih);
    final body = box(l.body);
    final star = box(l.star);

    return Semantics(
      image: true,
      label: widget.label,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: iw,
            height: ih,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value;
                final m = _motion(widget.mood, t);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // soft shadow under the feet
                    Positioned(
                      left: iw * 0.18,
                      right: iw * 0.18,
                      bottom: -ih * 0.03,
                      height: ih * 0.07,
                      child: Transform.scale(
                        scaleX: m.shadow,
                        child: Opacity(
                          opacity: (0.45 + 0.55 * m.shadow).clamp(0, 1),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(colors: [Color(0x4700A897), Color(0x0000A897)]),
                              borderRadius: BorderRadius.all(Radius.elliptical(100, 50)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fromRect(
                      rect: body,
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: Matrix4.identity()
                          ..translateByDouble(0, m.bodyY * ih, 0, 1)
                          ..rotateZ(m.bodyRot)
                          ..scaleByDouble(m.sx, m.sy, 1, 1),
                        child: Image.asset('assets/sora/sora-$name-body.png', fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                      ),
                    ),
                    Positioned.fromRect(
                      rect: star,
                      child: Transform(
                        alignment: const Alignment(0, 0.2),
                        transform: Matrix4.identity()
                          ..translateByDouble(m.starX * star.width, m.starY * star.height, 0, 1)
                          ..rotateZ(m.starRot)
                          ..scaleByDouble(m.starScale, m.starScale, 1, 1),
                        child: Image.asset('assets/sora/sora-$name-star.png', fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  static const _deg = math.pi / 180;

  static ({double bodyY, double bodyRot, double sx, double sy, double shadow, double starX, double starY, double starRot, double starScale})
  _motion(SoraMood mood, double t) {
    final w = _wave(t);
    // default star: float up and tilt, same 3s feel as the design
    final sw = _wave((t * 0.8) % 1);
    var starX = 0.0, starY = -0.12 * sw, starRot = (-6 + 12 * sw) * _deg, starScale = 1 + 0.06 * sw;
    switch (mood) {
      case SoraMood.happy:
        return (
          bodyY: -0.05 * w,
          bodyRot: 0,
          sx: 1.02 - 0.03 * w,
          sy: 0.98 + 0.03 * w,
          shadow: 1 - 0.18 * w,
          starX: starX,
          starY: starY,
          starRot: starRot,
          starScale: starScale,
        );
      case SoraMood.clap:
        final h = _wave((t * 2) % 1); // two hops per cycle
        final side = t < 0.5 ? -1 : 1;
        return (
          bodyY: -0.06 * h,
          bodyRot: side * 3 * h * _deg,
          sx: 1.04 - 0.06 * h,
          sy: 0.96 + 0.06 * h,
          shadow: 1 - 0.18 * h,
          starX: starX,
          starY: starY,
          starRot: starRot,
          starScale: starScale,
        );
      case SoraMood.excited:
        // jump between 12% and 78% of the cycle, squash on landing
        final air = t < 0.12 || t > 0.78 ? 0.0 : math.sin((t - 0.12) / 0.66 * math.pi);
        final squash = t > 0.78 && t < 0.9 ? math.sin((t - 0.78) / 0.12 * math.pi) : 0.0;
        starY = -0.3 * air;
        starRot = t < 0.12 ? 0 : (t > 0.78 ? 2 * math.pi : (t - 0.12) / 0.66 * 2 * math.pi);
        starScale = 1 + 0.15 * air;
        return (
          bodyY: -0.16 * air,
          bodyRot: 0,
          sx: 1 + 0.06 * squash - 0.02 * air,
          sy: 1 - 0.07 * squash + 0.03 * air,
          shadow: 1 - 0.4 * air,
          starX: 0,
          starY: starY,
          starRot: starRot,
          starScale: starScale,
        );
      case SoraMood.confused:
        starX = -0.06 + 0.14 * w;
        starY = -0.10 * w;
        starRot = (-10 + 22 * w) * _deg;
        return (
          bodyY: -0.015 * w,
          bodyRot: (-3 + 6.5 * w) * _deg,
          sx: 1,
          sy: 1,
          shadow: 1,
          starX: starX,
          starY: starY,
          starRot: starRot,
          starScale: 1,
        );
    }
  }
}

/// Sora waving hello (the AI-animated clip, as an animated WebP).
class SoraWave extends StatelessWidget {
  const SoraWave({super.key, required this.width, required this.height, this.label = 'Sora waving hello'});

  final double width;
  final double height;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: Image.asset('assets/sora/sora-hi.webp', width: width, height: height, fit: BoxFit.contain, gaplessPlayback: true),
  );
}

/// The droplet app icon. Only for the splash screen and app-icon spots,
/// never as the in-app mascot (use [Sora] there).
class SoraDroplet extends StatelessWidget {
  const SoraDroplet({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/sora/sora-droplet.png', height: size, fit: BoxFit.contain, semanticLabel: 'LearNerd');
}
