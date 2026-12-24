import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';

class _Slide {
  const _Slide(this.line1, this.line2, this.sub, this.asset, this.alt);

  final String line1;
  final String line2;
  final String sub;
  final String asset;
  final String alt;
}

const _slides = [
  _Slide(
    'English that fits',
    'your life',
    'No fixed syllabus. Lessons follow your level, your pace and your goals.',
    'assets/illustrations/welcome1.svg',
    'A cosy desk by a sunny window with a laptop showing an English chat, a plant and a mug',
  ),
  _Slide(
    'A plan that learns',
    'from you',
    'Every week your plan adapts to what you got right and where you got stuck.',
    'assets/illustrations/welcome2.svg',
    'A learner with headphones relaxing on a beanbag, looking at their phone while their weekly plan updates beside them',
  ),
  _Slide(
    'Small wins,',
    'every single day',
    'A few minutes a day builds a streak, and a streak builds confidence.',
    'assets/illustrations/welcome3.svg',
    'A cosy reading corner with an armchair, a lamp, a week calendar full of check marks and a phone showing a 12 day streak',
  ),
];

/// The three intro slides (swipe or CONTINUE). [page] is 1..3.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, this.page = 1});

  final int page;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late int _page = (widget.page - 1).clamp(0, _slides.length - 1);
  late final PageController _controller = PageController(initialPage: _page);

  @override
  void didUpdateWidget(WelcomeScreen old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page && _controller.hasClients) {
      _controller.jumpToPage((widget.page - 1).clamp(0, _slides.length - 1));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int i) => _controller.animateToPage(i, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);

  void _continue() {
    if (_page < _slides.length - 1) {
      _goTo(_page + 1);
    } else {
      context.go(Routes.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 12, AppSpace.screenX - 6, 0),
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          const SoraDroplet(size: 34),
                          const Spacer(),
                          TextButton(
                            onPressed: () => context.go(Routes.name),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              foregroundColor: AppColors.primaryInk,
                            ),
                            child: Text(
                              'SKIP',
                              style: AppText.button.copyWith(fontSize: 15, letterSpacing: 0.5, color: AppColors.primaryInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: _slides.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (_, i) => _SlideView(_slides[i]),
                    ),
                  ),
                ],
              ),
              // Bottom: fade over the illustration, dots and the CTA.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.background.withValues(alpha: 0), AppColors.background],
                      stops: const [0, 0.38],
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(AppSpace.screenX, 60, AppSpace.screenX, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _slides.length; i++)
                            Semantics(
                              button: true,
                              selected: i == _page,
                              label: 'Slide ${i + 1} of ${_slides.length}',
                              excludeSemantics: true,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _goTo(i),
                                child: SizedBox(
                                  width: 34,
                                  height: 32,
                                  child: Center(
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      width: i == _page ? 24 : 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: i == _page ? AppColors.primary : AppColors.tint300,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ChunkyButton(label: last ? 'Get started' : 'Continue', onPressed: _continue),
                    ],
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

class _SlideView extends StatelessWidget {
  const _SlideView(this.slide);

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScreenTitle(line1: slide.line1, line2: slide.line2, sub: slide.sub, size: 32),
              const SizedBox(height: 12),
              Container(
                width: 32,
                height: 5,
                decoration: BoxDecoration(color: AppColors.yellow, borderRadius: BorderRadius.circular(3)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: ClipRect(
            child: LayoutBuilder(
              builder: (context, c) {
                // Sit the illustration's floor under the faded CTA area when
                // there is room; on short screens keep its top in view instead.
                final natural = c.maxWidth * 440 / 390;
                final top = (c.maxHeight - 96 - natural).clamp(0.0, double.infinity);
                return Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: top,
                      height: natural,
                      child: Semantics(
                        image: true,
                        label: slide.alt,
                        child: SvgPicture(
                          SvgAssetLoader(slide.asset, colorMapper: AppColors.dark ? const _NightColors() : null),
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topCenter,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                    // Soft fade where the illustration meets the title.
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: 56,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [AppColors.background, AppColors.background.withValues(alpha: 0)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Dark variant of the welcome illustrations: the pale lavender walls,
/// white frames and desks turn into deep violets, so each scene reads as the
/// same room at night. Warm and brand colours (sunlit window, plants, Sora's
/// violet, the yellows) stay as drawn.
class _NightColors extends ColorMapper {
  const _NightColors();

  @override
  Color substitute(String? id, String elementName, String attributeName, Color color) {
    final hsl = HSLColor.fromColor(color);
    // Text: white stays white; dark ink on the drawn cards (now dark) turns
    // light, except the reply on the yellow bubble.
    if (elementName == 'text' || elementName == 'tspan') {
      return hsl.lightness < 0.45 && id != 'on-yellow' ? hsl.withLightness(0.88).toColor() : color;
    }
    final pale = hsl.lightness > 0.84;
    final cool = hsl.saturation < 0.2 || (hsl.hue >= 160 && hsl.hue <= 300);
    if (!pale || !cool) return color;
    // The wall's top colour is the light page background, which is why the
    // scene blends in seamlessly; it becomes the dark page background here.
    if (color.toARGB32() == 0xFFF3F8F8) return AppColors.background;
    if (hsl.lightness >= 0.99) return const HSLColor.fromAHSL(1, 250, 0.3, 0.25).toColor().withValues(alpha: color.a);
    // Other pale tones keep their distance from the background, in its hue.
    final bg = HSLColor.fromColor(AppColors.background);
    final l = (bg.lightness + (0.976 - hsl.lightness) * 1.6).clamp(bg.lightness, 0.30);
    return HSLColor.fromAHSL(color.a, bg.hue, bg.saturation, l).toColor();
  }
}
