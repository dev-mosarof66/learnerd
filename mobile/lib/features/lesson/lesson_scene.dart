import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The LessonIntro scene: two colleagues chatting over coffee (from the
/// design's inline SVG, 342 x 190).
const _sceneSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 342 190">
<rect width="342" height="190" fill="#EDE8FF"/>
<rect x="0" y="132" width="342" height="58" fill="#DCD3FF"/>
<rect x="232" y="26" width="82" height="58" rx="8" fill="#fff"/>
<path d="M244 70l14-16 12 10 10-14 22 20" fill="none" stroke="#B9AAFF" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="92" cy="62" r="24" fill="#8A5A44"/>
<path d="M68 58c2-20 44-22 48 0-8-8-38-8-48 0z" fill="#2B2140"/>
<path d="M54 140c0-30 16-46 38-46s38 16 38 46z" fill="#2F7DD1"/>
<rect x="84" y="86" width="16" height="12" fill="#8A5A44"/>
<circle cx="250" cy="66" r="24" fill="#F2C29B"/>
<path d="M224 70c-4-28 50-34 52-4 4 14-2 34-6 40 0-14-4-30-10-36-8 6-24 8-36 0z" fill="#3A2A1C"/>
<path d="M210 140c0-30 16-46 40-46s40 16 40 46z" fill="#FFC23D"/>
<rect x="242" y="88" width="16" height="10" fill="#F2C29B"/>
<rect x="128" y="132" width="86" height="10" rx="5" fill="#fff"/>
<rect x="138" y="112" width="18" height="20" rx="4" fill="#fff"/>
<rect x="186" y="112" width="18" height="20" rx="4" fill="#fff"/>
<path d="M140 104c2-4 6-4 6-8M188 104c2-4 6-4 6-8" stroke="#B9AAFF" stroke-width="3" fill="none" stroke-linecap="round"/>
<rect x="112" y="24" width="72" height="40" rx="14" fill="#fff"/>
<path d="M124 64l-6 12 18-12z" fill="#fff"/>
<circle cx="132" cy="44" r="5" fill="#00B3A1"/>
<circle cx="148" cy="44" r="5" fill="#00B3A1"/>
<circle cx="164" cy="44" r="5" fill="#00B3A1"/>
</svg>
''';

class LessonScene extends StatelessWidget {
  const LessonScene({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Two colleagues chatting over coffee before a meeting',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: AspectRatio(
        aspectRatio: 342 / 190,
        child: SvgPicture.string(_sceneSvg, fit: BoxFit.cover),
      ),
    ),
  );
}
