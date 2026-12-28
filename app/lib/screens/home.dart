import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' as frb;

import '../flow_actions.dart';
import '../format.dart';
import '../host.dart';
import '../capture.dart';
import '../intercept.dart' show interceptMethods;
import '../l10n.dart';
import '../main.dart';
import '../root.dart';
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart';
import '../widgets/app_trust.dart';
import '../widgets/brand.dart';
import '../widgets/capture_button.dart';
import '../widgets/common.dart';
import '../widgets/live.dart';
import '../widgets/steady_list.dart';
import '../widgets/swipe_away.dart';
import 'analytics.dart';
import 'compose.dart';
import 'dashboard.dart';
import 'desktop.dart';
import 'intercept.dart';
import 'mocks.dart';
import '../mock.dart';
import '../widgets/held.dart';
import '../widgets/undo_bar.dart';
import '../theme.dart' show accentOf;
import 'apps.dart';
import 'cert_wizard.dart';
import 'certificate.dart';
import 'collections.dart';
import 'findings.dart';
import 'flow_detail.dart';
import 'settings.dart';
import 'welcome.dart';

/// The sections of the bottom navigation.
enum HomeTab { overview, traffic, hosts, analytics }

/// The section shown last. The home screen may be built anew (the activity was gone while capture
/// ran on), and should come back to the same section. The floating window leads back to it too.
HomeTab _lastTab = HomeTab.overview;

/// Starts the next home screen on the overview again, for tests.
@visibleForTesting
void debugResetHomeTab() => _lastTab = HomeTab.overview;

/// The main screen: five sections under a bottom navigation, as in the design. Each section is
/// built the first time it is opened and then kept, with its scroll, search and filters.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late HomeTab _tab = _lastTab;

  /// The Hosts section's kind filter ('all', 'decrypted', 'tunnelled'), which the overview sets.
  final _hostKind = ValueNotifier<String>('all');

  /// Builds a section. The pager calls it once per section, the first time the section is shown
  /// or dragged in, and keeps the widget: a rebuild of this screen does not rebuild the sections,
  /// each follows the capture by itself.
  Widget _buildPage(HomeTab tab) => switch (tab) {
    HomeTab.overview => DashboardTab(onOpenTraffic: () => _go(HomeTab.traffic), onOpenHosts: _openHosts),
    HomeTab.traffic => const _TrafficTab(),
    HomeTab.hosts => _HostsTab(kind: _hostKind),
    HomeTab.analytics => const AnalyticsScreen(),
  };

  /// Back was used once: until this ends, Back again leaves the app.
  Timer? _leaving;
  late final _lifecycle = AppLifecycleListener(onHide: _stay);

  void _stay() {
    if (_leaving == null) return;
    _leaving!.cancel();
    setState(() => _leaving = null);
  }

  /// Capture is on (Stop shows) and Settings allow the floating window: Back shrinks into it.
  bool get _floats => capture.sessionOn && capture.settings.floating;

  /// Back in any section. During capture with the floating window on, one is enough: the app
  /// shrinks into the window and nothing is left. Otherwise Back leaves, so the first one only
  /// says that another does, as other apps do. That one is the system's own (see canPop;
  /// MainActivity before Android 16), or goes to the background if the window is not to be had.
  Future<void> _back() async {
    // An open search closes first, as in other apps.
    if (_searches[_tab] case final search? when search.searching) {
      search.closeSearch();
      return;
    }
    if (_floats && await Host.enterPip()) {
      _stay();
      return;
    }
    if (!mounted) return;
    if (_leaving == null) {
      setState(() => _leaving = Timer(const Duration(seconds: 2), _stay));
      // A toast, not a snack bar: one with Undo may be up, and it must stay.
      await Host.toast(t.exitAgain);
      return;
    }
    _stay();
    await Host.toBackground();
  }

  void _go(HomeTab tab) {
    if (tab == _tab) return;
    // A search field left focused in a hidden section would keep the keyboard up.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = _lastTab = tab);
  }

  void _openHosts(String kind) {
    // Every host of that kind: a search or filter left in the section would hide some.
    capture.showAllHosts();
    _hostKind.value = kind;
    _go(HomeTab.hosts);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstRun());
    capture.openDesktopRequests.addListener(_openDesktop);
    capture.openHoldRequests.addListener(_openHold);
    // Asked before this screen was up.
    WidgetsBinding.instance.addPostFrameCallback((_) => _openHold());
    _lifecycle; // late: starts to listen here
  }

  @override
  void dispose() {
    capture.openDesktopRequests.removeListener(_openDesktop);
    capture.openHoldRequests.removeListener(_openHold);
    _leaving?.cancel();
    _lifecycle.dispose();
    _hostKind.dispose();
    super.dispose();
  }

  /// A tap on the desktop mode's notification.
  void _openDesktop() {
    if (mounted && !DesktopScreen.isOpen) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DesktopScreen()));
    }
  }

  /// A tap on the notification of a held request, or its Edit: the request opens, with the
  /// editor over it for Edit.
  Future<void> _openHold() async {
    final asked = capture.takeOpenHold();
    // Its editor is open, perhaps with changes: that is where to go on.
    if (asked == null || ComposeScreen.isEditing(asked.hid)) return;
    try {
      final held = await core.interceptHeldDetail(hid: asked.hid);
      capture.noteServerNow(held.serverNowMs.toInt());
      if (!mounted) return;
      final id = held.flowId.toInt(), edit = asked.edit ? asked.hid : null;
      if (FlowDetailScreen.showOpen(id, editHeld: edit)) return;
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FlowDetailScreen(id: id, editHeld: edit),
          ),
        ),
      );
    } catch (_) {
      // Decided meanwhile, or the time ran out.
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.heldNotHeld)));
    }
  }

  /// On the first start: what the app shows and does, then what it needs, notifications (the
  /// capture notification) and, if it was switched off, picture-in-picture, and the certificate.
  Future<void> _firstRun() async {
    while (capture.ca == null) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (!mounted) return;
    }
    if (!mounted) return;
    if (capture.settings.firstRunDone) {
      return;
    }
    // Kept only once answered: closed before that, it is asked again.
    final agreed = await WelcomeScreen.ask(context);
    await capture.updateSettings((s) => s.firstRunDone = true);
    if (!await Host.notificationsAllowed()) await Host.requestNotifications();
    if (capture.settings.floating && !await Host.pipAllowed() && mounted) {
      final open = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.picture_in_picture_alt_outlined),
          title: Text(t.pipOffTitle),
          content: Text(t.pipOffText),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.notNow)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.openSettings)),
          ],
        ),
      );
      if (open == true) await Host.openPipSettings();
    }
    if (agreed && mounted && !capture.trust.user && !capture.trust.system) {
      await CertWizard.open(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: capture,
      builder: (context, _) {
        return PopScope(
          canPop: _leaving != null && !_floats,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back();
          },
          child: Scaffold(
            // The sections run on under the bottom navigation.
            extendBody: true,
            body: _SectionPager(current: _tab, onSelect: _go, builder: _buildPage),
            // Start and Stop float over every section, in the same place. Here rather than in the
            // section, so snack bars push the button up. While nothing is picked it reads "Add apps"
            // and opens the picker.
            floatingActionButton: CaptureFab(),
            bottomNavigationBar: _BottomNav(current: _tab, onSelect: _go),
          ),
        );
      },
    );
  }
}

/// Opens the app picker, where the whole phone is a choice too.
void openAppPicker(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AppsScreen()));

/// The capture's Start / Stop button, as it floats over the traffic and the overview. While no app is picked and the whole phone was not chosen, Start would capture
/// nothing: the button invites to pick apps instead, in Start's own colours (not an error).
/// Built without const, so it follows the capture with the screen around it.
class CaptureFab extends StatelessWidget {
  const CaptureFab({super.key});

  @override
  Widget build(BuildContext context) {
    // Over the keyboard it would cover what little is left of the screen.
    if (MediaQuery.viewInsetsOf(context).bottom > 0) return const SizedBox.shrink();
    // A restart with a new app list keeps showing Stop (busy), not Start, for the second it takes.
    final running = capture.sessionOn;
    final pick = !running && !capture.settings.hasScope;
    return CaptureButton(
      running: running,
      busy: capture.busy || capture.restarting,
      startLabel: pick ? t.addAppsShort : t.start,
      stopLabel: t.stop,
      idleIcon: pick ? Icons.add_rounded : Icons.play_arrow_rounded,
      onPressed: capture.busy || capture.restarting
          ? null
          : running
          ? capture.stop
          : pick
          ? () => openAppPicker(context)
          // Start stays on the current section; it no longer jumps to Traffic.
          : () => startCapture(context),
    );
  }
}

/// The sections side by side, as a launcher's home screens. A horizontal swipe on free space drags
/// the section shown with the finger and brings the next one in from the screen's edge; let go,
/// it slides on to that section or springs back if the swipe was short. A tap on the bottom
/// navigation slides straight to the section picked, from the side it lies on, without
/// passing the sections between.
///
/// Cards that swipe away, horizontal lists and code that scrolls sideways sit deeper and win the
/// gesture, so only swipes on free space move the sections. A swipe that starts at the screen's
/// edge is left to the system's back gesture.
///
/// Built here rather than on a PageView: a PageView cannot leave the edges alone, it would pass
/// every section between on a jump from the bottom navigation, and it drops pages that scroll out
/// of view unless each keeps itself alive. Here every section is built the first time it is shown
/// or dragged in and then kept, with its scroll, search and filters. Only the sections on screen
/// are painted and ticking; the others are offstage with their tickers off, which also tells their
/// ShownListenableBuilder to stop following the capture. A frame of the slide only moves layers:
/// the sections are not rebuilt.
class _SectionPager extends StatefulWidget {
  const _SectionPager({required this.current, required this.onSelect, required this.builder});

  /// The section picked. A change from outside slides to it.
  final HomeTab current;

  /// Called when a swipe lands on another section, as soon as the finger lifts, so the bottom
  /// navigation and the floating button follow while the slide ends.
  final ValueChanged<HomeTab> onSelect;

  /// Builds a section, once.
  final Widget Function(HomeTab) builder;

  @override
  State<_SectionPager> createState() => _SectionPagerState();
}

class _SectionPagerState extends State<_SectionPager> with SingleTickerProviderStateMixin {
  static const _tabs = HomeTab.values;

  /// How far a section at the end of the row gives under a swipe that leads nowhere, in widths.
  static const _give = 0.06;

  /// How far the finger may pull past the end of the row, in widths, before the give stops. Kept
  /// short, so a turn of the finger moves the section again at once.
  static const _reach = 0.4;

  /// Below this part of a width a section counts as off the screen.
  static const _edge = 1e-3;

  static final _spring = SpringDescription.withDampingRatio(mass: 1, stiffness: 550, ratio: 1);
  static const _tolerance = Tolerance(distance: 0.002, velocity: 0.02);

  /// The sections laid side by side, in order: all of them, or for a slide from the bottom
  /// navigation to a far section only those on screen and the one it goes to.
  List<HomeTab> _row = _tabs;

  /// Where the screen stands on [_row], in widths: 1.4 shows the second section 40% gone to the
  /// left and the third coming in from the right.
  late final AnimationController _pos;

  /// What a running slide may show of [_pos], so a spring that runs past its end holds there and
  /// no gap opens beside a section.
  double _lo = double.negativeInfinity;
  double _hi = double.infinity;

  /// The sections built so far.
  final Map<HomeTab, Widget> _pages = {};

  /// The sections on screen now.
  late Set<HomeTab> _shown;

  /// The section the screen stands on, or a running slide ends on.
  late HomeTab _target;

  /// The section a running slide left from.
  HomeTab? _from;

  bool _tracking = false;

  /// The finger's place on the row, in widths, before the give past its ends.
  double _raw = 0;

  /// Where the swipe started, in widths, and how far the finger went, in pixels.
  double _start = 0;
  double _travel = 0;

  /// The swipe caught a slide on its way to another section: let go, it ends on the section
  /// showing the most.
  bool _caught = false;

  @override
  void initState() {
    super.initState();
    // Set here, not lazily: a lazy one would be read first after the section picked changed.
    _target = widget.current;
    _shown = {widget.current};
    _pos = AnimationController.unbounded(vsync: this, value: widget.current.index.toDouble())..addListener(_moved);
  }

  @override
  void didUpdateWidget(_SectionPager old) {
    super.didUpdateWidget(old);
    // Only a change of the section picked counts: this screen rebuilds with the capture all the
    // time, and a swipe calls onSelect for the section it is already headed to.
    if (widget.current != old.current && widget.current != _target) _jump(widget.current);
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  double get _width => context.size?.width ?? MediaQuery.sizeOf(context).width;

  bool get _instant => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// The place shown, within what the running slide allows.
  double get _at => _pos.value.clamp(_lo, _hi);

  Set<HomeTab> _onScreen() {
    final at = _at;
    return {
      for (var i = 0; i < _row.length; i++)
        if ((i - at).abs() < 1 - _edge) _row[i],
    };
  }

  /// Puts on stage the sections that came onto the screen and takes off those that left it. Only
  /// when that changes: a frame that just moves them rebuilds nothing.
  void _moved() {
    final shown = _onScreen();
    if (shown.length == _shown.length && shown.containsAll(_shown)) return;
    setState(() => _shown = shown);
  }

  /// Moves the screen to [at] on [row] without a frame showing anything else.
  void _place(List<HomeTab> row, double at, {double lo = double.negativeInfinity, double hi = double.infinity}) {
    setState(() {
      _row = row;
      _lo = lo;
      _hi = hi;
    });
    _pos.value = at;
    _moved();
  }

  /// Where the screen stands on the whole row of sections. A slide to a far section has only its
  /// ends on its row: the section showing the most keeps its place, the other one gives way to
  /// its real neighbour.
  double _onWholeRow() {
    final at = _at;
    if (identical(_row, _tabs)) return at;
    final i = at.round().clamp(0, _row.length - 1);
    return _row[i].index + at - i;
  }

  /// The give past the ends of the row, from the finger's place on it.
  double _resist(double raw) {
    final last = (_tabs.length - 1).toDouble();
    double give(double past) => _give * (1 - 1 / (1 + past * 3));
    if (raw < 0) return -give(-raw);
    if (raw > last) return last + give(raw - last);
    return raw;
  }

  /// The finger's place that gives [at], the inverse of [_resist].
  double _unresist(double at) {
    final last = (_tabs.length - 1).toDouble();
    double past(double give) => give >= _give * 0.999 ? _reach : ((1 / (1 - give / _give) - 1) / 3).clamp(0.0, _reach);
    if (at < 0) return -past(-at);
    if (at > last) return last + past(at - last);
    return at;
  }

  /// Slides to [to] from where the screen stands now, from the side it lies on. Called while this
  /// widget is about to build.
  void _jump(HomeTab to) {
    _tracking = false;
    final at = _at;
    _pos.stop();
    _from = _row[at.round().clamp(0, _row.length - 1)];
    _target = to;
    if (_instant) {
      _place(_tabs, to.index.toDouble());
      return;
    }
    // The sections on screen, in order, then the one picked beside them on its side. A section
    // on screen already is slid to from where it stands.
    var first = at.floor().clamp(0, _row.length - 1);
    var row = [
      for (var i = first; i < _row.length && i < at + 1 - _edge; i++)
        if ((i - at).abs() < 1 - _edge) _row[i],
    ];
    if (row.isEmpty) row = [_row[first]];
    first = _row.indexOf(row.first);
    var q = at - first;
    if (!row.contains(to) && to.index > row.first.index && to.index < row.last.index) {
      // Between two sections that are not neighbours: the one showing more stays.
      final i = q.round().clamp(0, row.length - 1);
      q -= i;
      row = [row[i]];
    }
    if (!row.contains(to)) {
      if (to.index > row.last.index) {
        row = [...row, to];
      } else {
        row = [to, ...row];
        q += 1;
      }
    }
    var end = row.indexOf(to).toDouble();
    // A run of neighbours is the whole row: a swipe that catches the slide goes on past it.
    final whole = [for (var i = 1; i < row.length; i++) row[i].index - row[i - 1].index].every((d) => d == 1);
    if (whole) {
      q += row.first.index;
      end += row.first.index;
      row = _tabs;
    }
    _place(row, q, lo: q < end ? q : end, hi: q < end ? end : q);
    _pos.animateTo(end, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic).then((_) => _done());
  }

  /// A slide has ended: the section it ended on stands alone on the whole row.
  void _done() {
    if (!mounted) return;
    _from = null;
    _place(_tabs, _target.index.toDouble());
  }

  void _dragStart(DragStartDetails d) {
    final mq = MediaQuery.of(context);
    final width = _width;
    // At least the system's gesture area, and never less than 32 dp. With the drag starting
    // where the finger came down, this is the point of touch, not where the slop was passed.
    final left = mq.systemGestureInsets.left < 32 ? 32.0 : mq.systemGestureInsets.left;
    final right = mq.systemGestureInsets.right < 32 ? 32.0 : mq.systemGestureInsets.right;
    final x = d.localPosition.dx;
    if (x <= left || x >= width - right) return;
    // Caught on its way, as a launcher's page: the drag goes on from where it is. Only a slide
    // to another section is caught: one springing back led nowhere.
    _caught = _pos.isAnimating && _from != null && _from != _target;
    final at = _onWholeRow();
    _pos.stop();
    _place(_tabs, at);
    _tracking = true;
    _travel = 0;
    _start = at;
    _raw = _unresist(at);
  }

  void _dragUpdate(DragUpdateDetails d) {
    if (!_tracking) return;
    _travel += d.delta.dx;
    // The whole row follows the finger: past the next section the one after it comes in. Past
    // the ends only a little give, and the finger's place stops a short way out, so turning back
    // moves the section at once.
    final last = (_tabs.length - 1).toDouble();
    _raw = (_raw - d.delta.dx / _width).clamp(-_reach, last + _reach);
    _pos.value = _resist(_raw);
  }

  void _dragEnd(DragEndDetails d) {
    if (!_tracking) return;
    _tracking = false;
    final velocity = d.primaryVelocity ?? 0;
    final at = _pos.value;
    final int to;
    if (velocity.abs() > 600 && _travel.abs() > 24) {
      // A fling goes on to the next section the way it was flung, even back.
      to = velocity < 0 ? at.floor() + 1 : at.ceil() - 1;
    } else {
      // A quarter of a width from where the swipe started is enough; a caught slide ends on the
      // section showing the most.
      final enough = _caught ? 0.5 : 0.25;
      final from = _start.roundToDouble();
      if (at >= from) {
        final i = at.floor();
        to = at - i > enough ? i + 1 : i;
      } else {
        final i = at.ceil();
        to = i - at > enough ? i - 1 : i;
      }
    }
    _settle(_tabs[to.clamp(0, _tabs.length - 1)], -velocity / _width);
  }

  void _dragCancel() {
    if (!_tracking) return;
    _tracking = false;
    _settle(_tabs[_pos.value.round().clamp(0, _tabs.length - 1)], 0);
  }

  /// Lets the row go to [to], on a spring that keeps the finger's speed, in widths a second.
  void _settle(HomeTab to, double velocity) {
    final at = _pos.value;
    final end = to.index.toDouble();
    _from = _tabs[_start.round().clamp(0, _tabs.length - 1)];
    _target = to;
    if (to != widget.current) widget.onSelect(to);
    if (_instant) {
      _done();
      return;
    }
    _lo = at < end ? at : end;
    _hi = at < end ? end : at;
    final simulation = SpringSimulation(_spring, at, end, velocity, tolerance: _tolerance);
    _pos.animateWith(simulation).then((_) => _done());
  }

  Widget _slot(HomeTab tab) {
    final shown = _shown.contains(tab);
    final page = shown || _pages.containsKey(tab) ? _pages[tab] ??= widget.builder(tab) : const SizedBox.shrink();
    return Offstage(
      offstage: !shown,
      child: TickerMode(
        enabled: shown,
        child: AnimatedBuilder(
          animation: _pos,
          builder: (context, child) {
            final i = _row.indexOf(tab);
            return FractionalTranslation(translation: Offset(i < 0 ? 0 : i - _at, 0), child: child);
          },
          child: RepaintBoundary(child: page),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    dragStartBehavior: DragStartBehavior.down,
    onHorizontalDragStart: _dragStart,
    onHorizontalDragUpdate: _dragUpdate,
    onHorizontalDragEnd: _dragEnd,
    onHorizontalDragCancel: _dragCancel,
    // A frame of a slide repaints the sections' places here, not the screen around them with
    // the bottom navigation and the floating button.
    child: RepaintBoundary(
      child: ClipRect(
        child: Stack(fit: StackFit.expand, children: [for (final tab in _tabs) _slot(tab)]),
      ),
    ),
  );
}

/// The bottom navigation of the design: five equal columns, icon over label, the current one in
/// the accent colour. Labels shrink rather than wrap or overflow at large text sizes.
class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.current, required this.onSelect});
  final HomeTab current;
  final ValueChanged<HomeTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = HeaderColors.of(context).accent;
    final items = [
      (HomeTab.overview, Icons.dashboard_outlined, Icons.dashboard, t.navOverview),
      (HomeTab.traffic, Icons.swap_vert, Icons.swap_vert, t.navTraffic),
      (HomeTab.hosts, Icons.dns_outlined, Icons.dns, t.hosts),
      (HomeTab.analytics, Icons.bar_chart_outlined, Icons.bar_chart, t.analytics),
    ];
    // Glass, as the header is: the page runs on under it.
    return GlassBar(
      color: scheme.surfaceContainerLow,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          // Off the screen's rounded corners: the outer labels were cut on a phone with them.
          minimum: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              for (final (tab, icon, selectedIcon, label) in items)
                Expanded(
                  child: Semantics(
                    selected: tab == current,
                    button: true,
                    label: label,
                    excludeSemantics: true,
                    child: InkWell(
                      key: ValueKey('nav-${tab.name}'),
                      onTap: () => onSelect(tab),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 58),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                tab == current ? selectedIcon : icon,
                                size: 22,
                                color: tab == current ? accent : scheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: tab == current ? accent : scheme.onSurfaceVariant,
                                    fontWeight: tab == current ? FontWeight.w700 : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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

/// Saves every request as a HAR file and says where, or why it could not.
Future<void> _exportHar(BuildContext context) async {
  // Not of the menu's context: a long export may outlive the section it was asked from.
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) => messenger.showSnackBar(SnackBar(content: Text(text)));
  try {
    // The core still has what was swiped away while its Undo is offered. No ids are all requests to
    // it, so with nothing left one that nothing has (the saved findings are below zero).
    final ids = [if (capture.hasHiddenFlows) for (final f in capture.sessionFlows) f.id.toInt()];
    if (capture.hasHiddenFlows && ids.isEmpty) ids.add(0);
    final har = await core.exportHar(ids: frb.Int64List.fromList(ids));
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    say(t.savedTo(await Host.saveFile('httpsapsan-$stamp.har', Uint8List.fromList(utf8.encode(har)))));
  } catch (e) {
    say(coreErrorText(e));
  }
}

/// The header's "⋮": a new request, Settings (opened now and then, so not a section of the bottom navigation),
/// the certificate, the apps to capture, the rules, the collections and the HAR export.
class MoreMenu extends StatelessWidget {
  const MoreMenu({super.key});

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    onSelected: (v) {
      switch (v) {
        case 'new':
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewRequestScreen()));
        case 'settings':
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
        case 'cert':
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CertificateScreen()));
        case 'apps':
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScopeAppsScreen()));
        case 'har':
          _exportHar(context);
        case 'intercept':
          openIntercept(context);
        case 'mocks':
          openMocks(context);
        case 'collections':
          openCollections(context);
      }
    },
    itemBuilder: (_) => [
      for (final (value, icon, label) in [
        ('new', Icons.add, t.newRequest),
        ('settings', Icons.settings_outlined, t.settings),
        ('cert', Icons.verified_user_outlined, t.certificate),
        ('apps', Icons.apps, t.appsToCapture),
        ('intercept', Icons.shield_outlined, t.interceptRulesMenu),
        ('mocks', mocksIcon, t.mocksMenu),
        ('collections', collectionsIcon, t.collections),
        ('har', Icons.file_download_outlined, t.exportHar),
      ])
        PopupMenuItem(
          value: value,
          child: Row(
            children: [
              // The menu sits outside the navy header: its icons take
              // the page's colours, not the header's white.
              Icon(icon, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(width: 12),
              // Wraps in large text: the menu is at most 280 dp wide.
              Flexible(child: Text(label)),
            ],
          ),
        ),
    ],
  );
}

/// What the capture has to say above a section: the certificate (on the traffic; the overview
/// has it as a line over its list), why Start failed, and the desktop mode's server.
class CaptureNotices extends StatelessWidget {
  const CaptureNotices({super.key, this.certNotes = true, this.desktopBar = true});
  final bool certNotes;

  /// The desktop mode's code and port.
  final bool desktopBar;

  @override
  Widget build(BuildContext context) {
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    final ca = capture.ca == null ? null : certNoticeOf(user: capture.trust.user, system: capture.trust.system);
    // At most part of the screen, scrolling beyond it: with a large text size several banners
    // would otherwise push the list below them off the screen.
    final notices = <Widget>[
      if (certNotes && ca == CertNotice.missing)
        MaterialBanner(
          content: Text(t.certMissing),
          actions: [TextButton(onPressed: () => CertWizard.open(context), child: Text(t.setUp))],
        ),
      if (capture.lastError != null)
        MaterialBanner(
          backgroundColor: Theme.of(context).colorScheme.errorContainer,
          content: Text(capture.lastError!),
          actions: [
            // Retry would do nothing with no app picked (start() needs a scope): offer the
            // picker instead, so the banner leads somewhere.
            if (!capture.running && !capture.settings.hasScope)
              TextButton(onPressed: () => openAppPicker(context), child: Text(t.selectApps))
            else
              TextButton(onPressed: () => startCapture(context), child: Text(t.retry)),
          ],
        ),
      // Only in the user store: say what that decrypts before Start, not as if it were all.
      // One line, and it can be closed: it comes back only when the certificate's state
      // changes. The full explanation is on the Certificate screen.
      if (certNotes && ca == CertNotice.userOnly && !capture.running && capture.settings.caNoteDismissed != _caKey())
        _UserCaNote(
          onTap: () => open(const CertificateScreen()),
          onClose: () => capture.updateSettings((s) => s.caNoteDismissed = _caKey()),
        ),
      if (desktopBar && capture.desktop != null) _DesktopBar(info: capture.desktop!),
      // Intercept on with nobody to decide once the app is left: no floating window (it shows
      // the held request with Let through and Drop) and no desktop web page.
      if (capture.running &&
          capture.interceptOn &&
          !capture.settings.desktopMode &&
          !capture.settings.floating &&
          !capture.holdsInNotifications)
        MaterialBanner(
          key: const ValueKey('intercept-banner'),
          leading: Icon(Icons.shield, color: interceptColor(context)),
          content: Text(t.interceptNoDecider),
          // A long text: the button goes under it, not beside it.
          forceActionsBelow: true,
          actions: [TextButton(onPressed: () => open(const DesktopScreen()), child: Text(t.interceptOpenDesktop))],
        ),
    ];
    if (notices.isEmpty) return const SizedBox.shrink();
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.4),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: notices),
      ),
    );
  }
}

/// The requests: search, quick filters and the filter sheet over the list.
class _TrafficTab extends StatefulWidget {
  const _TrafficTab();

  @override
  State<_TrafficTab> createState() => _TrafficTabState();
}

class _TrafficTabState extends State<_TrafficTab> implements _Search {
  // The search lives in the capture, which outlives this section (the home screen may be built
  // anew): the field opens with it, and follows it when "View all" clears it.
  late bool _searching = capture.query.isNotEmpty;
  late final _search = TextEditingController(text: capture.query);

  @override
  void initState() {
    super.initState();
    _searches[HomeTab.traffic] = this;
    capture.addListener(_followQuery);
  }

  void _followQuery() {
    if (!mounted || capture.query == _search.text) return;
    setState(() {
      _search.text = capture.query;
      _searching = capture.query.isNotEmpty;
    });
  }

  @override
  bool get searching => _searching;

  @override
  void closeSearch() {
    setState(() => _searching = false);
    _search.clear();
    capture.setQuery('');
  }

  @override
  void dispose() {
    if (_searches[HomeTab.traffic] == this) _searches.remove(HomeTab.traffic);
    capture.removeListener(_followQuery);
    _search.dispose();
    super.dispose();
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return ShownListenableBuilder(
      listenable: capture,
      builder: (context) {
        final flows = capture.visible;
        final filters = capture.filter.active;
        final narrowed = capture.trafficFiltered;
        final bar = _FilterBar.shows(capture.filter);
        return HidingScaffold(
          appBar: AppBar(
            title: _searching ? _HeaderSearch(controller: _search, hint: t.searchHint, onChanged: capture.setQuery) : const BrandTitle(),
            actions: [
              // Not const: they read the capture.
              HeaderActions(
                count: 4 + (capture.mocksActive ? 1 : 0) + (InterceptShield.shown ? 1 : 0),
                children: [
                  Badge(
                    isLabelVisible: filters > 0,
                    alignment: AlignmentDirectional.topEnd,
                    offset: const Offset(-6, 6),
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    textColor: Theme.of(context).colorScheme.onPrimary,
                    label: Text('$filters'),
                    child: IconButton(tooltip: t.filters, icon: const Icon(Icons.filter_list), onPressed: () => _showFilterSheet(context)),
                  ),
                  _SearchButton(
                    open: _searching,
                    onPressed: _searching ? closeSearch : () => setState(() => _searching = true),
                  ),
                  // Nothing to clear (only pinned requests stay anyway): off, as on the Hosts section.
                  IconButton(
                    key: const ValueKey('traffic-delete'),
                    tooltip: narrowed ? t.deleteShownFlows : t.clear,
                    icon: const Icon(Icons.delete_sweep_outlined),
                    onPressed: flows.any((f) => !f.pinned) ? () => _deleteShownFlows(context) : null,
                  ),
                  MocksIndicator(),
                  InterceptShield(),
                  const MoreMenu(),
                ],
              ),
            ],
          ),
          // Held requests wait for a decision: they do not leave with the list.
          pinned: _searching || (capture.interceptState?.held.isNotEmpty ?? false),
          below: [
            // Not const: these read the capture, and a const widget is not rebuilt with it.
            // The desktop mode's line is on the Overview alone.
            CaptureNotices(desktopBar: false),
            // Held requests on top, whatever the filters: each waits for a decision. At most
            // part of the screen, scrolling beyond it, so the list stays in view.
            if (capture.interceptState?.held.isNotEmpty ?? false)
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.42),
                child: SingleChildScrollView(child: HeldSection()),
              ),
          ],
          fixed: [
            // Not const, too.
            if (capture.all.isNotEmpty || capture.filter.active > 0) _QuickFilters(),
            if (bar) _FilterBar(total: capture.sessionFlows.length, shown: flows.length),
          ],
          body: (context) => flows.isEmpty
            ? capture.sessionFlows.isEmpty
                  ? _Empty(running: capture.running)
                  : _NoMatches(total: capture.sessionFlows.length, onReset: capture.showAllTraffic)
            : _FlowList(
                flows: flows,
                roomAbove: !bar,
                onOpen: (id) => _open(FlowDetailScreen(id: id)),
              ),
        );
      },
    );
  }
}

/// The search of a section, in place of the header's title while it is open.
/// The search of a section, for Back: see [_searches].
abstract interface class _Search {
  bool get searching;
  void closeSearch();
}

/// The sections with a search, while they are built.
final _searches = <HomeTab, _Search>{};

class _HeaderSearch extends StatelessWidget {
  const _HeaderSearch({required this.controller, required this.hint, required this.onChanged});
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = HeaderColors.of(context);
    return TextField(
      controller: controller,
      autofocus: true,
      style: TextStyle(color: colors.fg),
      cursorColor: colors.accent,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: colors.muted),
        border: InputBorder.none,
      ),
      onChanged: onChanged,
    );
  }
}

/// Opens the search of a section in its header, and closes it.
class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.open, required this.onPressed});
  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final words = MaterialLocalizations.of(context);
    return IconButton(
      key: const ValueKey('search-button'),
      tooltip: open ? words.closeButtonTooltip : words.searchFieldLabel,
      icon: Icon(open ? Icons.close : Icons.search),
      onPressed: onPressed,
    );
  }
}

/// Hosts of the whole session, whatever the traffic's filters: the cards of [_HostList]. The
/// section has its own search and filter, and a delete button for the hosts it shows.
class _HostsTab extends StatefulWidget {
  const _HostsTab({required this.kind});
  final ValueNotifier<String> kind;

  @override
  State<_HostsTab> createState() => _HostsTabState();
}

class _HostsTabState extends State<_HostsTab> implements _Search {
  // Kept in the capture, as the search of [_TrafficTab]: the field opens with it, and follows it
  // when the overview clears it.
  late bool _searching = capture.hostQuery.isNotEmpty;
  late final _search = TextEditingController(text: capture.hostQuery);
  ValueNotifier<String> get kind => widget.kind;

  @override
  void initState() {
    super.initState();
    _searches[HomeTab.hosts] = this;
    capture.addListener(_followQuery);
  }

  void _followQuery() {
    if (!mounted || capture.hostQuery == _search.text) return;
    setState(() {
      _search.text = capture.hostQuery;
      _searching = capture.hostQuery.isNotEmpty;
    });
  }

  @override
  bool get searching => _searching;

  @override
  void closeSearch() {
    setState(() => _searching = false);
    _search.clear();
    capture.setHostQuery('');
  }

  @override
  void dispose() {
    if (_searches[HomeTab.hosts] == this) _searches.remove(HomeTab.hosts);
    capture.removeListener(_followQuery);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ShownListenableBuilder(
      // The chips change what the delete button takes, so the bar follows them too.
      listenable: Listenable.merge([capture, kind]),
      builder: (context) {
        final groups = capture.sessionHostGroups;
        final shown = _shownHosts(groups, kind.value);
        final narrowed = _hostsNarrowed(kind.value);
        final toDelete = _HostsToDelete.of(shown);
        final filters = capture.hostFilter.active;
        final scheme = Theme.of(context).colorScheme;
        return HidingScaffold(
          appBar: AppBar(
            title: _searching
                ? _HeaderSearch(controller: _search, hint: t.searchHostsHint, onChanged: capture.setHostQuery)
                : const BrandTitle(),
            actions: [
              // Not const: they read the capture.
              HeaderActions(
                count: 4 + (capture.mocksActive ? 1 : 0) + (InterceptShield.shown ? 1 : 0),
                children: [
                  Badge(
                    isLabelVisible: filters > 0,
                    alignment: AlignmentDirectional.topEnd,
                    offset: const Offset(-6, 6),
                    backgroundColor: scheme.primary,
                    textColor: scheme.onPrimary,
                    label: Text('$filters'),
                    child: IconButton(
                      key: const ValueKey('hosts-filter'),
                      tooltip: t.hostsFilters,
                      icon: const Icon(Icons.filter_list),
                      onPressed: () => _showHostFilterSheet(context),
                    ),
                  ),
                  _SearchButton(
                    open: _searching,
                    onPressed: _searching ? closeSearch : () => setState(() => _searching = true),
                  ),
                  IconButton(
                    key: const ValueKey('hosts-delete'),
                    tooltip: narrowed ? t.deleteShownHosts : t.clear,
                    icon: const Icon(Icons.delete_sweep_outlined),
                    // Nothing shown, or only pinned requests that would stay: nothing to delete.
                    onPressed: toDelete.requests == 0 ? null : () => _deleteShownHosts(context, kind.value, narrowed: narrowed),
                  ),
                  MocksIndicator(),
                  InterceptShield(),
                  const MoreMenu(),
                ],
              ),
            ],
          ),
          pinned: _searching,
          fixed: [if (groups.isNotEmpty) _HostChips(groups: groups, shown: shown.length, kind: kind)],
          body: (context) => groups.isEmpty
              ? _Empty(running: capture.running, hosts: true)
              : _HostList(
                  groups: groups,
                  kind: kind,
                  onOpen: (h, m, p) => HostFlowsScreen.open(context, host: h, method: m, path: p),
                ),
        );
      },
    );
  }
}

/// The Hosts section narrows the session down: a chip other than "All", a search or a filter.
bool _hostsNarrowed(String kind) => kind != 'all' || capture.hostQuery.trim().isNotEmpty || capture.hostFilter.active > 0;

/// The hosts of [groups] the Hosts section shows: its chips ([kind]), filter and search.
List<HostGroup> _shownHosts(List<HostGroup> groups, String kind) {
  final q = hostSearchedFor(capture.hostQuery);
  final f = capture.hostFilter;
  return groups.where((g) {
    if (kind == 'decrypted' && !g.decrypted) return false;
    if (kind == 'tunnelled' && !g.metadataOnly) return false;
    if (!f.matches(g)) return false;
    if (q.isEmpty) return true;
    return searchFinds(g.host, q) || g.endpoints.keys.any((e) => _endpointFound(g.host, e.$2, q));
  }).toList();
}

/// With the host before the path, as in a pasted address.
bool _endpointFound(String host, String path, String q) => searchFinds('$host$path', q);

/// What the Hosts section's delete button takes: the ids of the unpinned requests of the hosts
/// shown (requests hidden while a snack bar offers Undo are not among them), the hosts that go
/// (those with at least one such request), and the pinned requests among them that stay.
class _HostsToDelete {
  _HostsToDelete(this.ids, this.hosts, this.pinned);
  final List<int> ids;
  final int hosts;
  final int pinned;

  int get requests => ids.length;

  factory _HostsToDelete.of(List<HostGroup> shown) {
    final shownHosts = {for (final g in shown) g.host};
    final ids = <int>[];
    final going = <String>{};
    var pinned = 0;
    if (shownHosts.isNotEmpty) {
      for (final f in capture.sessionFlows) {
        if (!shownHosts.contains(f.host)) continue;
        if (f.pinned) {
          pinned++;
        } else {
          ids.add(f.id.toInt());
          going.add(f.host);
        }
      }
    }
    return _HostsToDelete(ids, going.length, pinned);
  }
}

/// Deletes the hosts shown with their requests after a question; with nothing narrowing the
/// list down, everything goes, as the traffic's Clear does. Pinned requests stay either way.
/// The ids are counted as the question shows, and exactly those go: requests arriving while it
/// is open stay, and so do requests hidden while a snack bar offers Undo.
Future<void> _deleteShownHosts(BuildContext context, String kind, {required bool narrowed}) async {
  final what = _HostsToDelete.of(_shownHosts(capture.sessionHostGroups, kind));
  if (what.requests == 0) return;
  final ok = await _askDelete(
    context,
    title: narrowed ? t.deleteShownHostsTitle : t.clearAllTitle,
    text: t.deleteHostsText(what.hosts, what.requests, what.pinned),
    button: narrowed ? t.delete : t.clear,
  );
  if (ok) await _deleteCounted(what.ids, all: !narrowed);
}

/// The traffic's Clear, after the same question: every request, or with a search or a filter only
/// those shown, which the question then says. Pinned requests stay either way.
Future<void> _deleteShownFlows(BuildContext context) async {
  final narrowed = capture.trafficFiltered;
  final going = [for (final f in capture.visible) if (!f.pinned) f];
  final ids = [for (final f in going) f.id.toInt()];
  final pinned = capture.visible.length - going.length;
  if (going.isEmpty) return;
  final ok = await _askDelete(
    context,
    title: narrowed ? t.deleteShownFlowsTitle : t.clearAllTitle,
    text: narrowed ? t.deleteFlowsText(going.length, pinned) : t.deleteHostsText({for (final f in going) f.host}.length, going.length, pinned),
    button: narrowed ? t.delete : t.clear,
  );
  if (ok) await _deleteCounted(ids, all: !narrowed);
}

/// The core's Clear, for [all], would also take requests a pending Undo still needs: then the
/// [ids] go.
Future<void> _deleteCounted(List<int> ids, {required bool all}) =>
    all && !capture.hasHiddenFlows ? capture.clear() : capture.deleteFlowIds(ids);

Future<bool> _askDelete(BuildContext context, {required String title, required String text, required String button}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error, foregroundColor: Theme.of(c).colorScheme.onError),
            onPressed: () => Navigator.pop(c, true),
            child: Text(button),
          ),
        ],
      ),
    ) ??
    false;

/// Says what a swipe took away and offers Undo. [gone] deletes it for good once that is over: the
/// snack bar went, or the screen it was swiped on was left.
void _offerUndo(BuildContext context, String text, {required VoidCallback undo, required VoidCallback gone}) {
  final messenger = ScaffoldMessenger.of(context);
  var offered = true;
  showUndo(
    messenger,
    SnackBar(
      content: Text(text),
      persist: false,
      action: SnackBarAction(label: t.undo, onPressed: undo),
    ),
  ).then((reason) {
    if (offered && reason != SnackBarClosedReason.action) gone();
    offered = false;
  });
  ModalRoute.of(context)?.popped.then((_) {
    if (!offered) return;
    offered = false;
    gone();
    messenger.hideCurrentSnackBar();
  });
}

/// The apps to capture, from the menu: the picked apps as rows (a swipe removes one), and a
/// row that opens the picker; a big "+" while nothing is picked.
class ScopeAppsScreen extends StatelessWidget {
  const ScopeAppsScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: capture,
    builder: (context, _) => HidingScaffold(
      appBar: AppBar(title: screenTitle(t.selectedApps)),
      body: (context) => capture.settings.hasScope
          ? ListView(
              padding: clearOfHeader(context, const EdgeInsets.fromLTRB(12, 12, 12, 24)),
              // Not const: it reads the capture.
              children: [
                Container(
                  decoration: cardPanel(context),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ScopeAppsList(packages: true),
                ),
                const SizedBox(height: 12),
                Text(
                  t.swipeToRemove,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            )
          : const _AppsPickerEmpty(),
    ),
  );
}

/// The certificate is only in the user store: one line on what that means, which opens the
/// certificate screen.
String _caKey() => caTrustKey(capture.ca!.subjectHash, user: capture.trust.user, system: capture.trust.system);

class _UserCaNote extends StatelessWidget {
  const _UserCaNote({required this.onTap, required this.onClose});
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 4, 2),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.certUserOnlyShort,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              IconButton(
                onPressed: onClose,
                tooltip: t.close,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close, size: 16, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// While the desktop mode's server runs, capturing or not: its code and port (or that it waits
/// for Wi-Fi); a tap opens how to connect.
class _DesktopBar extends StatelessWidget {
  const _DesktopBar({required this.info});
  final DesktopInfo info;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      // As beside the Overview's cards under it.
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        key: const ValueKey('desktop-bar'),
        color: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.base),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DesktopScreen())),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 7, 6, 7),
            child: Row(
              children: [
                Icon(Icons.desktop_windows_outlined, size: 18, color: scheme.secondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    info.waitingWifi ? t.desktopBarWaiting : t.desktopBar(info.code, info.port),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: plain.copyWith(fontSize: 12.5, color: scheme.onSurface),
                  ),
                ),
                if (info.failedLogins > 0 || info.error != null)
                  Icon(Icons.warning_amber_rounded, size: 18, color: warnColor(context)),
                Icon(Icons.chevron_right, size: 18, color: scheme.outline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The empty list of [ScopeAppsScreen]: a big "+" that opens the picker.
class _AppsPickerEmpty extends StatelessWidget {
  const _AppsPickerEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 120,
              child: IconButton.filledTonal(
                onPressed: () => openAppPicker(context),
                tooltip: t.addApps,
                icon: const Icon(Icons.add, size: 64),
              ),
            ),
            const SizedBox(height: 16),
            Text(t.addApps, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(t.addAppsHint, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// The apps to capture as rows, shared by the overview and [ScopeAppsScreen], for a card around
/// them: the picked apps (or the whole phone), each removed by a swipe with Undo, and the row that
/// opens the picker. It does not scroll by itself: it goes into the list of the screen around it.
///
/// Built without const where its parent rebuilds with the capture, since it reads the capture.
class ScopeAppsList extends StatefulWidget {
  const ScopeAppsList({super.key, this.packages = false});

  /// With each app's package under its name.
  final bool packages;

  @override
  State<ScopeAppsList> createState() => _ScopeAppsListState();
}

class _ScopeAppsListState extends State<ScopeAppsList> {
  /// The apps on the screen already: one that joins them opens its row, the first ones are just there.
  Set<String>? _shown;

  /// Names asked for one by one until the list of the apps is there; '' while asked.
  final _names = <String, String>{};

  String _name(String package) {
    if (_names[package] case final name?) return name;
    _names[package] = '';
    Host.appLabel(package).catchError((_) => null).then((name) {
      if (mounted) setState(() => _names[package] = name ?? package);
    });
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final picked = capture.settings.onlyApps;
    final line = Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant);
    Widget column(List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows) row,
        _AddAppRow(onTap: () => openAppPicker(context)),
      ],
    );
    // Not const: it reads the capture when its removal asks to stop.
    final before = _shown;
    _shown = {...picked};
    if (capture.settings.captureWholePhone) return column([_WholePhoneRow(), line]);
    if (picked.isEmpty) return column(const []);
    return FutureBuilder<List<InstalledApp>>(
      // Names of the installed apps (cached).
      future: Host.listApps(),
      initialData: Host.knownApps,
      builder: (context, snap) {
        final labels = {for (final a in snap.data ?? const <InstalledApp>[]) a.package: a.label};
        return column([
          for (var i = 0; i < picked.length; i++)
            RowAppears(
              key: ValueKey(picked[i]),
              animate: before != null && !before.contains(picked[i]),
              child: Column(
                children: [
                  _AppRow(package: picked[i], label: labels[picked[i]] ?? (snap.hasData ? picked[i] : _name(picked[i])), index: i, showPackage: widget.packages),
                  line,
                ],
              ),
            ),
        ]);
      },
    );
  }
}

/// The least height of a row in [ScopeAppsList]: room for the name and one line under it, so a
/// row keeps its height when its app gets something to say.
double _scopeRowHeight(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context);
  return math.max(54, (scale.scale(14) * 1.45 + scale.scale(12) * 1.45 + 14).ceilToDouble());
}

/// What a swipe on a row of [ScopeAppsList] uncovers.
Widget _removeLabel(BuildContext context) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    Icon(Icons.delete_outline_rounded, color: tonesOf(context).act.fg),
    Text(t.removeShort, style: TextStyle(color: tonesOf(context).act.fg, fontSize: 11)),
  ],
);

final _scopeRowRadius = BorderRadius.circular(Radii.base);

/// Between a row of [ScopeAppsList] and the lines around it: what a swipe uncovers touches neither.
const _scopeRowGap = EdgeInsets.symmetric(vertical: 4);

/// One app in the list: a row that a swipe either way removes, with Undo in the snack bar instead
/// of a confirmation. While all is well it is the app's icon and name, with a small green sign on
/// the icon once the bypass works in it. Words come only with something to know (left without the
/// bypass, not decrypted) or to do, with a button that does it. A tap opens the details.
class _AppRow extends StatelessWidget {
  const _AppRow({required this.package, required this.label, required this.index, required this.showPackage});
  final String package;
  final String label;
  final int index;

  /// With the package under the name, while there is nothing else to say.
  final bool showPackage;

  /// Takes the app out of the list with its captured requests, with Undo in a snack bar: the
  /// requests are hidden meanwhile, and deleted once the snack bar goes without Undo. Pinned
  /// requests stay.
  Future<void> _remove(ScaffoldMessengerState messenger) async {
    final flows = capture.appFlowCount(package);
    // The token ties the deletion to this removal: a snack bar of an earlier removal of the same
    // app, closed just below, then deletes nothing.
    final token = capture.hideAppFlows(package);
    await capture.removeScopeApp(package);
    // The list can change during capture (from the overview): the VPN takes it on a restart,
    // once Undo is no longer offered, so an Undo restarts nothing.
    capture.scheduleRestart();
    unawaited(showUndo(
        messenger,
        SnackBar(
          content: Text(flows == 0 ? t.appRemoved(label) : t.appRemovedWithFlows(label, flows)),
          persist: false,
          action: SnackBarAction(
            label: t.undo,
            onPressed: () async {
              // Back through the exclusivity rule: a whole-phone choice made meanwhile ends.
              await capture.restoreScopeApp(package, index);
              capture.scheduleRestart();
            },
          ),
        ),
      ).then((reason) {
        if (reason != SnackBarClosedReason.action) capture.deleteAppFlows(package, token);
      }));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final surface = cardPanel(context).color!;
    final forecast = appForecast(package);
    final words = appTrustNote(package);
    // The texts serve in the middle of a line too.
    final text = words == null ? (showPackage ? package : null) : words[0].toUpperCase() + words.substring(1);
    return SwipeAway(
      key: ValueKey('app-$package'),
      color: tonesOf(context).act.bg,
      radius: _scopeRowRadius,
      margin: _scopeRowGap,
      label: _removeLabel(context),
      // The last app gone, capture has nothing left: it stops, after a short question. Once
      // stopped, the app is removed here rather than in onDismissed: with nothing picked the
      // overview has no list, and this row goes with it before its dismiss animation ends, so
      // onDismissed would never run.
      confirmDismiss: (_) async {
        final apps = capture.settings.onlyApps;
        if (!capture.running || apps.length != 1 || apps.first != package) return true;
        final messenger = ScaffoldMessenger.of(context);
        if (await confirmStopForEmptyScope(context)) await _remove(messenger);
        return false;
      },
      onDismissed: (_) => _remove(ScaffoldMessenger.of(context)),
      child: Padding(
        padding: _scopeRowGap,
        child: Material(
          color: surface,
          borderRadius: _scopeRowRadius,
          child: InkWell(
            borderRadius: _scopeRowRadius,
            onTap: forecast != null ? () => showAppTrust(context, forecast, label) : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: _scopeRowHeight(context) - _scopeRowGap.vertical),
              child: Row(
                children: [
                  const SizedBox(width: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: AppIcon(package: package, size: 32),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                        if (text != null)
                          Text(
                            text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks to stop a running capture whose last choice is being removed, and stops it. True when
/// capture no longer runs, so the removal can go on; false keeps the choice as it was.
Future<bool> confirmStopForEmptyScope(BuildContext context) async {
  final stop = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(t.lastAppTitle),
      content: Text(t.lastAppText),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.stopCapture)),
      ],
    ),
  );
  if (stop != true) return false;
  await capture.stop();
  // A stop that did not happen keeps the choice: the VPN must not go on without a scope.
  return !capture.running;
}

/// The whole phone as the scope: a row like an app's, with what it gives up. A swipe removes
/// the choice (asking to stop a running capture first), with Undo.
class _WholePhoneRow extends StatelessWidget {
  const _WholePhoneRow();

  /// Ends the whole-phone choice, with Undo in a snack bar.
  Future<void> _remove(ScaffoldMessengerState messenger) async {
    final restoreFilters = await capture.removeWholePhone();
    unawaited(showUndo(
        messenger,
        SnackBar(
          content: Text(t.appRemoved(t.wholePhone)),
          persist: false,
          action: SnackBarAction(
            label: t.undo,
            // Only the choice comes back: a stopped capture stays stopped. Apps picked
            // meanwhile are a newer choice: Undo then leaves them, rather than dropping
            // them without the question that turning the whole phone on asks.
            onPressed: () {
              if (!capture.settings.canRestoreWholePhone) return;
              capture.chooseWholePhone();
              restoreFilters();
            },
          ),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SwipeAway(
      key: const ValueKey('whole-phone'),
      color: tonesOf(context).act.bg,
      radius: _scopeRowRadius,
      margin: _scopeRowGap,
      label: _removeLabel(context),
      // As with the last app: once capture stops, the choice is removed here, since the row
      // leaves the overview with its list before onDismissed could run.
      confirmDismiss: (_) async {
        if (!capture.running) return true;
        final messenger = ScaffoldMessenger.of(context);
        if (await confirmStopForEmptyScope(context)) await _remove(messenger);
        return false;
      },
      onDismissed: (_) => _remove(ScaffoldMessenger.of(context)),
      child: Padding(
        padding: _scopeRowGap,
        child: Material(
          color: cardPanel(context).color,
          borderRadius: _scopeRowRadius,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.smartphone_rounded, size: 20, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.wholePhoneTitle, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(t.wholePhoneNote, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The last row: opens the app picker.
class _AddAppRow extends StatelessWidget {
  const _AddAppRow({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = accentOf(context);
    return InkWell(
      key: const ValueKey('add-app-card'),
      borderRadius: _scopeRowRadius,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: _scopeRowHeight(context)),
        child: Row(
          children: [
            const SizedBox(width: 4),
            SizedBox.square(dimension: 32, child: Icon(Icons.add_rounded, color: color)),
            const SizedBox(width: 12),
            // Wraps at a large text size instead of overflowing the row.
            Expanded(
              child: Text(t.addApp, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.running, this.hosts = false});
  final bool running;

  /// For the Hosts section, which has no Start button of its own.
  final bool hosts;

  @override
  Widget build(BuildContext context) => sectionEmpty(hosts ? EmptySection.hosts : EmptySection.traffic);
}

/// The search and the filters leave nothing of the [total]: said, with the way back, rather than
/// what a section says before anything was captured.
class _NoMatches extends StatelessWidget {
  const _NoMatches({super.key, required this.total, required this.onReset, this.inList = false});
  final int total;
  final VoidCallback onReset;
  final bool inList;

  @override
  Widget build(BuildContext context) => EmptyState(
    key: const ValueKey('no-matches'),
    icon: Icons.search_off_rounded,
    title: t.noMatches,
    text: t.shown(0, total),
    inList: inList,
    extra: OutlinedButton(onPressed: onReset, child: Text(t.resetFilters)),
  );
}

enum EmptySection { overview, traffic, hosts, analytics }

/// A section's empty view: what it will show. How to get there the floating button says by itself.
Widget sectionEmpty(EmptySection s, {String? hint}) {
  final (icon, title, text) = switch (s) {
    EmptySection.overview => (Icons.dashboard_outlined, t.emptyOverviewTitle, t.emptyOverviewText),
    EmptySection.traffic => (Icons.swap_vert_rounded, t.emptyTrafficTitle, t.emptyTrafficText),
    EmptySection.hosts => (Icons.dns_outlined, t.emptyHostsTitle, t.emptyHostsText),
    EmptySection.analytics => (Icons.bar_chart_rounded, t.emptyAnalyticsTitle, t.emptyAnalyticsText),
  };
  return EmptyState(icon: icon, title: title, text: text, hint: hint ?? (capture.sessionOn ? t.waiting : null));
}

class AppIcon extends StatelessWidget {
  const AppIcon({super.key, required this.package, this.size = 32});
  final String? package;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(Icons.language, size: size * 0.8, color: Theme.of(context).colorScheme.outline);
    if (package == null || package!.startsWith('uid:')) return SizedBox.square(dimension: size, child: fallback);
    return SizedBox.square(
      dimension: size,
      child: FutureBuilder<Uint8List?>(
        future: Host.appIcon(package!),
        builder: (_, snap) => snap.data == null ? fallback : Image.memory(snap.data!, gaplessPlayback: true),
      ),
    );
  }
}

/// Over the hosts: the kind chips (they count the hosts the filter leaves), and with a filter on, how
/// many are shown.
class _HostChips extends StatelessWidget {
  const _HostChips({required this.groups, required this.shown, required this.kind});
  final List<HostGroup> groups;
  final int shown;
  final ValueNotifier<String> kind;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final filter = capture.hostFilter;
    final filtered = filter.active == 0 ? groups : groups.where(filter.matches).toList();
    final all = filtered.length;
    final decrypted = filtered.where((g) => g.decrypted).length;
    final metadata = filtered.where((g) => g.metadataOnly).length;
    Widget chip(String kind, String label) {
      final on = this.kind.value == kind;
      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Material(
          color: on ? scheme.primary : scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.xs),
            side: BorderSide(color: on ? scheme.primary : scheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => this.kind.value = kind,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              // The row says how high it is.
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: on ? scheme.onPrimary : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final text = MediaQuery.textScalerOf(context).scale(theme.textTheme.labelLarge?.fontSize ?? 14) * (theme.textTheme.labelLarge?.height ?? 1.43);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuickChips(
          chip: text + 14,
          start: 12,
          children: [
            chip('all', t.allHostsN(all)),
            chip('decrypted', t.decryptedHostsN(decrypted)),
            chip('tunnelled', t.tunnelledHostsN(metadata)),
          ],
        ),
        if (filter.active > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: Row(
              children: [
                Icon(Icons.filter_list, size: 16, color: scheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${t.filters}: ${t.shown(shown, groups.length)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                // Half the width at most: in large text the label wraps instead of taking the row.
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.5),
                  child: TextButton(
                    onPressed: () {
                      filter.reset();
                      capture.filterChanged();
                    },
                    child: Text(t.resetFilters, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Hosts as cards: apps, requests, size, methods, the status mix, and the endpoints, which
/// unfold under the card. A tap on the card opens the host's requests, on an endpoint its own
/// (the request itself when there is only one).
class _HostList extends StatefulWidget {
  const _HostList({required this.groups, required this.kind, required this.onOpen});
  final List<HostGroup> groups;

  /// 'all', 'decrypted' or 'tunnelled'; the overview sets it too.
  final ValueNotifier<String> kind;
  final void Function(String host, String? method, String? path) onOpen;

  @override
  State<_HostList> createState() => _HostListState();
}

class _HostListState extends State<_HostList> {
  /// Hosts whose endpoints are unfolded.
  final Set<String> _open = {};
  static const _maxEndpoints = 50;
  String get _kind => widget.kind.value;

  final _scroll = ScrollController();
  bool get _scrolled => _scroll.hasClients && _scroll.offset > 0;

  /// The hosts in the order shown last.
  List<String> _order = const [];

  /// How often a host was swiped away and stayed for its pinned requests: its card is a new one
  /// then, as the one swiped is gone.
  final Map<String, int> _swiped = {};

  /// The most recent host is on top, so they change places with every request. Not while the list
  /// is scrolled: the hosts keep their order then, with new ones over them.
  List<HostGroup> _steady(List<HostGroup> groups) {
    if (_scrolled) {
      final at = {for (final (i, h) in _order.indexed) h: i};
      final fresh = [for (final g in groups) if (!at.containsKey(g.host)) g];
      // One that is not here now keeps its place: Undo brings it back there.
      _order = [for (final g in fresh) g.host, ..._order];
      return [...fresh, ...groups.where((g) => at.containsKey(g.host)).toList()..sort((a, b) => at[a.host]!.compareTo(at[b.host]!))];
    }
    _order = [for (final g in groups) g.host];
    return groups;
  }

  /// Back at the top: in their own order again, also when no request comes to say so.
  bool _scrollEnded(ScrollEndNotification n) {
    // Not here: a scroll may end in the middle of a layout.
    if (n.depth == 0 && !_scrolled) {
      scheduleMicrotask(() {
        if (mounted) setState(() {});
      });
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    widget.kind.addListener(_kindChanged);
  }

  @override
  void didUpdateWidget(_HostList old) {
    super.didUpdateWidget(old);
    if (old.kind != widget.kind) {
      old.kind.removeListener(_kindChanged);
      widget.kind.addListener(_kindChanged);
    }
  }

  @override
  void dispose() {
    widget.kind.removeListener(_kindChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _kindChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final q = hostSearchedFor(capture.hostQuery);
    final groups = _shownHosts(_steady(widget.groups), _kind);
    const header = ValueKey('hosts-header'), none = ValueKey('hosts-none');
    late final places = <Key, int>{
      header: 0,
      if (groups.isEmpty) none: 1,
      for (final (i, g) in groups.indexed) _cardKey(g): i + 1,
    };
    return NotificationListener<ScrollEndNotification>(
      onNotification: _scrollEnded,
      child: SteadyList(
        controller: _scroll,
        padding: clearOfBars(context, const EdgeInsets.fromLTRB(10, 0, 10, 88)),
        itemCount: 1 + math.max(1, groups.length),
        placeOf: (key) => places[key],
        itemBuilder: (context, i) {
          if (i == 0) return KeyedSubtree(key: header, child: _note(context));
          if (groups.isEmpty) {
            return _NoMatches(
              key: none,
              total: widget.groups.length,
              inList: true,
              onReset: () {
                widget.kind.value = 'all';
                capture.showAllHosts();
              },
            );
          }
          return _card(context, groups[i - 1], q);
        },
      ),
    );
  }

  Key _cardKey(HostGroup g) => ValueKey(['host', g.host, ?_swiped[g.host]].join('-'));

  /// What the list says of all its hosts, over them.
  Widget _note(BuildContext context) {
    // Said once for the list: without root most hosts are like this.
    if (_kind == 'decrypted' || !widget.groups.any((g) => g.metadataOnly)) return const SizedBox(height: 0);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final refused = widget.groups.any((g) => !g.decrypted && g.rejected > 0);
    final ca = certNoticeOf(user: capture.trust.user, system: capture.trust.system);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, size: 16, color: refused ? dangerColor(context) : scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              refused || ca == CertNotice.missing
                  ? t.hostRejectedText(
                      ca,
                      logsMissing: capture.logsMissing,
                    )
                  : t.hostTunnelText,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, HostGroup g, String q) {
    var endpoints = g.endpointList;
    // A search that matched endpoints shows those, unfolded.
    final byEndpoint = q.isNotEmpty && !searchFinds(g.host, q);
    if (byEndpoint) endpoints = endpoints.where((e) => _endpointFound(g.host, e.$2, q)).toList();
    final open = _open.contains(g.host) || byEndpoint;
    // A swipe either way removes the host with its requests; Undo in the snack bar brings it back,
    // and the requests are deleted for good when the snack bar goes. Pinned ones stay, as after
    // every deletion of many.
    int pinned() => capture.sessionFlows.where((f) => f.pinned && f.host == g.host).length;
    return SwipeAway(
      key: _cardKey(g),
      color: tonesOf(context).act.bg,
      radius: BorderRadius.circular(Radii.md),
      margin: const EdgeInsets.symmetric(vertical: 4),
      label: Icon(Icons.delete_outline_rounded, color: tonesOf(context).act.fg),
      confirmDismiss: (_) async {
        if (capture.sessionFlows.any((f) => !f.pinned && f.host == g.host)) return true;
        // Nothing to take away: the card comes back, and says why.
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(t.pinnedStay(pinned()))));
        return false;
      },
      onDismissed: (_) {
        final host = g.host, stay = pinned();
        if (stay > 0) _swiped.update(host, (n) => n + 1, ifAbsent: () => 1);
        capture.hideHost(host);
        _open.remove(host);
        _offerUndo(
          context,
          t.hostRemoved(host, stay),
          undo: () => capture.restoreHost(host),
          gone: () => capture.deleteHost(host),
        );
      },
      child: _cardBody(context, g, endpoints, open),
    );
  }

  /// The host, how much went to it, and what went wrong: a share only for failures. Methods and
  /// the rest are a tap away, in the endpoints and the host's requests.
  Widget _cardBody(BuildContext context, HostGroup g, List<(String, String, int)> endpoints, bool open) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Neither this nor decrypted: a host whose server failed, with its errors as a chip.
    final tunnelled = g.metadataOnly;
    // Foretold, not a failure: most apps accept no user certificate.
    final expected = tunnelled && g.rejected == 0 && capture.forecastApplies;
    // Failures as chips, like "4xx: 14%"; a rare one is still there, not "0%".
    final failures = [
      if (!tunnelled)
        for (final (cls, label, n) in [('4xx', '4xx', g.client), ('5xx', '5xx', g.server), ('error', t.fErrors, g.errors)])
          if (n > 0) (cls, '$label: ${200 * n < g.count ? '<1' : (100 * n / g.count).round()}%'),
    ];
    final meta = '${t.requestsN(g.count)} · ${formatSize(g.bytes)}';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      color: tunnelled ? scheme.surfaceContainer : null,
      child: InkWell(
        onTap: () => widget.onOpen(g.host, null, null),
        // A host that was not decrypted has no requests to keep.
        onLongPress: g.endpoints.isEmpty ? null : () => showHostActions(context, g.host),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: g.apps.isEmpty
                        ? Icon(Icons.dns_outlined, color: scheme.outline)
                        : Stack(
                            children: [
                              for (var k = 0; k < g.apps.length && k < 2; k++)
                                Positioned(
                                  left: k * 10.0,
                                  top: k * 6.0,
                                  child: AppIcon(package: g.apps.elementAt(k), size: 26),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              g.failed
                                  ? Icons.link_off
                                  : tunnelled
                                  ? Icons.shield_outlined
                                  : Icons.lock_open_rounded,
                              size: 15,
                              color: expected || g.failed
                                  ? scheme.outline
                                  : tunnelled
                                  ? dangerColor(context)
                                  : scheme.secondary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                g.host,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (g.pinned) Icon(Icons.push_pin, size: 14, color: accentOf(context)),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(meta, style: plain.copyWith(fontSize: 11, color: scheme.onSurfaceVariant)),
                            for (final (cls, label) in failures) Pill(label, tone: statusClassTone(context, cls)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Endpoints unfold from here; a tunnelled host has none and says so instead; why is said above the list.
                  if (tunnelled)
                    // At most 40% of the screen, so a long label in large text leaves the host its room.
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
                      child: expected
                          ? Pill(t.tunnelledBadge, color: scheme.outline, filled: false)
                          : Pill(t.tunnelledBadge, tone: dangerTone(context)),
                    )
                  else if (endpoints.isNotEmpty)
                    IconButton(
                      key: ValueKey('endpoints-${g.host}'),
                      tooltip: open ? t.hideShort : t.endpointsShort,
                      visualDensity: VisualDensity.compact,
                      color: scheme.onSurfaceVariant,
                      icon: Icon(open ? Icons.expand_less : Icons.expand_more),
                      onPressed: () => setState(() => _open.contains(g.host) ? _open.remove(g.host) : _open.add(g.host)),
                    ),
                ],
              ),
              if (open && endpoints.isNotEmpty) ...[
                const SizedBox(height: 12),
                Divider(height: 1, color: scheme.outlineVariant),
                const SizedBox(height: 8),
                Text(
                  t.endpointsN(endpoints.length),
                  style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                for (final (m, path, n) in endpoints.take(_maxEndpoints))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(Radii.base),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => widget.onOpen(g.host, m, path),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                          child: Row(
                            children: [
                              Pill(m, tone: methodTone(context, m), minWidth: 48),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  path,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: plain.copyWith(color: scheme.onSurface),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(t.reqShort(n), style: plain.copyWith(fontSize: 11.5, color: scheme.onSurfaceVariant)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (endpoints.length > _maxEndpoints)
                  Text('… +${endpoints.length - _maxEndpoints}', style: plain.copyWith(fontSize: 11.5, color: scheme.onSurfaceVariant)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The requests of one host, or of one endpoint of it, with the same actions as the main list.
class HostFlowsScreen extends StatelessWidget {
  const HostFlowsScreen({super.key, required this.host, this.method, this.path});
  final String host;
  final String? method;
  final String? path;

  /// The requests of a host or an endpoint; an endpoint's only request ([only], when the caller
  /// counts fewer than the session has) opens itself, as a list of one would be a step for nothing.
  static void open(BuildContext context, {required String host, String? method, String? path, int? only}) {
    if (only == null && method != null) {
      final flows = _flowsOf(host, method, path);
      if (flows.length == 1) only = flows.single.id.toInt();
    }
    final id = only;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => id != null ? FlowDetailScreen(id: id) : HostFlowsScreen(host: host, method: method, path: path),
      ),
    );
  }

  /// The Hosts section counts the whole session, so its requests are not filtered either.
  static List<FlowSummary> _flowsOf(String host, String? method, String? path) => capture.sessionFlows
      .where((f) => f.host == host && (method == null || (f.method == method && endpointPath(f.path) == path)))
      .toList();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: capture,
    builder: (context, _) {
      final flows = _flowsOf(host, method, path);
      return HidingScaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(host, overflow: TextOverflow.ellipsis),
              Text(
                method == null ? t.requestsN(flows.length) : '$method $path · ${t.requestsN(flows.length)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
        body: (context) => flows.isEmpty
            ? _Empty(running: capture.running)
            : _FlowList(
                flows: flows,
                // The host is the screen's title: the cards leave it out.
                showHost: false,
                // Not filtered by the traffic's filters, so it would not change with them.
                filters: false,
                onOpen: (id) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FlowDetailScreen(id: id))),
              ),
      );
    },
  );
}

/// Requests picked by their ids, those a security finding is in.
class PickedFlowsScreen extends StatelessWidget {
  const PickedFlowsScreen({super.key, required this.title, required this.ids});
  final String title;
  final Set<int> ids;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: capture,
    builder: (context, _) {
      final flows = [for (final f in capture.sessionFlows) if (ids.contains(f.id.toInt())) f];
      return HidingScaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, overflow: TextOverflow.ellipsis),
              Text(t.requestsN(flows.length), style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
        body: (context) => flows.isEmpty
            ? _Empty(running: capture.running)
            : _FlowList(
                flows: flows,
                filters: false,
                onOpen: (id) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FlowDetailScreen(id: id))),
              ),
      );
    },
  );
}

/// Newest first, pinned ones in their own group on top. A swipe either way deletes, with Undo in
/// the snack bar; pinning and every other action are in the long-press menu.
class _FlowList extends StatelessWidget {
  const _FlowList({required this.flows, required this.onOpen, this.showHost = true, this.filters = true, this.roomAbove = false});
  final List<FlowSummary> flows;
  final void Function(int id) onOpen;
  final bool showHost;

  /// The long-press menu offers "Only this host / app", which filter the traffic: only there.
  final bool filters;

  /// What is above leaves the room there is between two cards: the list adds none of its own.
  final bool roomAbove;

  @override
  Widget build(BuildContext context) {
    final pinned = flows.where((f) => f.pinned).toList().reversed.toList();
    final rest = flows.where((f) => !f.pinned).toList().reversed.toList();
    final theme = Theme.of(context);
    Widget header(String text, IconData icon) => Container(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 2),
      child: Row(
        children: [
          Icon(icon, size: 14, color: accentOf(context)),
          const SizedBox(width: 8),
          Text(text, style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
    final items = <Object>[if (pinned.isNotEmpty) '#pinned', ...pinned, if (pinned.isNotEmpty && rest.isNotEmpty) '#rest', ...rest];
    // Pinned or not, a request is another row: it moves to the other group at once.
    Key keyOf(Object item) => ValueKey(item is FlowSummary ? (item.id.toInt(), item.pinned) : item);
    late final places = {for (final (i, item) in items.indexed) item is FlowSummary ? item.id.toInt() : item: i};
    return SteadyList(
      // With the margin of the first card, as much as there is between two cards.
      padding: clearOfBars(context, EdgeInsets.only(top: roomAbove ? 0 : 4, bottom: 88)),
      itemCount: items.length,
      placeOf: (key) {
        final item = (key as ValueKey<Object>).value;
        final i = places[item is (int, bool) ? item.$1 : item];
        return i != null && keyOf(items[i]) == key ? i : null;
      },
      itemBuilder: (context, i) {
        final item = items[i];
        if (item == '#pinned') return KeyedSubtree(key: keyOf(item), child: header(t.pinned, Icons.push_pin));
        if (item == '#rest') return SizedBox(key: keyOf(item), height: 6);
        final f = item as FlowSummary;
        final margin = EdgeInsets.fromLTRB(10, roomAbove && i == 0 ? 0 : 4, 10, 4);
        return SwipeAway(
          key: keyOf(f),
          color: tonesOf(context).act.bg,
          radius: BorderRadius.circular(Radii.md),
          margin: margin,
          label: Icon(Icons.delete_outline_rounded, color: tonesOf(context).act.fg),
          onDismissed: (_) {
            final id = f.id.toInt();
            capture.hideFlow(id);
            _offerUndo(context, t.deleted, undo: () => capture.restoreFlow(id), gone: () => capture.deleteHiddenFlow(id));
          },
          child: FlowRow(
            flow: f,
            margin: margin,
            showHost: showHost,
            onTap: () => onOpen(f.id),
            onLongPress: () => showFlowActions(context, f, filters: filters),
          ),
        );
      },
    );
  }
}

/// One request as a card: method and path (what tells requests apart) with the status on the
/// right, then the host, time and app on the left and the duration on the right.
/// Without [showHost] (a list of one host) the second line leaves the host out; a tunnel with
/// no path shows its host on top instead.
class FlowRow extends StatelessWidget {
  const FlowRow({
    super.key,
    required this.flow,
    required this.onTap,
    this.onLongPress,
    this.showHost = true,
    this.margin = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });
  final FlowSummary flow;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool showHost;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final f = flow;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final http = f.method.isNotEmpty;
    final status = f.state == 'error' ? '✕' : f.status?.toString() ?? (f.state == 'active' ? '···' : '—');
    // A tunnel has no request path: its `path` is a note such as "(bypass list)".
    final hasPath = http && f.path.isNotEmpty;
    // Second line: what may be cut (host, or a tunnel's protocol and port), then time and app.
    final lead = !hasPath
        ? ['${t.protocolName(f.protocol)} · :${f.port}', if (f.path.isNotEmpty) f.path].join(' ')
        : (showHost ? f.host : null);
    // Seconds are enough here (milliseconds are in the details). With the host on this line the
    // app is its icon alone, so the host has room on a narrow phone; a list of one host has
    // room for the app's name.
    final when = [formatTime(f.startedMs.toInt()).substring(0, 8), if (f.app != null && lead == null) f.app!.label].join(' · ');
    final cost = [
      if (f.durationMs != null) formatDuration(f.durationMs!.toInt()),
      // The size is in the details; of a tunnel it is among the little there is to see.
      if (!http && (f.responseSize > 0 || f.state != 'active')) formatSize((f.responseSize > 0 ? f.responseSize : f.requestSize).toInt()),
    ].join(' · ');
    final meta = plain.copyWith(fontSize: 11.5, color: scheme.onSurfaceVariant);
    // The path in bold with its query dimmed; a tunnel has no path, its host takes the place.
    final q = f.path.indexOf('?');
    final title = hasPath
        ? TextSpan(
            children: [
              TextSpan(text: breakable(q < 0 ? f.path : f.path.substring(0, q))),
              if (q >= 0)
                TextSpan(
                  text: breakable(f.path.substring(q)),
                  style: TextStyle(fontWeight: FontWeight.w400, color: scheme.onSurfaceVariant),
                ),
            ],
          )
        : TextSpan(text: f.host);
    // An icon has no baseline: as a part of a text it is level with the pill beside it.
    Widget mark(Icon icon) => Text.rich(
      WidgetSpan(alignment: PlaceholderAlignment.middle, child: icon),
      style: plain.copyWith(fontSize: 11),
    );
    return Card(
      margin: margin,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                // The pills and icons sit on the first line of a path that wraps, at any text size.
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  if (http)
                    Pill(f.method, tone: methodTone(context, f.method))
                  else
                    Pill(f.protocol.startsWith('TLS') ? 'TLS' : f.protocol, color: scheme.outline, filled: false),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      title,
                      semanticsLabel: hasPath ? f.path : f.host,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: (hasPath ? plain.copyWith(fontSize: 13) : theme.textTheme.titleSmall)?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  // Low ones are in the list of findings only: every other row would have a mark.
                  if (f.risk case final risk? when capture.settings.findProblems) ...[
                    const SizedBox(width: 4),
                    mark(Icon(findingsIcon, size: 15, color: riskTone(context, risk).fg, semanticLabel: t.finding)),
                  ],
                  if (f.pinned) ...[const SizedBox(width: 4), mark(Icon(Icons.push_pin, size: 14, color: accentOf(context)))],
                  if (f.tag == 'replay') ...[const SizedBox(width: 4), Pill(t.replayTag, color: scheme.secondary)],
                  if (mockTag(f.mock) case final tag?) ...[const SizedBox(width: 4), Pill(tag, color: mockColor(context))],
                  // A TLS connection that went through without decryption: what is seen is metadata.
                  if (f.protocol == 'TLS tunnel') ...[
                    const SizedBox(width: 4),
                    Pill(t.tunnelledBadge, color: scheme.outline, filled: false),
                  ] else if (!http) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.lock_outline, size: 14, color: scheme.outline),
                  ],
                  const SizedBox(width: 8),
                  // Held by intercept: waiting for a decision rather than for the server.
                  if (f.hold != null)
                    Pill(t.heldBadge, color: interceptColor(context))
                  else
                    Pill(status, tone: statusTone(context, f.status, f.state)),
                ],
              ),
              if (f.error != null) ...[
                const SizedBox(height: 8),
                Text(
                  t.flowError(f.error!),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: plain.copyWith(fontSize: 12, color: scheme.error),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  if (f.app != null) ...[AppIcon(package: f.app!.package, size: 14), const SizedBox(width: 8)],
                  // The host gives way first: time and app keep up to 60% of the line.
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) => Row(
                        children: [
                          // The separator goes with the host, so a narrow line cuts both.
                          if (lead != null)
                            Flexible(
                              child: Text('$lead · ', maxLines: 1, overflow: TextOverflow.ellipsis, style: meta),
                            ),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: lead == null ? c.maxWidth : c.maxWidth * 0.6),
                            child: Text(when, maxLines: 1, overflow: TextOverflow.ellipsis, style: meta),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Only as wide as its text, so the host has the rest; at a large text size it gives
                  // way too, rather than overflow.
                  if (cost.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
                      child: Text(cost, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis, style: meta),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The usual methods first, in this order, then any other in the order of the alphabet.
List<String> _inMethodOrder(Set<String> methods) => [
  ...interceptMethods.where(methods.contains),
  ...methods.where((m) => !interceptMethods.contains(m)).toList()..sort(),
];

/// Quick filters over the list: all, one chip per method the session has, and 4xx/5xx. They set
/// the same method and status filters as the filter sheet.
class _QuickFilters extends StatelessWidget {
  const _QuickFilters();

  @override
  Widget build(BuildContext context) {
    final f = capture.filter;
    final errors = f.status.contains('4xx') && f.status.contains('5xx');
    final all = f.methods.isEmpty && f.status.isEmpty && !f.onlyFindings;
    // One picked stays, even once its requests are gone: it still filters.
    // A tunnel has no method.
    final seen = {
      ...f.methods,
      for (final r in capture.sessionFlows)
        if (r.method.isNotEmpty) r.method.toUpperCase(),
    };
    void changed() => capture.filterChanged();
    // Counts requests, as the list it leaves; the findings themselves are on their own screen.
    final risky = [
      if (capture.settings.findProblems)
        for (final r in capture.sessionFlows)
          if (r.risk case final risk?) risk,
    ];
    return QuickChips(
      children: [
        QuickChip(
          t.allShort,
          on: all,
          onTap: () {
            f.methods.clear();
            f.status.clear();
            f.onlyFindings = false;
            changed();
          },
        ),
        if (risky.isNotEmpty)
          QuickChip(
            '${risky.length}',
            key: const ValueKey('chip-findings'),
            icon: findingsIcon,
            tooltip: t.findings,
            on: f.onlyFindings,
            tone: riskTone(context, risky.reduce((a, b) => b.index > a.index ? b : a)),
            onTap: () {
              f.onlyFindings = !f.onlyFindings;
              changed();
            },
          ),
        for (final m in _inMethodOrder(seen))
          QuickChip(
            m,
            on: f.methods.contains(m),
            tone: methodTone(context, m),
            onTap: () {
              f.methods.contains(m) ? f.methods.remove(m) : f.methods.add(m);
              changed();
            },
          ),
        QuickChip(
          '4xx/5xx',
          on: errors,
          tone: dangerTone(context),
          onTap: () {
            if (errors) {
              f.status.removeAll(['4xx', '5xx']);
            } else {
              f.status.addAll(['4xx', '5xx']);
            }
            changed();
          },
        ),
      ],
    );
  }
}

/// Only the filters chosen in the filter sheet, each removable, with the count and "reset".
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.total, required this.shown});
  final int total;
  final int shown;

  /// Filters the quick chips do not show: what makes this bar worth a row.
  static int _others(FlowFilter f) {
    final quickStatus = f.status.contains('4xx') && f.status.contains('5xx') ? 2 : 0;
    return f.active - f.methods.length - quickStatus - (f.onlyFindings ? 1 : 0);
  }

  /// Also while only the selected hosts are captured: it filters nothing here, but the requests to
  /// the other hosts are missing, and this is where one looks for them.
  static bool shows(FlowFilter f) => _others(f) > 0 || capture.settings.scopeOnly;

  @override
  Widget build(BuildContext context) {
    final f = capture.filter;
    final theme = Theme.of(context);
    Widget chip(String label, VoidCallback remove, {Color? color, Widget? avatar}) => InputChip(
      avatar: avatar,
      label: Text(
        label,
        style: color == null ? null : TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
      backgroundColor: color?.withValues(alpha: 0.12),
      side: color == null ? null : BorderSide(color: color.withValues(alpha: 0.6)),
      deleteIconColor: color,
      onDeleted: () {
        remove();
        capture.filterChanged();
      },
    );
    final names = f.apps.isEmpty ? const <String, String>{} : _sessionApps(f.apps);
    final chips = <Widget>[
      // Not a filter to take off with one tap: it opens the window it was turned on in.
      if (capture.settings.scopeOnly)
        ActionChip(
          key: const ValueKey('scope-only-chip'),
          avatar: const Icon(Icons.filter_center_focus, size: 16),
          label: Text(t.scopeOnlyChip(capture.settings.scopeHosts.length)),
          onPressed: () => _showFilterSheet(context),
        ),
      for (final a in f.apps.toList())
        // An app with no requests left has no name here: the end of its package.
        chip(names[a] == a ? a.split('.').last : names[a]!, () => f.apps.remove(a), avatar: AppIcon(package: a, size: 18)),
      // 4xx/5xx and the methods are in the quick filters; the other classes only here.
      for (final s in ['2xx', '3xx', 'error'])
        if (f.status.contains(s)) chip(s == 'error' ? t.fErrors : s, () => f.status.remove(s), color: statusClassColor(context, s)),
      if (f.status.contains('4xx') != f.status.contains('5xx'))
        for (final s in ['4xx', '5xx'])
          if (f.status.contains(s)) chip(s, () => f.status.remove(s), color: statusClassColor(context, s)),
      for (final ty in f.types.toList())
        chip(switch (ty) {
          'json' => 'JSON',
          'html' => 'HTML',
          'text' => t.fText,
          'image' => t.fImages,
          _ => t.fOther,
        }, () => f.types.remove(ty)),
      for (final h in f.hosts.toList()) chip(h, () => f.hosts.remove(h), avatar: const Icon(Icons.dns_outlined, size: 16)),
      for (final p in f.protocols.toList()) chip(t.protocolName(p), () => f.protocols.remove(p)),
      if (f.onlyScope) chip(t.scope, () => f.onlyScope = false, avatar: const Icon(Icons.track_changes, size: 16)),
      if (f.onlyPinned) chip(t.pinned, () => f.onlyPinned = false, avatar: const Icon(Icons.push_pin, size: 16)),
      if (f.hideTunnels) chip(t.hideTunnels, () => f.hideTunnels = false, avatar: const Icon(Icons.lock_outline, size: 16)),
    ];
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            Expanded(
              child: EdgeFade(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
                  children: [for (final c in chips) Padding(padding: const EdgeInsets.only(right: 6), child: c)],
                ),
              ),
            ),
            // In large text the count and the button shrink to fit (the bar has a fixed height)
            // rather than push the row off the screen.
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.25),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(t.shown(shown, total), style: theme.textTheme.labelMedium),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.35),
              child: TextButton(
                onPressed: capture.resetTrafficFilters,
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(t.resetFilters)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showFilterSheet(BuildContext context) =>
    showModalBottomSheet(context: context, showDragHandle: true, isScrollControlled: true, builder: (_) => const _FilterSheet());

/// The filter window. Everything chosen here is a draft until "Apply", which saves it and
/// closes the window.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet();

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  final FlowFilter f = capture.filter.copy();
  late List<String> hosts = [...capture.settings.scopeHosts];
  late bool captureOnly = capture.settings.scopeOnly;
  String _q = '';

  /// The rows of the hosts, in the order the window opened with: the ticked ones first (also those
  /// not seen in this session), then the rest by traffic. A tick or a new request moves none.
  late final Set<String> _rows = {...hosts};

  void _apply() {
    capture.filter.assign(f);
    final hostsChanged = hosts.join('\n') != capture.settings.scopeHosts.join('\n') || captureOnly != capture.settings.scopeOnly;
    if (hostsChanged) {
      capture.updateSettings((s) {
        s.scopeHosts = hosts;
        s.scopeOnly = hosts.isNotEmpty && captureOnly;
      });
    }
    capture.filter.scope = hosts;
    capture.filterChanged();
    Navigator.pop(context);
  }

  /// At once, and the window goes: there is nothing left in it to apply.
  void _reset() {
    f.reset();
    hosts = [];
    captureOnly = false;
    _apply();
  }

  Widget _group(String title, Map<String, String> options, Set<String> selected, {bool status = false, bool icons = false}) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in options.entries)
              if (status)
                StatusFilterChip(
                  cls: e.key,
                  label: e.value,
                  selected: selected.contains(e.key),
                  onSelected: (v) => setState(() => v ? selected.add(e.key) : selected.remove(e.key)),
                )
              else
                FilterChip(
                  avatar: icons ? AppIcon(package: e.key, size: 18) : null,
                  showCheckmark: icons ? false : null,
                  label: Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis),
                  selected: selected.contains(e.key),
                  onSelected: (v) => setState(() => v ? selected.add(e.key) : selected.remove(e.key)),
                ),
          ],
        ),
      ],
    ),
  );

  Widget _hosts(ThemeData theme) {
    final counts = {for (final (h, n) in capture.hostCounts()) h: n};
    _rows.addAll(counts.keys);
    final q = _q.trim().toLowerCase();
    final list = _rows.where((h) => h.toLowerCase().contains(q)).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(t.hosts, style: theme.textTheme.titleSmall),
              const SizedBox(width: 8),
              Pill('${hosts.length}/${counts.length}', color: theme.colorScheme.outline),
            ],
          ),
          const SizedBox(height: 2),
          // "Only this host" from a request's menu, to take off here too.
          if (f.hosts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final h in f.hosts)
                    InputChip(
                      label: Text(h, maxLines: 1, overflow: TextOverflow.ellipsis),
                      onDeleted: () => setState(() => f.hosts.remove(h)),
                    ),
                ],
              ),
            )
          else
            Text(hosts.isEmpty ? t.scopeEmpty : t.hostsHint, style: theme.textTheme.bodySmall),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(t.onlyScopeView),
            value: f.onlyScope && hosts.isNotEmpty,
            onChanged: hosts.isEmpty ? null : (v) => setState(() => f.onlyScope = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(t.scopeOnly),
            subtitle: Text(t.scopeOnlyText),
            value: captureOnly && hosts.isNotEmpty,
            onChanged: hosts.isEmpty ? null : (v) => setState(() => captureOnly = v),
          ),
          if (counts.length > 8)
            TextField(
              decoration: InputDecoration(isDense: true, prefixIcon: const Icon(Icons.search, size: 18), hintText: t.searchHosts),
              onChanged: (v) => setState(() => _q = v),
            ),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(q.isEmpty ? t.noHostsYet : t.noMatches, style: theme.textTheme.bodySmall),
            ),
          for (final host in list.take(200))
            CheckboxListTile(
              dense: true,
              visualDensity: VisualDensity.compact,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: hosts.contains(host),
              title: Text(host, style: plain, maxLines: 1, overflow: TextOverflow.ellipsis),
              secondary: counts[host] == null ? null : Text('${counts[host]}', style: theme.textTheme.labelSmall),
              onChanged: (v) => setState(() {
                v == true ? hosts.add(host) : hosts.remove(host);
                // A ticked host filters the list, as every other choice in this window.
                if (v == true) f.onlyScope = true;
                if (hosts.isEmpty) {
                  f.onlyScope = false;
                  captureOnly = false;
                }
              }),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labels = _sessionApps(f.apps);
    final protocols = _sessionProtocols(f.protocols);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
              child: Row(
                children: [
                  Expanded(child: Text(t.filters, style: theme.textTheme.titleLarge)),
                  // Half the width at most: in large text the label wraps instead of taking the row.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.5),
                    child: TextButton(
                      onPressed: _reset,
                      child: Text(t.resetFilters, textAlign: TextAlign.center),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (labels.isNotEmpty) _group(t.hostsFilterApps, labels, f.apps, icons: true),
                  _group(t.fStatus, {'2xx': '2xx', '3xx': '3xx', '4xx': '4xx', '5xx': '5xx', 'error': t.fErrors}, f.status, status: true),
                  _group(t.fMethod, {
                    for (final m in _inMethodOrder({
                      ...interceptMethods,
                      ...f.methods,
                      for (final r in capture.sessionFlows)
                        if (r.method.isNotEmpty) r.method.toUpperCase(),
                    }))
                      m: m,
                  }, f.methods),
                  _group(t.fType, {'json': 'JSON', 'html': 'HTML', 'text': t.fText, 'image': t.fImages, 'other': t.fOther}, f.types),
                  if (protocols.isNotEmpty) _group(t.protocol, {for (final p in protocols) p: t.protocolName(p)}, f.protocols),
                  _hosts(theme),
                  const Divider(),
                  SwitchListTile(title: Text(t.onlyPinned), value: f.onlyPinned, onChanged: (v) => setState(() => f.onlyPinned = v)),
                  SwitchListTile(title: Text(t.hideTunnels), value: f.hideTunnels, onChanged: (v) => setState(() => f.hideTunnels = v)),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _apply, child: Text(t.apply)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showHostFilterSheet(BuildContext context) => showSessionFilterSheet(context, capture.hostFilter, t.hostsFilters);

Future<void> showSessionFilterSheet(BuildContext context, HostFilter target, String title) => showModalBottomSheet(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => SessionFilterSheet(target: target, title: title),
);

/// Protocols in the order the filter windows list them; others follow by name.
const _protocolOrder = ['HTTP/1.1', 'HTTP/2', 'HTTP/3', 'WebSocket', 'TLS tunnel', 'TLS (not HTTP)', 'TCP', 'UDP'];

/// The session's apps for a filter window, package to name, by name. A [chosen] app no longer in
/// the session stays offered.
Map<String, String> _sessionApps(Set<String> chosen) {
  final labels = {for (final a in chosen) a: a};
  for (final f in capture.sessionFlows) {
    final a = f.app;
    if (a != null && a.label.isNotEmpty) labels[a.package] = a.label;
    if (a != null) labels.putIfAbsent(a.package, () => a.package);
  }
  return Map.fromEntries(labels.entries.toList()..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase())));
}

/// The session's protocols for a filter window, and the [chosen] ones.
List<String> _sessionProtocols(Set<String> chosen) =>
    {for (final g in capture.sessionHostGroups) ...g.protocols.keys, ...chosen}.toList()..sort((a, b) {
      final ia = _protocolOrder.indexOf(a), ib = _protocolOrder.indexOf(b);
      if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
      if (ia >= 0 || ib >= 0) return ia >= 0 ? -1 : 1;
      return a.compareTo(b);
    });

/// The filter window of the Hosts section and of Analytics, in the style of the traffic's
/// [_FilterSheet]: by app, by host, by status class, by protocol. A draft until "Apply".
class SessionFilterSheet extends StatefulWidget {
  const SessionFilterSheet({super.key, required this.target, required this.title});
  final HostFilter target;
  final String title;

  @override
  State<SessionFilterSheet> createState() => _SessionFilterSheetState();
}

class _SessionFilterSheetState extends State<SessionFilterSheet> {
  late final HostFilter f = widget.target.copy();

  void _apply() {
    widget.target.assign(f);
    capture.filterChanged();
    Navigator.pop(context);
  }

  /// At once, and the window goes: there is nothing left in it to apply.
  void _reset() {
    f.reset();
    _apply();
  }

  void _toggle(Set<String> set, String key, bool on) => setState(() => on ? set.add(key) : set.remove(key));

  Widget _section(String title, List<Widget> chips, {String? hint}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          if (hint != null) ...[const SizedBox(height: 2), Text(hint, style: theme.textTheme.bodySmall)],
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: chips),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groups = capture.sessionHostGroups;
    final apps = _sessionApps(f.apps);
    // Hosts by requests, busiest first; a chosen host no longer in the session stays offered.
    final counts = {for (final g in groups) g.host: g.count};
    for (final h in f.hosts) {
      counts.putIfAbsent(h, () => 0);
    }
    final hostCounts = [for (final e in counts.entries) (e.key, e.value)]..sort((a, b) => b.$2.compareTo(a.$2));
    final protocols = _sessionProtocols(f.protocols);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
              child: Row(
                children: [
                  Expanded(child: Text(widget.title, style: theme.textTheme.titleLarge)),
                  // Half the width at most: in large text the label wraps instead of taking the row.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.5),
                    child: TextButton(
                      onPressed: _reset,
                      child: Text(t.resetFilters, textAlign: TextAlign.center),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (apps.isNotEmpty)
                    _section(t.hostsFilterApps, [
                      for (final MapEntry(key: a, value: label) in apps.entries)
                        FilterChip(
                          key: ValueKey('host-filter-app-$a'),
                          avatar: AppIcon(package: a, size: 18),
                          label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                          selected: f.apps.contains(a),
                          showCheckmark: false,
                          onSelected: (v) => _toggle(f.apps, a, v),
                        ),
                    ]),
                  if (hostCounts.isNotEmpty)
                    _section(t.hosts, [
                      for (final (h, n) in hostCounts)
                        FilterChip(
                          key: ValueKey('host-filter-host-$h'),
                          label: Text('$h · $n', maxLines: 1, overflow: TextOverflow.ellipsis),
                          selected: f.hosts.contains(h),
                          onSelected: (v) => _toggle(f.hosts, h, v),
                        ),
                    ]),
                  _section(t.fStatus, hint: identical(widget.target, capture.hostFilter) ? t.hostsFilterStatusHint : null, [
                    for (final e in {'2xx': '2xx', '3xx': '3xx', '4xx': '4xx', '5xx': '5xx', 'error': t.fErrors}.entries)
                      StatusFilterChip(
                        key: ValueKey('host-filter-status-${e.key}'),
                        cls: e.key,
                        label: e.value,
                        selected: f.status.contains(e.key),
                        onSelected: (v) => _toggle(f.status, e.key, v),
                      ),
                  ]),
                  if (protocols.isNotEmpty)
                    _section(t.protocol, [
                      for (final p in protocols)
                        FilterChip(
                          key: ValueKey('host-filter-protocol-$p'),
                          label: Text(t.protocolName(p)),
                          selected: f.protocols.contains(p),
                          onSelected: (v) => _toggle(f.protocols, p, v),
                        ),
                    ]),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _apply, child: Text(t.apply)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
