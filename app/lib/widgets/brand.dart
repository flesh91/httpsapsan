import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../theme.dart';

/// Brand colours (see the logo canvas): used where the theme alone is not enough.
const brandNavy = Color(0xFF071426);
const brandBlue = Color(0xFF087BDF);

/// The head in the warm theme: its white turns to cream and the blue of its eye to olive. The web
/// page has the same numbers (#warm-brand).
const _warmHead = ColorFilter.matrix([
  1.583, -3.527, 2.718, 0, 0, //
  1.401, -3.211, 2.585, 0, 0, //
  2.298, -4.933, 3.324, 0, 0, //
  0, 0, 0, 1, 0, //
]);

const _draculaHead = ColorFilter.matrix([
  -0.001, 0.28, 0.693, 0, 0, //
  0.22, 0.226, 0.526, 0, 0, //
  0.621, -1.71, 2.037, 0, 0, //
  0, 0, 0, 1, 0, //
]);

/// The room the brand gets in a header on a screen [width] wide: all it needs, or what the fullest
/// header, on Traffic, leaves it with its six buttons close together. The same in every section, so
/// the brand does not change its size between them.
double brandRoom(double width) {
  final room = width - 2 * NavigationToolbar.kMiddleSpacing;
  return (room - 6 * _closest).clamp(128, 174);
}

/// The size of the name.
double get _nameSize {
  return 24;
}

/// The least width of a header button: still over the 24 of WCAG 2.2, with every button 48 high.
const _closest = 32.0;

/// The buttons of a section's header, [count] of them on the screen: as wide as usual, or closer
/// together where they would take the brand's room.
class HeaderActions extends StatelessWidget {
  const HeaderActions({super.key, required this.count, required this.children});
  final int count;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).width;
    final each = (screen - 2 * NavigationToolbar.kMiddleSpacing - brandRoom(screen)) / count;
    final row = Row(mainAxisSize: MainAxisSize.min, children: children);
    if (each >= 48) return row;
    return IconButtonTheme(
      data: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: Size(math.max(each, _closest), 48),
          maximumSize: Size(math.max(each, _closest), 48),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ).merge(IconButtonTheme.of(context).style),
      ),
      child: row,
    );
  }
}

/// The falcon head alone, in the colours of the theme. The white head is for the dark themes; the
/// light one has its own navy-and-blue head, with no plate around it.
class BrandHead extends StatelessWidget {
  const BrandHead({super.key, required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    final look = Theme.of(context).look;
    final head = Image.asset(
      look.isDark ? 'assets/brand/head.png' : 'assets/brand/head-light.png',
      height: height,
      filterQuality: FilterQuality.medium,
    );
    return look.ownBrand ? ColorFiltered(colorFilter: look == Look.warm ? _warmHead : _draculaHead, child: head) : head;
  }
}

/// The falcon head and the name, for the header, of one size in every
/// section ([brandRoom]). The name gives way to the head alone when there is no room for it.
class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final look = Theme.of(context).look;
      final head = BrandHead(height: look.isDark ? 30 : 28);
      if (c.maxWidth < 110) return Align(alignment: AlignmentDirectional.centerStart, child: head);
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: brandRoom(MediaQuery.sizeOf(context).width)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            head,
            const SizedBox(width: 10),
            Flexible(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Http',
                        style: TextStyle(color: HeaderColors.of(context).fg, fontWeight: FontWeight.w500),
                      ),
                      TextSpan(
                        text: 'Sapsan',
                        style: TextStyle(
                          color: look.ownBrand ? Theme.of(context).colorScheme.primary : brandBlue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  softWrap: false,
                  // The wordmark keeps the system face it was drawn in, whatever the interface font.
                  style: TextStyle(fontFamily: 'Roboto', fontSize: _nameSize, fontStyle: FontStyle.italic, letterSpacing: -0.2),
                ),
              ),
              ]),
            ),
          ],
        ),
      );
    },
  );
}

/// The full logo with NETWORK ANALYZER, on its own Deep Navy plate so it reads in both themes.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.height = 96});
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: brandNavy, borderRadius: BorderRadius.circular(20)),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    child: Image.asset(
      'assets/brand/lockup.png',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'HttpSapsan, network analyzer',
    ),
  );
}
