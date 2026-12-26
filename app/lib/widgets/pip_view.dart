import 'dart:async';

import 'package:flutter/material.dart';

import '../capture.dart';
import '../intercept.dart';
import '../l10n.dart';
import '../screens/intercept.dart' show interceptColor;
import '../src/rust/api/model.dart';
import 'brand.dart';
import 'common.dart';
import 'held.dart';

/// What the small picture-in-picture window shows, whatever screen was open:
/// the capture state and total, the share and count of each status class in the filter colours,
/// requests per second for the last 30 seconds, and the newest requests. While a request is
/// held, the oldest one takes the place of the counts and the chart: method, path and the time
/// left; the window's own buttons (Android's) let it through or drop it.
/// Deep Navy in the dark theme, light surfaces in the light one, like the rest of the app. No
/// frames inside: the window is narrow (some 130 dp) and a frame itself. MainActivity makes it
/// 9:16 and see-through, so its text takes the darker (in the dark theme lighter) shades of the
/// status colours; the bright ones are for the line of shares.
class PipView extends StatefulWidget {
  const PipView({super.key, required this.flows, required this.live, this.held = const []});
  final List<FlowSummary> flows;
  final bool live;

  /// The held requests, oldest first.
  final List<HeldItem> held;

  @override
  State<PipView> createState() => _PipViewState();
}

/// Keeps the app's screens under the small [window] while there is one, so they are as they were
/// left once it is opened again: what was typed, the scroll, the dialogs. They are neither painted
/// nor ticking, and keep the size they had: laid out in the window, they would overflow and lose
/// their places.
class UnderPip extends StatefulWidget {
  const UnderPip({super.key, required this.window, required this.child});

  /// Null while the app has the whole screen.
  final Widget? window;
  final Widget child;

  @override
  State<UnderPip> createState() => _UnderPipState();
}

class _UnderPipState extends State<UnderPip> {
  /// Narrower than any screen or half of a split one (Android gives those 220 dp at least): the
  /// small window already, or still, as its size comes apart from the word that it opened or closed.
  static const _narrowest = 200.0;

  /// The whole screen's measures.
  MediaQueryData? _screen;

  @override
  Widget build(BuildContext context) {
    final window = widget.window;
    var media = MediaQuery.of(context);
    if (window == null && media.size.shortestSide >= _narrowest) _screen = media;
    final screen = _screen;
    final kept = screen != null && !identical(screen, media);
    if (kept) {
      media = media.copyWith(
        size: screen.size,
        // Without the keyboard: it goes when the app is left.
        viewInsets: EdgeInsets.zero,
        padding: screen.viewPadding,
        viewPadding: screen.viewPadding,
        systemGestureInsets: screen.systemGestureInsets,
        displayFeatures: screen.displayFeatures,
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: window != null,
          child: TickerMode(
            enabled: window == null,
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: kept ? screen.size.width : null,
              maxWidth: kept ? screen.size.width : null,
              minHeight: kept ? screen.size.height : null,
              maxHeight: kept ? screen.size.height : null,
              child: MediaQuery(data: media, child: widget.child),
            ),
          ),
        ),
        ?window,
      ],
    );
  }
}

/// The window's colours for the current theme.
class _PipColors {
  const _PipColors({
    required this.bg,
    required this.tile,
    required this.fg,
    required this.muted,
    required this.accent,
    required this.live,
  });
  final Color bg, tile, fg, muted, accent, live;

  static _PipColors of(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (theme.look.isDark) {
      final header = HeaderColors.of(context);
      return _PipColors(
        bg: scheme.surface,
        tile: scheme.surfaceContainer,
        fg: scheme.onSurface,
        muted: header.muted,
        accent: header.accent,
        live: const Color(0xFFFF4D61),
      );
    }
    return _PipColors(
      bg: scheme.surface,
      tile: scheme.surfaceContainer,
      fg: scheme.onSurface,
      muted: scheme.onSurfaceVariant,
      accent: scheme.primary,
      live: tonesOf(context).dangerStrong,
    );
  }
}

class _PipViewState extends State<PipView> with SingleTickerProviderStateMixin {

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _syncPulse();
    // The chart moves on even when no request arrives.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.live) setState(() {});
    });
  }

  @override
  void didUpdateWidget(PipView old) {
    super.didUpdateWidget(old);
    if (old.live != widget.live) _syncPulse();
  }

  void _syncPulse() {
    if (widget.live) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flows = widget.flows;
    final counts = <String, int>{'2xx': 0, '3xx': 0, '4xx': 0, 'error': 0};
    for (final f in flows) {
      var s = FlowFilter.statusOf(f);
      if (s == '5xx') s = 'error';
      if (counts.containsKey(s)) counts[s] = counts[s]! + 1;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final perSecond = List<int>.filled(30, 0);
    for (final f in flows.reversed) {
      final age = (now - f.startedMs.toInt()) ~/ 1000;
      if (age >= 30) break;
      if (age >= 0) perSecond[29 - age]++;
    }

    final c = _PipColors.of(context);
    return Material(
      color: c.bg,
      child: DefaultTextStyle(
        // The app's own font; a style from nothing would take the phone's.
        style: Theme.of(context).textTheme.bodySmall!.copyWith(color: c.fg, fontSize: 10, letterSpacing: 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 10, 11, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // State and total.
                  Row(
                    children: [
                      const BrandHead(height: 16),
                      const SizedBox(width: 6),
                      RepaintBoundary(
                        child: FadeTransition(
                          opacity: _pulse.drive(Tween(begin: 0.35, end: 1.0)),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: widget.live ? c.live : c.muted),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${flows.length}',
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1, fontFeatures: [FontFeature.tabularFigures()]),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  if (widget.held.isNotEmpty)
                    _HeldCard(held: widget.held.first, more: widget.held.length - 1, colors: c)
                  else ...[
                    // The share of each status class, then its count under it.
                    _Share(counts: counts, colors: c),
                    const SizedBox(height: 6),
                    Row(
                      children: [for (final cls in counts.keys) Expanded(child: _Count(cls: cls, value: counts[cls]!, colors: c))],
                    ),
                  ],
                ],
              ),
            ),
            if (widget.held.isEmpty) ...[
              const SizedBox(height: 8),
              // From edge to edge; its place stays empty until there is something to draw.
              SizedBox(
                height: 26,
                child: flows.isEmpty
                    ? null
                    : RepaintBoundary(key: const ValueKey('pip-pace'), child: CustomPaint(painter: _Pace(perSecond, c.accent))),
              ),
            ],
            const SizedBox(height: 6),
            // The newest requests; the last one fades out instead of being cut by the edge.
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    itemCount: flows.length < 30 ? flows.length : 30,
                    itemExtent: 17,
                    itemBuilder: (context, i) => _Row(flow: flows[flows.length - 1 - i], colors: c),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: IgnorePointer(
                      child: Container(
                        height: 20,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [c.bg.withValues(alpha: 0), c.bg],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The oldest held request, in the place and the manner of the counts: what it is, large; the time
/// left as a thin line and in seconds; how many more wait. The colour of holding tells it from
/// the requests under it, with no frame.
class _HeldCard extends StatelessWidget {
  const _HeldCard({required this.held, required this.more, required this.colors});
  final HeldItem held;
  final int more;
  final _PipColors colors;

  @override
  Widget build(BuildContext context) {
    final line = interceptColor(context);
    final warn = statusClassTone(context, '3xx').fg;
    final path = pathWithQuery(held.url).split('?').first;
    return HeldClock(
      key: const ValueKey('pip-held'),
      deadlineMs: held.deadlineMs.toInt(),
      builder: (context, left) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Where the shares are otherwise.
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: (left / heldTotalMs(held)).clamp(0.0, 1.0),
              minHeight: 4,
              color: line,
              backgroundColor: line.withValues(alpha: 0.2),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: Text(
                  held.method,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: warn, height: 1.1),
                ),
              ),
              Text(
                t.interceptSeconds(heldSeconds(left)),
                key: const ValueKey('pip-held-seconds'),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: warn, height: 1.1, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            path,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: colors.fg, height: 1.2),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Expanded(
                child: Text(
                  t.heldBadge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: colors.muted, height: 1.2),
                ),
              ),
              if (more > 0)
                Text('+$more', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: colors.muted, height: 1.2)),
            ],
          ),
        ],
      ),
    );
  }
}

/// One thin line cut by status class, each part as long as its share; a plain line while there is
/// nothing to share out.
class _Share extends StatelessWidget {
  const _Share({required this.counts, required this.colors});
  final Map<String, int> counts;
  final _PipColors colors;

  @override
  Widget build(BuildContext context) {
    final parts = [for (final e in counts.entries) if (e.value > 0) e];
    final total = parts.fold(0, (sum, e) => sum + e.value);
    Widget line(Color color) => Container(height: 4, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)));
    if (parts.isEmpty) return line(colors.tile);
    return Row(
      children: [
        for (final (i, e) in parts.indexed) ...[
          if (i > 0) const SizedBox(width: 2),
          // A single error among hundreds is still seen.
          Expanded(flex: (e.value * 100 ~/ total).clamp(5, 100), child: line(statusClassColor(context, e.key))),
        ],
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.cls, required this.value, required this.colors});
  final String cls;
  final int value;
  final _PipColors colors;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          // Four digits in a quarter of the window.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$value',
              maxLines: 1,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: value == 0 ? colors.muted : colors.fg, height: 1.1),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            // 5xx and requests that failed without an answer.
            cls == 'error' ? 'ERR' : cls,
            style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: value == 0 ? colors.muted : statusClassTone(context, cls).fg, height: 1.125),
          ),
        ],
      );
}

/// The end of [path], which tells requests of one service apart: `/api/v2/users/42/orders` is
/// `…/42/orders`. A short path stays whole.
@visibleForTesting
String pathTail(String path) {
  final parts = [for (final p in path.split('?').first.split('/')) if (p.isNotEmpty) p];
  return parts.length < 3 ? '/${parts.join('/')}' : '…/${parts.sublist(parts.length - 2).join('/')}';
}

class _Row extends StatelessWidget {
  const _Row({required this.flow, required this.colors});
  final FlowSummary flow;
  final _PipColors colors;

  @override
  Widget build(BuildContext context) {
    final f = flow;
    final http = f.method.isNotEmpty;
    final failed = f.state == 'error';
    final color = failed || f.status != null ? statusClassTone(context, FlowFilter.statusOf(f)).fg : colors.muted;
    return Row(
      children: [
        SizedBox(
          width: 25,
          child: Text(
            // Not decrypted: no status will come.
            failed ? 'ERR' : f.status?.toString() ?? (http ? '···' : 'TLS'),
            maxLines: 1,
            style: TextStyle(fontWeight: FontWeight.w800, color: color),
          ),
        ),
        Expanded(
          // The endpoint says more than the host, which is the same in most rows; a TLS row
          // that was not decrypted has no path, only its host.
          child: Text(
            http && f.path.isNotEmpty ? pathTail(f.path) : f.host,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: http ? colors.fg : colors.muted),
          ),
        ),
      ],
    );
  }
}

/// Requests per second as a smooth line over a fading fill, oldest on the left.
class _Pace extends CustomPainter {
  _Pace(this.values, this.color);
  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final most = values.fold<int>(1, (m, v) => v > m ? v : m);
    final step = size.width / (values.length - 1);
    double y(int i) => size.height - 1 - values[i] / most * (size.height - 3);
    final line = Path()..moveTo(0, y(0));
    for (var i = 1; i < values.length; i++) {
      // Level at each second, so the curve never leaves the range between two of them.
      final x = i * step, mid = x - step / 2;
      line.cubicTo(mid, y(i - 1), mid, y(i), x, y(i));
    }
    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(covariant _Pace old) => true;
}
