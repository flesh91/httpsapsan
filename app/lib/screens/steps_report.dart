import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../host.dart';
import '../l10n.dart';
import '../main.dart';
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart';
import '../steps.dart';
import '../theme.dart' show accentOf, systemBars;
import '../widgets/common.dart';
import 'steps.dart' show noPictureIcon, stepClock, whyNoPicture;

/// A picture in the report, when it is not the one of the step.
class _Changed {
  bool out = false;

  /// What is painted over, from 0 to 1 of the picture's sides.
  List<Rect> covers = const [];

  /// The picture with that, as it goes into the report.
  Uint8List? painted;
}

/// A report of steps, before it is saved or shared. The app cannot tell what is private on a
/// picture, so all of them are looked through here: the buttons come after the last one.
class StepsReportScreen extends StatefulWidget {
  const StepsReportScreen({super.key, required this.ids});
  final Set<int> ids;

  @override
  State<StepsReportScreen> createState() => _StepsReportScreenState();
}

class _StepsReportScreenState extends State<StepsReportScreen> {
  bool _hide = true;
  bool _bodies = true;
  bool _busy = false;
  final _changed = <(int, bool), _Changed>{};

  /// The pictures that were on the screen: no other gets into the report.
  final _seen = <(int, bool)>{};

  /// With their numbers in the list, the oldest first.
  List<(int, StepInfo)> get _steps => [
    for (final (i, s) in steps.list.indexed)
      if (widget.ids.contains(s.id)) (i + 1, s),
  ];

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _takeOut(int step, bool after, {required bool out}) => setState(() => (_changed[(step, after)] ??= _Changed()).out = out);

  Future<void> _paint(StepInfo step, bool after) async {
    final own = after ? step.after : step.before;
    final before = _changed[(step.id, after)]?.covers ?? const [];
    final covers = await Navigator.of(context).push<List<Rect>>(
      MaterialPageRoute(
        builder: (_) => PaintScreen(
          picture: StepImage(step.id, after: after),
          size: Size(own.width.toDouble(), own.height.toDouble()),
          covers: before,
        ),
      ),
    );
    if (covers == null || !mounted) return;
    try {
      final picture = covers.isEmpty ? null : await core.stepPicture(step: step.id, after: after);
      final painted = picture == null ? null : await Host.paintPicture(picture, covers);
      if (!mounted) return;
      setState(
        () => (_changed[(step.id, after)] ??= _Changed())
          ..covers = covers
          ..painted = painted,
      );
    } catch (e) {
      // It goes nowhere with what was to be hidden on it.
      if (!mounted) return;
      _takeOut(step.id, after, out: true);
      _say(coreErrorText(e));
    }
  }

  ReportPicture _picture(StepInfo step, bool after) {
    final state = (after ? step.after : step.before).state;
    final changed = _changed[(step.id, after)];
    return ReportPicture(
      instead: switch (state) {
        PictureState.taken => changed?.out != true && _seen.contains((step.id, after)) ? null : t.reportTakenOut,
        _ => whyNoPicture(state) ?? '',
      },
      painted: changed?.painted,
    );
  }

  Future<ReportRequest> _request(List<(int, StepInfo)> chosen) async {
    final flows = [for (final (_, s) in chosen) for (final id in s.flows) ?capture.flowOf(id.toInt())];
    final apps = {for (final f in flows) if (f.app case final a?) a.package: a.label};
    String two(int n) => n.toString().padLeft(2, '0');
    String day(StepInfo s) {
      final d = DateTime.fromMillisecondsSinceEpoch(s.startedMs);
      return '${d.year}-${two(d.month)}-${two(d.day)}';
    }

    final days = {for (final (_, s) in chosen) day(s)};
    final zone = DateTime.fromMillisecondsSinceEpoch(chosen.first.$2.startedMs).timeZoneOffset;
    final hours = zone.inMinutes.abs();
    return ReportRequest(
      language: t.lang,
      title: apps.isEmpty ? t.steps : apps.values.take(3).join(', '),
      about: [
        for (final MapEntry(key: package, value: label) in apps.entries)
          '${[label, ?await Host.appVersion(package)].join(' ')} · $package',
        ?await Host.phone(),
        ['HttpSapsan', ?await Host.version()].join(' '),
        '${days.join(', ')}, UTC${zone.isNegative ? '-' : '+'}${two(hours ~/ 60)}:${two(hours % 60)}',
      ],
      notes: [if (_hide) t.reportNoteHidden, t.reportNoteTime],
      steps: [
        for (final (n, s) in chosen)
          ReportStep(
            id: s.id,
            title: t.stepN(n),
            time: days.length > 1 ? '${day(s)} ${stepClock(s)}' : stepClock(s),
            background: t.stepBackgroundN(s.background.length),
            before: _picture(s, false),
            after: _picture(s, true),
          ),
      ],
      showSecrets: !_hide,
      bodies: _bodies,
      words: ReportWords(
        before: t.stepBefore,
        after: t.stepAfter,
        request: t.request,
        response: t.response,
        messages: t.messages(0).split(' (').first,
        hidden: t.reportHidden,
        cut: t.reportCut('{size}'),
        notDecrypted: t.notDecryptedTitle,
        ms: t.unitMs,
        s: t.unitS,
        b: t.unitB,
        kb: t.unitKB,
        mb: t.unitMB,
        point: t.decimalSeparator,
      ),
    );
  }

  Future<void> _make({required bool share}) async {
    final chosen = _steps;
    if (chosen.isEmpty) return;
    setState(() => _busy = true);
    try {
      final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final path = await Host.reportFile('httpsapsan-steps-$stamp.html');
      await core.stepsReport(report: await _request(chosen), path: path);
      if (share) {
        await Host.shareReport(path);
      } else {
        final saved = await Host.saveReport(path);
        if (mounted) _say(t.savedTo(saved));
      }
    } catch (e) {
      if (mounted) _say(coreErrorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: screenTitle(t.report)),
    body: ListenableBuilder(
      listenable: steps,
      builder: (context, _) {
        final chosen = _steps;
        final theme = Theme.of(context);
        if (chosen.isEmpty) return EmptyState(icon: Icons.photo_library_outlined, title: t.stepsEmptyTitle, text: t.stepsEmptyText);
        return ListView.builder(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.paddingOf(context).bottom),
          itemCount: chosen.length + 2,
          itemBuilder: (context, i) {
            if (i == 0) return _options(theme);
            if (i > chosen.length) return _buttons();
            final (n, s) = chosen[i - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: t.stepN(n),
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      children: [
                        TextSpan(
                          text: '  ${stepClock(s)}',
                          style: plain.copyWith(fontWeight: FontWeight.w400, color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _side(s, false)),
                      const SizedBox(width: 12),
                      Expanded(child: _side(s, true)),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    ),
  );

  Widget _options(ThemeData theme) {
    final dim = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: cardPanel(context),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                SwitchListTile(
                  key: const ValueKey('report-hide'),
                  title: Text(t.reportHide),
                  subtitle: Text(_hide ? t.reportHideOn : t.reportHideOff, style: _hide ? dim : dim?.copyWith(color: warnColor(context))),
                  value: _hide,
                  onChanged: (on) => setState(() => _hide = on),
                ),
                SwitchListTile(
                  key: const ValueKey('report-bodies'),
                  title: Text(t.reportBodies),
                  value: _bodies,
                  onChanged: (on) => setState(() => _bodies = on),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 18),
          child: Text(t.reportReview, style: theme.textTheme.bodyMedium),
        ),
      ],
    );
  }

  Widget _side(StepInfo s, bool after) {
    final scheme = Theme.of(context).colorScheme;
    final own = after ? s.after : s.before;
    final changed = _changed[(s.id, after)];
    final out = changed?.out == true;
    final taken = own.state == PictureState.taken;
    if (taken) _seen.add((s.id, after));
    // One without a picture is as high as the other side.
    final shape = [own, after ? s.before : s.after].where((p) => p.height > 0).firstOrNull;
    final note = out ? t.reportTakenOut : whyNoPicture(own.state);
    final label = Expanded(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(after ? t.stepAfter : t.stepBefore, style: plain.copyWith(color: scheme.onSurfaceVariant)),
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final height = shape == null ? width : width * shape.height / shape.width;
        final cache = (width * MediaQuery.devicePixelRatioOf(context)).round();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: height,
              child: Material(
                color: scheme.surfaceContainerHighest,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.base), side: BorderSide(color: scheme.outlineVariant)),
                clipBehavior: Clip.antiAlias,
                child: taken && !out
                    ? InkWell(
                        onTap: () => _paint(s, after),
                        child: Ink.image(
                          image: ResizeImage.resizeIfNeeded(cache, null, switch (changed?.painted) {
                            final bytes? => MemoryImage(bytes) as ImageProvider,
                            null => StepImage(s.id, after: after),
                          }),
                          fit: BoxFit.cover,
                          onImageError: (_, _) {},
                        ),
                      )
                    : Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (own.state == PictureState.awaited)
                                const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              else
                                Icon(out ? Icons.hide_image_outlined : noPictureIcon(own.state), size: 24, color: scheme.onSurfaceVariant),
                              if (note != null) ...[
                                const SizedBox(height: 8),
                                Text(note, textAlign: TextAlign.center, style: plain.copyWith(color: scheme.onSurfaceVariant)),
                              ],
                            ],
                          ),
                        ),
                      ),
              ),
            ),
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  label,
                  if (taken && !out) ...[
                    IconButton(
                      tooltip: t.reportPaint,
                      iconSize: 20,
                      visualDensity: VisualDensity.compact,
                      color: changed?.painted == null ? null : accentOf(context),
                      icon: const Icon(Icons.brush_outlined),
                      onPressed: () => _paint(s, after),
                    ),
                    IconButton(
                      tooltip: t.reportTakeOut,
                      iconSize: 20,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.hide_image_outlined),
                      onPressed: () => _takeOut(s.id, after, out: true),
                    ),
                  ] else if (out)
                    IconButton(
                      tooltip: t.reportPutBack,
                      iconSize: 20,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.undo),
                      onPressed: () => _takeOut(s.id, after, out: false),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buttons() {
    const wait = SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          key: const ValueKey('report-save'),
          onPressed: _busy ? null : () => _make(share: false),
          icon: _busy ? wait : const Icon(Icons.file_download_outlined, size: 20),
          label: Text(t.reportSave),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const ValueKey('report-share'),
          onPressed: _busy ? null : () => _make(share: true),
          icon: const Icon(Icons.share_outlined, size: 20),
          label: Text(t.reportShare),
        ),
      ],
    );
  }
}

/// A picture over the whole screen, to paint parts of it over: one finger draws rectangles, two move
/// and zoom. Left in any way it gives the rectangles there are.
class PaintScreen extends StatefulWidget {
  const PaintScreen({super.key, required this.picture, required this.size, required this.covers});
  final ImageProvider picture;

  /// Of the picture, in its pixels.
  final Size size;

  /// From 0 to 1 of its sides.
  final List<Rect> covers;

  @override
  State<PaintScreen> createState() => _PaintScreenState();
}

class _PaintScreenState extends State<PaintScreen> {
  late final _covers = [...widget.covers];

  /// The fingers on the screen.
  final _fingers = <int>{};
  Offset? _from;
  Rect? _drawn;

  void _down(PointerDownEvent e, Offset at) => setState(() {
    _fingers.add(e.pointer);
    // With a second finger it is no rectangle but a zoom.
    _from = _fingers.length == 1 ? at : null;
    _drawn = null;
  });

  void _move(Offset at) {
    if (_from case final from?) setState(() => _drawn = Rect.fromPoints(from, at));
  }

  void _up(PointerEvent e) => setState(() {
    _fingers.remove(e.pointer);
    // A touch that hardly moved is none.
    if (_drawn case final r? when r.width * widget.size.width > 6 && r.height * widget.size.height > 6) _covers.add(r);
    _from = _drawn = null;
  });

  @override
  Widget build(BuildContext context) => PopScope<List<Rect>>(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) Navigator.pop(context, _covers);
    },
    child: Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        systemOverlayStyle: systemBars(Brightness.dark),
        title: screenTitle(t.reportPaint),
        actions: [
          IconButton(tooltip: t.undo, icon: const Icon(Icons.undo), onPressed: _covers.isEmpty ? null : () => setState(_covers.removeLast)),
          IconButton(tooltip: t.done, icon: const Icon(Icons.check), onPressed: () => Navigator.pop(context, _covers)),
        ],
      ),
      body: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(t.reportPaintHint, textAlign: TextAlign.center, style: plain.copyWith(fontSize: 13, color: Colors.white70)),
            ),
            Expanded(
              child: InteractiveViewer(
                maxScale: 6,
                panEnabled: _fingers.length > 1,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final fitted = applyBoxFit(BoxFit.contain, widget.size, box.biggest).destination;
                    final at = Alignment.center.inscribe(fitted, Offset.zero & box.biggest);
                    // One drawn past the edge ends at it.
                    Offset inside(Offset p) => Offset(
                      math.min(1, math.max(0, (p.dx - at.left) / at.width)),
                      math.min(1, math.max(0, (p.dy - at.top) / at.height)),
                    );
                    return Listener(
                      key: const ValueKey('paint'),
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) => _down(e, inside(e.localPosition)),
                      onPointerMove: (e) => _move(inside(e.localPosition)),
                      onPointerUp: _up,
                      onPointerCancel: _up,
                      child: Stack(
                        children: [
                          Positioned.fromRect(
                            rect: at,
                            child: Image(
                              image: widget.picture,
                              fit: BoxFit.fill,
                              errorBuilder: (_, _, _) => const Icon(Icons.hide_image_outlined, size: 40, color: Colors.white54),
                            ),
                          ),
                          Positioned.fromRect(rect: at, child: CustomPaint(painter: _Covers([..._covers], _drawn))),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Covers extends CustomPainter {
  const _Covers(this.covers, this.drawn);
  final List<Rect> covers;

  /// The one under the finger: what it covers can still be seen.
  final Rect? drawn;

  @override
  void paint(Canvas canvas, Size size) {
    Rect real(Rect r) => Rect.fromLTRB(r.left * size.width, r.top * size.height, r.right * size.width, r.bottom * size.height);
    // The edge tells a rectangle from a dark screen; it is not in the report.
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white60;
    for (final r in covers) {
      canvas
        ..drawRect(real(r), Paint()..color = Colors.black)
        ..drawRect(real(r), edge);
    }
    if (drawn case final r?) {
      canvas
        ..drawRect(real(r), Paint()..color = Colors.black54)
        ..drawRect(real(r), edge);
    }
  }

  @override
  bool shouldRepaint(_Covers old) => true;
}
