import 'package:flutter/material.dart';

/// A row a swipe either way takes away. What the swipe does ([label]) is on a coloured shape beside
/// the card, with rounded corners like the card's own; both are cut to the row's shape.
///
/// The colour comes up as the card starts to move and the card fades on its way out; once it is
/// gone the colour goes out while the rows around close the space.
class SwipeAway extends StatefulWidget {
  const SwipeAway({
    required Key super.key,
    required this.color,
    required this.radius,
    required this.label,
    required this.onDismissed,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.confirmDismiss,
  });

  final Color color;
  final BorderRadius radius;

  /// The space around the card that [child] has inside itself.
  final EdgeInsets margin;

  /// The icon (and word) on the side the card leaves.
  final Widget label;
  final ConfirmDismissCallback? confirmDismiss;
  final DismissDirectionCallback onDismissed;
  final Widget child;

  @override
  State<SwipeAway> createState() => _SwipeAwayState();
}

class _SwipeAwayState extends State<SwipeAway> with SingleTickerProviderStateMixin {
  /// Where the card is being moved to; null while it is in its place.
  DismissDirection? _to;

  /// How far, of the row's width.
  double _progress = 0;

  /// The colour going out after the card: 1 to 0, shorter than the closing of the space.
  late final _left = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);

  @override
  void dispose() {
    _left.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final to = _to;
    // All there well before the swipe counts (0.4 of the width), so the word is read in time.
    final shown = Curves.easeOut.transform((_progress / 0.2).clamp(0.0, 1.0));
    // The word waits for room: not cut in half on a narrow shape.
    final said = Curves.easeOut.transform(((_progress - 0.12) / 0.13).clamp(0.0, 1.0));
    return ClipRRect(
      clipper: _RowShape(widget.margin, widget.radius),
      // A card in its place is not cut: its own edge is drawn as it is.
      clipBehavior: to == null ? Clip.none : Clip.antiAlias,
      child: Stack(
        children: [
          if (to != null)
            Positioned.fill(
              child: FadeTransition(
                opacity: _left,
                child: ClipRRect(
                  clipper: _Uncovered(
                    progress: _progress,
                    margin: widget.margin,
                    radius: widget.radius,
                    left: (to == DismissDirection.startToEnd) == (Directionality.of(context) == TextDirection.ltr),
                  ),
                  child: ColoredBox(
                    color: widget.color.withValues(alpha: shown),
                    // Its own height while the row closes after the swipe: cut then, not squeezed.
                    child: OverflowBox(
                      alignment: to == DismissDirection.startToEnd ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                      minWidth: 0,
                      minHeight: 0,
                      maxHeight: double.infinity,
                      child: Padding(
                        padding: widget.margin + const EdgeInsets.symmetric(horizontal: 22),
                        child: Opacity(
                          opacity: said,
                          child: Transform.scale(scale: 0.8 + 0.2 * said, child: widget.label),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Dismissible(
            key: ValueKey((widget.key, 'swipe')),
            confirmDismiss: widget.confirmDismiss,
            onDismissed: widget.onDismissed,
            // The card is gone, the space begins to close.
            onResize: () {
              if (_left.value == 1) _left.reverse();
            },
            onUpdate: (d) {
              setState(() {
                _to = d.progress == 0 ? null : d.direction;
                _progress = d.progress;
              });
            },
            child: Opacity(opacity: 1 - Curves.easeIn.transform(_progress.clamp(0.0, 1.0)), child: widget.child),
          ),
        ],
      ),
    );
  }
}

/// The part of the row the card has left: a shape with corners of its own, a small gap away from the
/// card. It never lies under the card, which fades as it goes and would let the colour through.
class _Uncovered extends CustomClipper<RRect> {
  const _Uncovered({required this.progress, required this.margin, required this.radius, required this.left});
  final double progress;
  final EdgeInsets margin;
  final BorderRadius radius;
  final bool left;

  static const _gap = 6.0;

  @override
  RRect getClip(Size size) {
    final row = margin.deflateRect(Offset.zero & size);
    // The gap closes as the card leaves: the whole row is coloured at the end.
    final width = (size.width * progress - _gap * (1 - progress)).clamp(0.0, row.width);
    return radius.toRRect(Rect.fromLTWH(left ? row.left : row.right - width, row.top, width, row.height));
  }

  @override
  bool shouldReclip(_Uncovered old) => old.progress != progress || old.margin != margin || old.radius != radius || old.left != left;
}

class _RowShape extends CustomClipper<RRect> {
  const _RowShape(this.margin, this.radius);
  final EdgeInsets margin;
  final BorderRadius radius;

  @override
  RRect getClip(Size size) => radius.toRRect(margin.deflateRect(Offset.zero & size));

  @override
  bool shouldReclip(_RowShape old) => old.margin != margin || old.radius != radius;
}

/// A row that opens its space and fades in when it is put into a list already on the screen (added,
/// or brought back by Undo). With [animate] off it is just there.
class RowAppears extends StatefulWidget {
  const RowAppears({required Key super.key, required this.animate, required this.child});
  final bool animate;
  final Widget child;

  @override
  State<RowAppears> createState() => _RowAppearsState();
}

class _RowAppearsState extends State<RowAppears> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: widget.animate ? 0 : 1);
  late final _size = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  late final _fade = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.3, 1, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.forward();
  }

  @override
  void dispose() {
    _size.dispose();
    _fade.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizeTransition(
    sizeFactor: _size,
    child: FadeTransition(opacity: _fade, child: widget.child),
  );
}
