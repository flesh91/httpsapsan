import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../format.dart';
import '../intercept.dart';
import '../l10n.dart';
import '../main.dart';
import '../screens/flow_detail.dart';
import '../screens/home.dart' show AppIcon;
import '../screens/intercept.dart';
import '../src/rust/api/model.dart';
import 'common.dart';

/// Held requests on the phone: the countdown, a row with Let through and Drop, the section on
/// top of Traffic (and its short form on the Overview), and what a decision's result says.

/// What came of a hold, in words; null for a request that was not held.
String? heldOutcomeText(HoldOutcome o, {int? status}) => switch (o) {
      HoldOutcome.forwarded => t.heldOutcomeForwarded,
      HoldOutcome.modified => t.heldOutcomeModified,
      HoldOutcome.synthetic => t.heldOutcomeSynthetic(status ?? 502),
      HoldOutcome.aborted => t.heldOutcomeAborted,
      HoldOutcome.autoForwarded => t.heldOutcomeAutoForwarded,
      HoldOutcome.autoSynthetic => t.heldOutcomeAutoSynthetic(status ?? 502),
      HoldOutcome.autoAborted => t.heldOutcomeAutoAborted,
      HoldOutcome.clientGone => t.heldOutcomeGone,
      HoldOutcome.released => t.heldOutcomeReleased,
      HoldOutcome.notHeld || HoldOutcome.repeatDropped => null,
    };

/// Who decided, when it was not the timer or HttpSapsan itself.
String? heldDecidedByText(DecidedBy? by) => switch (by) {
      DecidedBy.web => t.heldDecidedWeb,
      DecidedBy.phone => t.heldDecidedPhone,
      _ => null,
    };

/// The outcome a decision of ours leads to, when the core took it (Ok).
HoldOutcome outcomeOfDecision(InterceptDecision d) => switch (d.kind) {
      DecisionKind.forward => d.edited == null ? HoldOutcome.forwarded : HoldOutcome.modified,
      DecisionKind.synthetic => HoldOutcome.synthetic,
      DecisionKind.abort => HoldOutcome.aborted,
      // Not a decision on the result: the request stays held.
      DecisionKind.extend => HoldOutcome.forwarded,
    };

/// What a result that is not Ok says, for a snack bar (null for Ok).
String? decideResultText(DecideResult r) => switch (r.status) {
      DecideStatus.ok => null,
      DecideStatus.alreadyDecided => [
          if (r.outcome != null) heldOutcomeText(r.outcome!),
          heldDecidedByText(r.decidedBy),
        ].whereType<String>().join(' · ').ifEmpty(t.heldNotHeld),
      DecideStatus.gone => t.heldOutcomeGone,
      DecideStatus.invalid => t.heldInvalid(r.error ?? ''),
      DecideStatus.notFound => t.heldNotHeld,
    };

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

/// Decides on a held request from a list row or the floating window's twin; a result that is
/// not Ok (the web page or the timer came first, the app left, an invalid edit) is said in a
/// snack bar.
Future<DecideResult> decideFromUi(BuildContext context, int hid, InterceptDecision decision) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  DecideResult r;
  try {
    r = await capture.decideHeld(hid, decision);
  } catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text(coreErrorText(e))));
    return const DecideResult(status: DecideStatus.notFound);
  }
  // Decided on this phone already (a tap on a row that was on its way out): nothing to say.
  final mine = r.status == DecideStatus.alreadyDecided && r.decidedBy == DecidedBy.phone;
  final text = mine ? null : decideResultText(r);
  if (text != null) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), persist: false));
  }
  return r;
}

/// "Don't hold this host / path" from a held request: the rule is added, the request goes on.
Future<DecideResult> skipFromUi(BuildContext context, {required int hid, required String host, String? path}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  DecideResult r;
  try {
    r = await capture.skipHeld(hid: hid, host: host, path: path);
  } catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text(coreErrorText(e))));
    return const DecideResult(status: DecideStatus.notFound);
  }
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(t.heldRuleAdded(path == null ? host : '$host$path')),
      persist: false,
      action: SnackBarAction(label: t.interceptRules, onPressed: () {
        final nav = navigatorOf(context);
        nav?.push(MaterialPageRoute(builder: (_) => const InterceptScreen()));
      }),
    ));
  return r;
}

NavigatorState? navigatorOf(BuildContext context) => context.mounted ? Navigator.maybeOf(context) : null;

/// The time left until a held request's deadline, rebuilt four times a second while its screen
/// shows (stopped in a hidden section) and until the deadline is a second gone.
class HeldClock extends StatefulWidget {
  const HeldClock({super.key, required this.deadlineMs, required this.builder});

  /// The deadline on the core's clock (epoch ms).
  final int deadlineMs;
  final Widget Function(BuildContext context, int remainingMs) builder;

  @override
  State<HeldClock> createState() => _HeldClockState();
}

class _HeldClockState extends State<HeldClock> {
  Timer? _tick;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(HeldClock old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final want = TickerMode.valuesOf(context).enabled && capture.heldRemainingMs(widget.deadlineMs) > -1000;
    if (want && _tick == null) {
      _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (!mounted) return;
        setState(() {});
        if (capture.heldRemainingMs(widget.deadlineMs) <= -1000) {
          _tick?.cancel();
          _tick = null;
        }
      });
    } else if (!want && _tick != null) {
      _tick!.cancel();
      _tick = null;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, capture.heldRemainingMs(widget.deadlineMs));
}

/// Whole seconds left, as the countdown shows them (never below zero).
int heldSeconds(int remainingMs) => remainingMs <= 0 ? 0 : (remainingMs / 1000).ceil();

/// A ring that empties as the time runs out, with the seconds in it.
class HeldRing extends StatelessWidget {
  const HeldRing({super.key, required this.remainingMs, required this.totalMs, this.size = 30, this.color});
  final int remainingMs;
  final int totalMs;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? interceptColor(context);
    final share = totalMs <= 0 ? 0.0 : (remainingMs / totalMs).clamp(0.0, 1.0);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(share, c, c.withValues(alpha: 0.18)),
        child: Center(
          child: Text(
            '${heldSeconds(remainingMs)}',
            maxLines: 1,
            style: plain.copyWith(fontSize: size * 0.36, fontWeight: FontWeight.w700, color: c, height: 1),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.share, this.color, this.track);
  final double share;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = math.max(2.0, size.width / 12);
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(rect, 0, math.pi * 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track);
    if (share > 0) {
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * share, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.share != share || old.color != color || old.track != track;
}

/// The whole time a request may be held: from when it was held to its deadline (moved on by +15 s).
int heldTotalMs(HeldItem h) => math.max(1, h.deadlineMs.toInt() - h.createdMs.toInt());

/// What happens when the time runs out, with the seconds left.
String heldAutoText(AutoAction a, int seconds) => switch (a) {
      AutoAction.forward => t.heldAutoForwardIn(seconds),
      AutoAction.synthetic => t.heldAutoDropIn(seconds),
      AutoAction.abort => t.heldAutoAbortIn(seconds),
    };

/// One held request: an orange edge, method and path, the host and app, the countdown, and
/// Let through and Drop. A tap opens the request's screen with its decision bar.
class HeldRow extends StatelessWidget {
  const HeldRow({super.key, required this.held, this.dense = false, this.margin});
  final HeldItem held;

  /// Around the card; by default the list's own (as [FlowRow]).
  final EdgeInsetsGeometry? margin;

  /// The Overview's short form: a little tighter.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final h = held;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final warn = interceptColor(context);
    final hid = h.hid.toInt();
    // A decision on its way: the buttons wait for it.
    final busy = capture.isDecidingHeld(hid);
    final shown = pathWithQuery(h.url);
    final q = shown.indexOf('?');
    final meta = plain.copyWith(fontSize: 11.5, color: scheme.onSurfaceVariant);
    return Card(
      key: ValueKey('held-row-$hid'),
      margin: margin ?? EdgeInsets.symmetric(horizontal: 10, vertical: dense ? 3 : 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FlowDetailScreen(id: h.flowId.toInt()))),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(width: 3, color: warn),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(10, dense ? 6 : 8, 0, dense ? 6 : 8),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Pill(h.method, tone: methodTone(context, h.method)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: q < 0 ? shown : shown.substring(0, q)),
                            if (q >= 0)
                              TextSpan(text: shown.substring(q), style: TextStyle(fontWeight: FontWeight.w400, color: scheme.onSurfaceVariant)),
                          ]),
                          maxLines: dense ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: plain.copyWith(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurface),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(children: [
                    if (h.app != null) ...[AppIcon(package: h.app!.package, size: 14), const SizedBox(width: 6)],
                    Expanded(child: Text(h.host, maxLines: 1, overflow: TextOverflow.ellipsis, style: meta)),
                  ]),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(
                child: HeldClock(
                  deadlineMs: h.deadlineMs.toInt(),
                  builder: (context, left) => Tooltip(
                    message: heldAutoText(h.autoAction, heldSeconds(left)),
                    child: HeldRing(remainingMs: left, totalMs: heldTotalMs(h), size: dense ? 26 : 30),
                  ),
                ),
              ),
            ),
            IconButton(
              key: ValueKey('held-forward-$hid'),
              tooltip: t.heldForward,
              icon: Icon(Icons.play_arrow_rounded, color: warn),
              onPressed: busy ? null : () => decideFromUi(context, hid, forwardDecision()),
            ),
            IconButton(
              key: ValueKey('held-drop-$hid'),
              tooltip: t.heldDropHint,
              icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
              onPressed: busy ? null : () => decideFromUi(context, hid, dropDecision),
            ),
            const SizedBox(width: 2),
          ]),
        ),
      ),
    );
  }
}

/// "Held (N)" with its rows, on top of Traffic; [max] rows and "View all" on the Overview.
/// Nothing while nothing is held.
class HeldSection extends StatelessWidget {
  const HeldSection({super.key, this.max, this.onViewAll});

  /// At most this many rows (the Overview), with [onViewAll] for the rest.
  final int? max;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final held = capture.interceptState?.held ?? const <HeldItem>[];
    if (held.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final warn = interceptColor(context);
    final dense = max != null;
    final rows = max == null ? held : held.take(max!).toList();
    return Column(
      key: const ValueKey('held-section'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(dense ? 4 : 14, 4, dense ? 0 : 6, 0),
          child: Row(children: [
            Icon(Icons.pause_circle_outline_rounded, size: 16, color: warn),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                t.heldSection(held.length),
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, color: warn),
              ),
            ),
            // A long label at a large text size gives way rather than push the row off screen.
            if (max != null && held.length > max! && onViewAll != null)
              Flexible(
                child: TextButton(
                  onPressed: onViewAll,
                  child: Text(t.viewAll('${held.length}'), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              )
            else if (held.length > 1)
              Flexible(
                child: TextButton(
                  key: const ValueKey('held-release-all'),
                  onPressed: () => releaseAllHeld(context),
                  child: Text(t.interceptReleaseAll, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              )
            else
              const SizedBox(height: 40),
          ]),
        ),
        // The Overview's list has its own side padding.
        for (final h in rows)
          HeldRow(key: ValueKey('held-${h.hid}'), held: h, dense: dense, margin: dense ? const EdgeInsets.symmetric(vertical: 3) : null),
        if (!dense) const SizedBox(height: 4),
      ],
    );
  }
}
