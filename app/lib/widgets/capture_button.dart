import 'dart:async';

import 'package:flutter/material.dart';

import '../theme.dart';

/// HttpSapsan floating capture button, in the design system's colours.
///
/// A pill with a round chip on the left.
/// * idle    - solid primary (Cyber Blue), play on a darker disc.
/// * running - navy, with the stop square on a red disc and a blinking live dot: red only where it
///   means something.
/// * busy    - quiet surface with a spinner, not tappable.
///
/// The halo of the live dot comes and goes once a second, by a timer and in one step. An animation
/// there had the whole screen drawn anew at every frame for as long as the capture ran: half a core
/// and more. It runs only while [running] is true and [busy] is false.
/// The floating button's width in every state (Start, Stop, Add).
const double _fixedWidth = 148;

/// How opaque the button is where it floats: what it covers can be made out, its word stays
/// readable (contrast_test.dart).
const double captureButtonOpacity = 0.85;

class CaptureButton extends StatefulWidget {
  const CaptureButton({
    super.key,
    required this.running,
    required this.busy,
    required this.onPressed,
    required this.startLabel,
    required this.stopLabel,
    this.idleIcon = Icons.play_arrow_rounded,
    this.expand = false,
  });

  final bool running;
  final bool busy;
  final VoidCallback? onPressed;
  final String startLabel;
  final String stopLabel;

  /// The icon of the idle state: play for Start, another for a call to pick apps first.
  final IconData idleIcon;

  /// Fills the width it is given, with the content centred and the label shrinking rather
  /// than overflowing at a large text size.
  final bool expand;

  @override
  State<CaptureButton> createState() => _CaptureButtonState();
}

class _CaptureButtonState extends State<CaptureButton> {
  static const double _height = 52;
  static const double _border = 1.5;
  static const double _chip = 36;
  static const Duration _morph = Duration(milliseconds: 180);
  // A pill, as the button always was; the colours come from the design system.
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(_height / 2));

  static const Duration _blink = Duration(seconds: 1);

  /// Whether the halo of the live dot is there now.
  final ValueNotifier<bool> _halo = ValueNotifier(false);
  Timer? _timer;

  /// Off with the system's "remove animations", and while another screen lies over this one.
  bool _mayBlink = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mayBlink = TickerMode.valuesOf(context).enabled && !MediaQuery.disableAnimationsOf(context);
    _syncBlink();
  }

  @override
  void didUpdateWidget(CaptureButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.running != widget.running || oldWidget.busy != widget.busy) {
      _syncBlink();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _halo.dispose();
    super.dispose();
  }

  bool get _isLive => widget.running && !widget.busy;

  void _syncBlink() {
    if (_isLive && _mayBlink) {
      _timer ??= Timer.periodic(_blink, (_) => _halo.value = !_halo.value);
    } else {
      _timer?.cancel();
      _timer = null;
      _halo.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tones = tonesOf(context);
    final bool enabled = !widget.busy && widget.onPressed != null;
    final bool live = _isLive;
    final String label = widget.running ? widget.stopLabel : widget.startLabel;

    // Start: solid primary. Stop: navy, with red for its disc alone. Busy: a quiet surface with a
    // spinner.
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    // Only the ground lets the content through; the word, the icon and its disc stay solid.
    final Color fill = (widget.busy
        ? scheme.surfaceContainerHigh
        : widget.running
            ? (dark ? scheme.surfaceContainerHighest : scheme.inverseSurface)
            : scheme.primary).withValues(alpha: widget.expand ? 1 : captureButtonOpacity);
    final Color edge = widget.busy
        ? scheme.outline
        : widget.running
            ? (dark ? scheme.outline.withValues(alpha: 0.5) : Colors.transparent)
            : Colors.transparent;
    final Color ink = widget.busy
        ? scheme.onSurfaceVariant
        : widget.running
            ? (dark ? scheme.onSurface : scheme.onInverseSurface)
            : scheme.onPrimary;

    // The round chip on the left: play on a darker disc of the button's colour, stop as a
    // square on a red one, a spinner while busy.
    final Widget icon = widget.busy
        ? SizedBox.square(
            dimension: _chip,
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: CircularProgressIndicator(strokeWidth: 2.4, strokeCap: StrokeCap.round, color: scheme.primary),
            ),
          )
        : widget.running
            ? DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: tones.act.bg),
                child: SizedBox.square(
                  dimension: _chip,
                  child: Center(
                    child: SizedBox.square(
                      dimension: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: tones.act.fg, borderRadius: const BorderRadius.all(Radius.circular(3))),
                      ),
                    ),
                  ),
                ),
              )
            : DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color.alphaBlend(Colors.black.withValues(alpha: 0.28), scheme.primary),
                ),
                child: SizedBox.square(
                  dimension: _chip,
                  child: Icon(widget.idleIcon, size: 24, color: ink),
                ),
              );

    final Widget labelText = Text(
      label,
      maxLines: 1,
      // A floating button over the content: grows with the text size up to a point, so at the
      // largest sizes it still fits a narrow phone.
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: ink,
      ),
    );

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? widget.onPressed : null,
      // One width for Start, Stop and Add: the button does not jump when its label changes.
      child: SizedBox(
        // Start and Stop share one width; the wider "Add apps" shows only before anything is picked.
        width: widget.expand ? null : (label.length > 8 ? _fixedWidth + 72 : _fixedWidth),
        child: AnimatedContainer(
          duration: _morph,
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: _radius,
            border: Border.all(color: edge, width: _border),
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? widget.onPressed : null,
              customBorder: const StadiumBorder(),
              splashColor: ink.withValues(alpha: 0.16),
              highlightColor: ink.withValues(alpha: 0.08),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _height - 2 * _border),
                child: Padding(
                  // The round icon keeps its place on the left in every state; the label is centred
                  // in the rest, and the live dot's room is always kept on the right.
                  padding: const EdgeInsetsDirectional.fromSTEB(6.5, 4, 14, 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    children: <Widget>[
                      AnimatedSwitcher(duration: _morph, child: KeyedSubtree(key: ValueKey(label + widget.busy.toString()), child: icon)),
                      const SizedBox(width: 12),
                      Expanded(child: Center(heightFactor: 1, child: FittedBox(fit: BoxFit.scaleDown, child: labelText))),
                      const SizedBox(width: 8),
                      SizedBox.square(
                        dimension: 18,
                        child: live
                            ? RepaintBoundary(
                                child: CustomPaint(
                                  size: const Size.square(18),
                                  painter: _LiveDotPainter(_halo, (dark ? tones : AppTones.dark).danger.fg),
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Coral live dot, with a halo around it every other second.
class _LiveDotPainter extends CustomPainter {
  _LiveDotPainter(this.halo, this.color) : super(repaint: halo);

  final ValueNotifier<bool> halo;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    if (halo.value) canvas.drawCircle(center, 7.5, Paint()..color = color.withValues(alpha: 0.3));
    canvas.drawCircle(center, 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _LiveDotPainter oldDelegate) =>
      oldDelegate.halo != halo || oldDelegate.color != color;
}
