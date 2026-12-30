import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../format.dart';
import '../host.dart';
import '../l10n.dart';
import '../main.dart';
import '../src/rust/api/model.dart';
import '../steps.dart';
import '../theme.dart' show accentOf, methodTone, statusTone, systemBars, tonesOf;
import '../widgets/common.dart';
import '../widgets/swipe_away.dart';
import '../widgets/undo_bar.dart';
import 'flow_detail.dart';
import 'home.dart' show AppIcon;
import 'steps_report.dart';

void openSteps(BuildContext context, {int? step}) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => StepsScreen(first: step)));

/// The line of the capture card that turns the pictures of the screen on, under the one of
/// intercept. A tap on the name opens the steps.
class FilmCardRow extends StatelessWidget {
  const FilmCardRow({super.key});

  Future<void> _turn(BuildContext context, bool on) async {
    if (on && !capture.settings.filmExplained) {
      final sdk = await Host.sdkInt();
      if (!context.mounted) return;
      final go = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => _FilmSheet(oneApp: sdk >= 34),
      );
      if (go != true) return;
      capture.updateSettings((s) => s.filmExplained = true);
    }
    await steps.want(on, capturing: capture.running);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: steps,
    builder: (context, _) {
      final theme = Theme.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchCardRow(
            rowKey: const ValueKey('film-row'),
            switchKey: const ValueKey('film-card-switch'),
            icon: steps.wanted ? Icons.photo_camera : Icons.photo_camera_outlined,
            iconColor: steps.wanted ? accentOf(context) : null,
            title: t.filmScreen,
            onTap: () => openSteps(context),
            value: steps.wanted,
            onChanged: (on) => _turn(context, on),
          ),
          if (steps.ended && capture.running)
            Padding(
              padding: const EdgeInsets.fromLTRB(48, 0, 8, 10),
              child: Text(t.filmEnded, style: theme.textTheme.bodySmall?.copyWith(color: warnColor(context))),
            ),
        ],
      );
    },
  );
}

/// What the pictures are for and what gets into them, before Android asks for the first time.
class _FilmSheet extends StatelessWidget {
  const _FilmSheet({required this.oneApp});

  /// Android 14 and newer let the user share one app instead of the whole screen.
  final bool oneApp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget line(IconData icon, String text) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: accentOf(context)),
        const SizedBox(width: 14),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant))),
      ],
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.filmTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            line(Icons.photo_camera_outlined, t.filmText),
            const SizedBox(height: 14),
            line(oneApp ? Icons.crop_portrait : Icons.warning_amber_rounded, oneApp ? t.filmOneApp : t.filmWhole),
            const SizedBox(height: 24),
            FilledButton(key: const ValueKey('film-continue'), onPressed: () => Navigator.pop(context, true), child: Text(t.filmContinue)),
          ],
        ),
      ),
    );
  }
}

/// The steps on the overview: their pictures, the newest first.
class StepsCard extends StatelessWidget {
  const StepsCard({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: steps,
    builder: (context, _) {
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;
      final all = steps.list;
      return Container(
        key: const ValueKey('steps-card'),
        decoration: cardPanel(context),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => openSteps(context),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
                  child: Row(
                    children: [
                      Expanded(child: Text(t.steps, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
                      Text('${all.length}', style: theme.textTheme.titleSmall?.copyWith(color: scheme.onSurfaceVariant)),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right, size: 20, color: scheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 164 + MediaQuery.textScalerOf(context).scale(16) + 18,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                itemCount: all.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final s = all[all.length - 1 - i];
                  return Column(
                    children: [
                      StepPictureBox(
                        step: s,
                        after: s.after.state == PictureState.taken || s.before.state != PictureState.taken,
                        height: 164,
                        onTap: () => openSteps(context, step: s.id),
                      ),
                      const SizedBox(height: 6),
                      Text(stepClock(s), style: plain.copyWith(fontSize: 11.5, color: scheme.onSurfaceVariant)),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

String stepClock(StepInfo s) => formatTime(s.startedMs).substring(0, 8);

/// What was on the screen when request [id] was sent; nothing when it is in no step.
class FlowStep extends StatelessWidget {
  const FlowStep({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: steps,
    builder: (context, _) {
      final found = steps.of(id);
      if (found == null) return const SizedBox.shrink();
      final (at, step) = found;
      return Section(
        title: t.stepOnScreen,
        trailing: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: () => openSteps(context, step: step.id),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(t.stepN(at + 1))),
          ),
        ),
        child: StepSides(step: step, number: at + 1),
      );
    },
  );
}

/// Every step, the newest first: the screen before its requests and after their answers, and the
/// requests. A swipe deletes one; those picked are deleted together or go into a report.
class StepsScreen extends StatefulWidget {
  const StepsScreen({super.key, this.first});

  /// The step to show at the top.
  final int? first;

  @override
  State<StepsScreen> createState() => _StepsScreenState();
}

class _StepsScreenState extends State<StepsScreen> {
  /// The steps picked, by id; null: a tap opens things, it does not pick.
  Set<int>? _picked;

  void _pick(int id) => setState(() {
    final picked = _picked ??= {};
    if (!picked.remove(id)) picked.add(id);
  });

  void _stop() => setState(() => _picked = null);

  Future<void> _delete(Set<int> ids) async {
    final ok = await askDelete(context, title: t.stepsDeleteTitle(ids.length), text: t.stepsDeleteText, button: t.delete);
    if (!ok || !mounted) return;
    _stop();
    await steps.delete(ids);
  }

  void _report(Iterable<int> ids) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StepsReportScreen(ids: ids.toSet())));

  AppBar _bar(List<StepInfo> all) {
    // One of them may have gone since it was picked.
    final picked = _picked == null ? null : {for (final s in all) if (_picked!.contains(s.id)) s.id};
    if (picked == null) {
      return AppBar(
        title: screenTitle(t.steps),
        actions: [
          if (all.isNotEmpty) ...[
            IconButton(tooltip: t.choose, icon: const Icon(Icons.checklist), onPressed: () => setState(() => _picked = {})),
            IconButton(tooltip: t.report, icon: const Icon(Icons.share_outlined), onPressed: () => _report(all.map((s) => s.id))),
          ],
        ],
      );
    }
    return AppBar(
      leading: IconButton(tooltip: t.close, icon: const Icon(Icons.close), onPressed: _stop),
      title: screenTitle(t.stepsSelectedN(picked.length)),
      actions: [
        IconButton(
          tooltip: t.stepsSelectAll,
          icon: const Icon(Icons.select_all),
          onPressed: picked.length == all.length ? null : () => setState(() => _picked = {for (final s in all) s.id}),
        ),
        IconButton(tooltip: t.delete, icon: const Icon(Icons.delete_outline), onPressed: picked.isEmpty ? null : () => _delete(picked)),
        IconButton(tooltip: t.report, icon: const Icon(Icons.share_outlined), onPressed: picked.isEmpty ? null : () => _report(picked)),
      ],
    );
  }

  Widget _card(BuildContext context, List<StepInfo> all, int i) {
    final s = all[i];
    const margin = EdgeInsets.only(bottom: 12);
    final picked = _picked;
    final card = Padding(
      padding: margin,
      child: _StepCard(step: s, number: i + 1, picked: picked?.contains(s.id), onPick: () => _pick(s.id)),
    );
    // While steps are picked the row stays the same widget: what is open in it stays open.
    return SwipeAway(
      key: ValueKey(s.id),
      color: tonesOf(context).act.bg,
      radius: BorderRadius.circular(Radii.md),
      margin: margin,
      label: Icon(Icons.delete_outline_rounded, color: tonesOf(context).act.fg),
      confirmDismiss: (_) async => picked == null,
      onDismissed: (_) {
        steps.hide(s.id);
        offerUndo(context, t.deleted, undo: () => steps.restore(s.id), gone: () => steps.delete([s.id]));
      },
      child: card,
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([steps, capture]),
    builder: (context, _) {
      final all = steps.list;
      return PopScope(
        canPop: _picked == null,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _stop();
        },
        child: Scaffold(appBar: _bar(all), body: _list(context, all)),
      );
    },
  );

  Widget _list(BuildContext context, List<StepInfo> all) {
    if (all.isEmpty) return EmptyState(icon: Icons.photo_library_outlined, title: t.stepsEmptyTitle, text: t.stepsEmptyText);
    final places = {for (final (i, s) in all.indexed) s.id: i};
    // The asked one is where the list begins, the newer ones are over it; once it is deleted, the
    // one before it.
    final first = widget.first;
    final from = first == null ? -1 : all.lastIndexWhere((s) => s.id <= first);
    final top = from < 0 ? all.length - 1 : from;
    const center = ValueKey('steps-from');
    return CustomScrollView(
      center: center,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverList.builder(
            itemCount: all.length - 1 - top,
            itemBuilder: (context, i) => _card(context, all, top + 1 + i),
            findChildIndexCallback: (key) => switch (places[(key as ValueKey<int>).value]) {
              final at? when at > top => at - top - 1,
              _ => null,
            },
          ),
        ),
        SliverPadding(
          key: center,
          padding: EdgeInsets.fromLTRB(12, 12, 12, 12 + MediaQuery.paddingOf(context).bottom),
          sliver: SliverList.builder(
            itemCount: top + 1,
            itemBuilder: (context, i) => _card(context, all, top - i),
            findChildIndexCallback: (key) => switch (places[(key as ValueKey<int>).value]) {
              final at? when at <= top => top - at,
              _ => null,
            },
          ),
        ),
      ],
    );
  }
}

class _StepCard extends StatefulWidget {
  const _StepCard({required this.step, required this.number, required this.picked, required this.onPick});
  final StepInfo step;
  final int number;

  /// Whether it is picked; null while none are being picked.
  final bool? picked;
  final VoidCallback onPick;

  @override
  State<_StepCard> createState() => _StepCardState();
}

class _StepCardState extends State<_StepCard> {
  static const _few = 4;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.step;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final meta = plain.copyWith(color: scheme.onSurfaceVariant);
    final flows = [for (final id in s.flows) if (capture.flowOf(id.toInt()) case final f?) f];
    final background = [for (final id in s.background) if (capture.flowOf(id.toInt()) case final f?) f];
    // One that would be left out alone is shown instead of a button for it.
    final cut = !_all && flows.length > _few + 1;
    final apps = {for (final f in flows) if (f.app case final a?) a.package: a.label};
    final why = {for (final p in [s.before, s.after]) ?whyNoPicture(p.state)};
    final picked = widget.picked;
    final card = Container(
      decoration: cardPanel(context),
      foregroundDecoration: picked == true
          ? BoxDecoration(borderRadius: BorderRadius.circular(Radii.md), border: Border.all(color: accentOf(context), width: 2))
          : null,
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StepSides(step: s, number: widget.number),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(t.stepN(widget.number), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
                            if (picked != null)
                              Icon(picked ? Icons.check_circle : Icons.circle_outlined, size: 22, color: picked ? accentOf(context) : scheme.outline),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(stepClock(s), style: meta),
                        const SizedBox(height: 10),
                        for (final MapEntry(key: package, value: label) in apps.entries.take(2)) ...[
                          Row(
                            children: [
                              AppIcon(package: package, size: 16),
                              const SizedBox(width: 6),
                              Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: meta)),
                            ],
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(t.stepRequestsN(flows.length), style: meta),
                        if (background.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(t.stepBackgroundN(background.length), style: meta),
                        ],
                        for (final text in why) ...[
                          const SizedBox(height: 8),
                          Text(text, style: meta.copyWith(fontSize: 11.5)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: scheme.outlineVariant),
            const SizedBox(height: 4),
            for (final f in cut ? flows.take(_few) : flows) _StepFlow(f),
            if (_all) for (final f in background) _StepFlow(f, dim: true),
            if (cut || !_all && background.isNotEmpty)
              InkWell(
                onTap: () => setState(() => _all = true),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                  child: Text(
                    cut ? t.stepMoreN(flows.length - _few + background.length) : t.stepBackgroundN(background.length),
                    style: plain.copyWith(fontWeight: FontWeight.w600, color: accentOf(context)),
                  ),
                ),
              )
            else
              const SizedBox(height: 4),
          ],
        ),
      ),
    );
    return Semantics(
      selected: picked,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: picked == null ? null : widget.onPick,
        onLongPress: widget.onPick,
        child: IgnorePointer(ignoring: picked != null, child: card),
      ),
    );
  }
}

/// The screen before a step and after it, side by side; a tap opens a picture.
class StepSides extends StatelessWidget {
  const StepSides({super.key, required this.step, required this.number});
  final StepInfo step;
  final int number;

  static const _height = 172.0;

  @override
  Widget build(BuildContext context) {
    final dim = Theme.of(context).colorScheme.onSurfaceVariant;
    Widget side(bool after, String label) => SizedBox(
      width: StepPictureBox.widthOf(step, after: after, height: _height),
      child: Column(
        children: [
          StepPictureBox(
            step: step,
            after: after,
            height: _height,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StepPicturesScreen(step: step, number: number, after: after))),
          ),
          const SizedBox(height: 6),
          // No wider than the picture, however large the letters are.
          FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: plain.copyWith(color: dim))),
        ],
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        side(false, t.stepBefore),
        SizedBox(width: 26, height: _height, child: Icon(Icons.arrow_forward, size: 16, color: dim)),
        side(true, t.stepAfter),
      ],
    );
  }
}

/// Why there is no picture; null while it is on its way or there is one.
String? whyNoPicture(PictureState state) => switch (state) {
  PictureState.awaited || PictureState.taken => null,
  PictureState.protected => t.pictureProtected,
  PictureState.hidden => t.pictureHidden,
  PictureState.stopped => t.pictureStopped,
  PictureState.gone => t.pictureGone,
};

IconData noPictureIcon(PictureState state) => switch (state) {
  PictureState.protected => Icons.lock_outline,
  PictureState.hidden => Icons.visibility_off_outlined,
  PictureState.stopped => Icons.videocam_off_outlined,
  _ => Icons.hide_image_outlined,
};

/// A request of a step in one line: the method, the path, the status.
class _StepFlow extends StatelessWidget {
  const _StepFlow(this.flow, {this.dim = false});
  final FlowSummary flow;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final f = flow;
    final scheme = Theme.of(context).colorScheme;
    final http = f.method.isNotEmpty;
    final status = f.state == 'error' ? '✕' : f.status?.toString() ?? (f.state == 'active' ? '···' : '—');
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FlowDetailScreen(id: f.id.toInt()))),
      child: Opacity(
        opacity: dim ? 0.6 : 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              if (http) Pill(f.method, tone: methodTone(context, f.method)) else Pill('TLS', color: scheme.outline, filled: false),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  http && f.path.isNotEmpty ? f.path : f.host,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: plain.copyWith(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurface),
                ),
              ),
              const SizedBox(width: 8),
              Pill(status, tone: statusTone(context, f.status, f.state)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One side of a step: its picture, or a sign of why there is none.
class StepPictureBox extends StatelessWidget {
  const StepPictureBox({super.key, required this.step, required this.after, required this.height, this.onTap});
  final StepInfo step;
  final bool after;
  final double height;
  final VoidCallback? onTap;

  /// No box is wider for its height: a screen turned on its side is small in it, but two of them and
  /// the words beside fit on a narrow phone.
  static const _widest = 0.6;

  static double widthOf(StepInfo step, {required bool after, required double height}) {
    final (own, other) = after ? (step.after, step.before) : (step.before, step.after);
    // One without a picture is as wide as the other side.
    final shape = [own, other].where((p) => p.height > 0).firstOrNull;
    return height * math.min(shape == null ? 9 / 20 : shape.width / shape.height, _widest);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final own = after ? step.after : step.before;
    final taken = own.state == PictureState.taken;
    return SizedBox(
      width: widthOf(step, after: after, height: height),
      height: height,
      child: Material(
        color: scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.base), side: BorderSide(color: scheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: taken ? onTap : null,
          child: switch (own.state) {
            PictureState.taken => Ink.image(
              image: ResizeImage.resizeIfNeeded(null, (height * MediaQuery.devicePixelRatioOf(context)).round(), StepImage(step.id, after: after)),
              fit: own.width > own.height * _widest ? BoxFit.contain : BoxFit.cover,
              // Deleted meanwhile: the next list of steps says so.
              onImageError: (_, _) {},
            ),
            PictureState.awaited => const Center(child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))),
            _ => Center(child: Icon(noPictureIcon(own.state), size: 22, color: scheme.onSurfaceVariant)),
          },
        ),
      ),
    );
  }
}

/// The pictures of a step over the whole screen: before and after, swiped, zoomed with two fingers.
class StepPicturesScreen extends StatefulWidget {
  const StepPicturesScreen({super.key, required this.step, required this.number, required this.after});
  final StepInfo step;
  final int number;

  /// The one to begin with.
  final bool after;

  @override
  State<StepPicturesScreen> createState() => _StepPicturesScreenState();
}

class _StepPicturesScreenState extends State<StepPicturesScreen> {
  late final _sides = [
    if (widget.step.before.state == PictureState.taken) false,
    if (widget.step.after.state == PictureState.taken) true,
  ];
  late int _at = math.max(0, _sides.indexOf(widget.after));
  late final _pages = PageController(initialPage: _at);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      systemOverlayStyle: systemBars(Brightness.dark),
      title: Text('${t.stepN(widget.number)} · ${_sides[_at] ? t.stepAfter : t.stepBefore}'),
    ),
    body: PageView(
      controller: _pages,
      onPageChanged: (i) => setState(() => _at = i),
      children: [
        for (final after in _sides)
          SafeArea(
            minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: Image(
                  image: StepImage(widget.step.id, after: after),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(Icons.hide_image_outlined, size: 40, color: Colors.white54),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
