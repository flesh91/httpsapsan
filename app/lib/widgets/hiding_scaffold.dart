import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../theme.dart';

/// A screen whose header leaves with the page: scrolled down it goes up out of the way, and the page
/// runs on to the edge of the screen, out of focus under the status bar; scrolled up, from any place,
/// it slides back in, in its own time however fast the page goes. The filters of a list stay ([fixed]).
///
/// [body] is built under the header, so its lists have to start below it: their padding goes through
/// [clearOfBars] (a list with no padding of its own does that by itself), and what does not scroll
/// goes into a SafeArea. Both read the MediaQuery of the context [body] is given.
class HidingScaffold extends StatefulWidget {
  const HidingScaffold({
    super.key,
    required this.appBar,
    this.below = const [],
    this.fixed = const [],
    this.pinned = false,
    required this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.foot,
    this.form = false,
  }) : assert(foot == null || bottomNavigationBar == null);
  final AppBar appBar;

  /// What comes and goes with the app bar, under it: a notice, the head of a request.
  final List<Widget> below;

  /// What stays when they are gone, right under the status bar: the filters of a list.
  final List<Widget> fixed;

  /// The header stays: a search is typed in it, or something in it waits for a decision.
  final bool pinned;
  final WidgetBuilder body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;

  /// The buttons under the page, on glass: the page runs on under them too, so the padding of its
  /// lists goes through [clearOfBars].
  final Widget? foot;

  /// The page is one of fields: while one is written in, it ends above the [foot].
  final bool form;

  @override
  State<HidingScaffold> createState() => _HidingScaffoldState();
}

class _HidingScaffoldState extends State<HidingScaffold> with SingleTickerProviderStateMixin {
  /// How much of the header is gone: 0 none of it, 1 all of it.
  late final _gone = AnimationController(vsync: this);

  /// Whether some of the page is under the header. At the top there is nothing to blur.
  final _under = ValueNotifier(false);

  final _bodyKey = GlobalKey();

  /// The height of the header.
  double _height = 0;

  /// How far it goes: the height of the part that leaves, but for the status bar's.
  final _way = _Way();

  /// How far up the page went since it last went down.
  double _back = 0;

  /// The finger (or the throw after it) goes to the top; null when it is not a finger that scrolls.
  bool? _up;

  double get _travel => _way.length;

  bool get _stays => widget.pinned || MediaQuery.accessibleNavigationOf(context);

  /// The page ends above the foot: what gets the focus is scrolled into the page, and that would be
  /// behind the buttons. (A keyboard at the bottom of the screen ends the page by itself; one that
  /// floats, or is a real one, does not.)
  bool _above = false;

  void _focusMoved([_]) {
    final at = FocusManager.instance.primaryFocus?.context;
    final writes =
        widget.form &&
        at != null &&
        at.mounted &&
        at.findAncestorWidgetOfExactType<EditableText>() != null &&
        at.findAncestorStateOfType<_HidingScaffoldState>() == this;
    final above = writes || FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    if (above == _above) return;
    _soon(() => setState(() => _above = above));
  }

  @override
  void initState() {
    super.initState();
    _above = FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    FocusManager.instance
      ..addListener(_focusMoved)
      ..addHighlightModeListener(_focusMoved);
  }

  @override
  void didUpdateWidget(HidingScaffold old) {
    super.didUpdateWidget(old);
    if (widget.pinned && !old.pinned) _slide(0);
  }

  @override
  void dispose() {
    FocusManager.instance
      ..removeListener(_focusMoved)
      ..removeHighlightModeListener(_focusMoved);
    _gone.dispose();
    _under.dispose();
    super.dispose();
  }

  /// Where a slide under way ends.
  double _to = 0;

  void _slide(double to) {
    if (_gone.value == to || (_gone.isAnimating && _to == to)) return;
    _to = to;
    if (MediaQuery.disableAnimationsOf(context)) {
      _gone.value = to;
    } else {
      // Slow enough to be seen coming; soft at both ends.
      _gone.animateTo(to, duration: Duration(milliseconds: to == 0 ? 450 : 300), curve: Curves.easeInOutCubic);
    }
  }

  /// A scroll may start or end in the middle of a layout.
  void _soon(VoidCallback f) {
    if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.persistentCallbacks) return f();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) f();
    });
  }

  /// The list of the screen, the one that runs under the header; not one inside it, nor one on a tab
  /// beside the one shown.
  bool _ofScreen(BuildContext? list) {
    if (list == null || !list.mounted) return false;
    final box = list.findRenderObject(), body = _bodyKey.currentContext?.findRenderObject();
    if (box is! RenderBox || body == null || !box.attached || !box.hasSize) return false;
    final at = box.localToGlobal(Offset.zero, ancestor: body);
    return at.dy.abs() < 0.5 && at.dx.abs() < 0.5;
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics is PageMetrics) {
      // On another tab: its list may be at the top, with the header's place empty.
      if (n is ScrollStartNotification) {
        _soon(() {
          _under.value = true;
          _slide(0);
        });
      }
      return false;
    }
    if (n.metrics.axis != Axis.vertical) return false;
    final list = n.context;
    void ours(VoidCallback f) => _soon(() {
      if (_ofScreen(list)) f();
    });
    switch (n) {
      case UserScrollNotification():
        if (n.direction != ScrollDirection.idle) _up = n.direction == ScrollDirection.forward;
      case ScrollUpdateNotification(:final scrollDelta?):
        final at = n.metrics.pixels, room = n.metrics.viewportDimension;
        ours(() => _moved(at, scrollDelta, room));
      case ScrollEndNotification():
        final at = n.metrics.pixels, up = _up;
        _up = null;
        ours(() => _ended(at, up));
      default:
    }
    return false;
  }

  void _moved(double at, double by, double room) {
    _under.value = at > 0.5;
    if (_travel == 0 || _stays) return;
    if (_up == true) {
      // Back by itself, not with the finger: a quick throw would make it jump. A finger that only
      // trembles does not call it.
      _back -= by;
      if (_back > 8 || at <= _gone.value * _travel) _slide(0);
      return;
    }
    if (_up == false) _back = 0;
    // Down, it leaves with the page. A page that scrolls by itself, to the field typed in or to a
    // match: the header gives way where it could cover that. Down to a field it stays, with its Send
    // or Save: the field comes up over the keyboard. A match stops in the upper third, under a tall header.
    final own = by < 0 || _height > room / 4 ? by.abs() : 0;
    final step = _up == null ? own : by;
    if (step == 0) return;
    _gone.value = (_gone.value * _travel + step).clamp(0, at.clamp(0, _travel)) / _travel;
  }

  void _ended(double at, bool? up) {
    if (_gone.isAnimating || _gone.value == 0 || _gone.value == 1) return;
    // Near the top there would be nothing but a gap in its place.
    _slide(at >= _travel && (up == null || _gone.value > 0.5) ? 1 : 0);
  }

  /// The page got shorter, or is another one: no header without a way to bring it back.
  bool _onMetrics(ScrollMetricsNotification n) {
    if (n.metrics.axis != Axis.vertical || n.metrics is PageMetrics) return false;
    final at = n.metrics.pixels, list = n.context;
    _soon(() {
      if (!_ofScreen(list)) return;
      _under.value = at > 0.5;
      if (at < _gone.value * _travel - 0.5) _slide(0);
    });
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: widget.foot != null && !_above,
      appBar: _Header(gone: _gone, under: _under, way: _way, bar: widget.appBar, below: widget.below, fixed: widget.fixed),
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: switch (widget.foot) {
        final foot? => GlassBar(color: Theme.of(context).colorScheme.surfaceContainerLow, child: foot),
        null => widget.bottomNavigationBar,
      },
      body: NotificationListener<ScrollMetricsNotification>(
        onNotification: _onMetrics,
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: Builder(
            key: _bodyKey,
            builder: (context) {
              // The Scaffold says here how high the header came out.
              _height = MediaQuery.paddingOf(context).top;
              return widget.body(context);
            },
          ),
        ),
      ),
    );
  }
}

/// How far the header goes, as the last layout left it.
class _Way {
  double length = 0;
}

class _Header extends StatelessWidget implements PreferredSizeWidget {
  const _Header({required this.gone, required this.under, required this.way, required this.bar, required this.below, required this.fixed});
  final Animation<double> gone;
  final ValueNotifier<bool> under;
  final _Way way;
  final AppBar bar;
  final List<Widget> below, fixed;

  /// Only the most it may take: the Scaffold gives the page the height it has in the end.
  @override
  Size get preferredSize => const Size.fromHeight(4000);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = MediaQuery.paddingOf(context).top;
    // The same as over the bottom bar.
    final line = theme.colorScheme.outlineVariant;
    // The colour is the glass's, under all of the header.
    final clear = theme.copyWith(
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(),
      ),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: _Glass(gone: gone, under: under, way: way, status: status, whole: fixed.isNotEmpty),
          ),
        ),
        _Slide(
          gone: gone,
          way: way,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Leaving(
                way: way,
                keep: status,
                child: AnimatedBuilder(
                  animation: gone,
                  // On its way out it is no button to hit by chance.
                  builder: (context, child) => IgnorePointer(ignoring: gone.value > 0.5, child: child),
                  child: FadeTransition(
                    // All of it is out of sight a little before it is out of the way.
                    opacity: gone.drive(CurveTween(curve: const Interval(0, 0.8))).drive(Tween(begin: 1.0, end: 0.0)),
                    child: _solid([
                      Container(
                        height: status + bar.preferredSize.height,
                        // Over filters that stay, the line is right under the bar and leaves with it: they
                        // have none of their own. Always a decoration: the bar would be made anew with the
                        // first filter, and a menu open in it lost.
                        foregroundDecoration: BoxDecoration(border: fixed.isEmpty ? null : Border(bottom: BorderSide(color: line))),
                        child: Theme(data: clear, child: bar),
                      ),
                      ...below,
                    ]),
                  ),
                ),
              ),
              if (fixed.isNotEmpty) _solid(fixed),
            ],
          ),
        ),
      ],
    );
  }

  /// A tap between the buttons is not one on the page under them.
  static Widget _solid(List<Widget> children) => Listener(
    behavior: HitTestBehavior.opaque,
    child: Material(
      type: MaterialType.transparency,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    ),
  );
}

/// The ground of the header: its own colour while the page is at the top, glass over the page after
/// that. As the header goes, what is left of it is the band under the status bar, or with something
/// that stays the glass under that ([whole]). With [blurOn] off it is a plain colour all the way.
class _Glass extends StatefulWidget {
  const _Glass({required this.gone, required this.under, required this.way, required this.status, required this.whole});
  final Animation<double> gone;
  final ValueNotifier<bool> under;
  final _Way way;
  final double status;
  final bool whole;

  @override
  State<_Glass> createState() => _GlassState();
}

class _GlassState extends State<_Glass> {
  /// How far below the status bar the page is sharp again.
  static const _beyond = 8.0;

  /// The blur at its strongest, in logical pixels.
  static const _sigma = 6.0;

  /// How much of the header's colour is over the page: enough to read the header on anything.
  static const _tint = 0.66;

  static Future<ui.FragmentProgram>? _loading;
  static ui.FragmentProgram? _program;

  /// The same one twice: across the page, then down it.
  List<ui.FragmentShader>? _shaders;

  @override
  void initState() {
    super.initState();
    if (!ui.ImageFilter.isShaderFilterSupported) return;
    List<ui.FragmentShader> two(ui.FragmentProgram p) => [p.fragmentShader(), p.fragmentShader()];
    if (_program case final p?) {
      _shaders = two(p);
    } else {
      (_loading ??= ui.FragmentProgram.fromAsset('shaders/header_blur.frag')).then((p) {
        _program = p;
        if (mounted) setState(() => _shaders = two(p));
      }, onError: (_) {});
    }
  }

  @override
  void dispose() {
    for (final s in _shaders ?? const <ui.FragmentShader>[]) {
      s.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final header = theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface;
    final page = theme.scaffoldBackgroundColor;
    final line = theme.colorScheme.outlineVariant;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final band = widget.status == 0 || widget.whole ? 0.0 : widget.status + _beyond;
    return LayoutBuilder(
      builder: (context, box) => AnimatedBuilder(
        animation: Listenable.merge([widget.gone, widget.under, blurOn]),
        builder: (context, _) {
          final gone = widget.gone.value, there = widget.whole ? 1.0 : 1 - gone;
          final left = box.maxHeight - gone * widget.way.length;
          final height = blurOn.value ? math.max(band, left) : left;
          final edge = widget.whole
              ? const SizedBox.expand()
              : Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(height: 1, color: line.withValues(alpha: line.a * there)),
                );
          if (height <= 0) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: !blurOn.value || (!widget.under.value && gone == 0)
                  ? ColoredBox(color: Color.lerp(page, header, there)!, child: edge)
                  : ClipRect(child: _blurred(there, band * ratio, _sigma * ratio, Color.lerp(page, header, there)!, edge)),
            ),
          );
        },
      ),
    );
  }

  Widget _blurred(double there, double band, double sigma, Color color, Widget child) {
    final shaders = _shaders;
    if (shaders == null) {
      // Without Impeller: even all over, under a colour that fades.
      return BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 2 + 4 * there, sigmaY: 2 + 4 * there),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: 0.62 + (_tint - 0.62) * there), color.withValues(alpha: _tint * there)],
            ),
          ),
          child: child,
        ),
      );
    }
    for (final (i, shader) in shaders.indexed) {
      shader
        ..setFloat(2, math.max(1, band))
        ..setFloat(3, sigma)
        ..setFloat(4, there)
        ..setFloat(5, _tint)
        ..setFloat(6, color.r)
        ..setFloat(7, color.g)
        ..setFloat(8, color.b)
        ..setFloat(9, 1)
        ..setFloat(10, i.toDouble());
    }
    Widget pass(int i, Widget child) => BackdropFilter(
      filter: ui.ImageFilter.shader(shaders[i], filterQuality: FilterQuality.low),
      child: child,
    );
    // The second is painted over the first, and so takes what came of it.
    return pass(0, pass(1, child));
  }
}

/// Paints the header moved up by as much of its [way] as is [gone]. A frame of that lays nothing out.
class _Slide extends SingleChildRenderObjectWidget {
  const _Slide({required this.gone, required this.way, required super.child});
  final Animation<double> gone;
  final _Way way;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSlide(gone, way);

  @override
  void updateRenderObject(BuildContext context, _RenderSlide renderObject) => renderObject.gone = gone;
}

class _RenderSlide extends RenderProxyBox {
  _RenderSlide(this._gone, this._way);
  final _Way _way;

  Animation<double> _gone;
  set gone(Animation<double> v) {
    if (v == _gone) return;
    if (attached) {
      _gone.removeListener(_moved);
      v.addListener(_moved);
    }
    _gone = v;
    _moved();
  }

  void _moved() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  Offset get _at => Offset(0, -_gone.value * _way.length);

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _gone.addListener(_moved);
  }

  @override
  void detach() {
    _gone.removeListener(_moved);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child != null) context.paintChild(child!, offset + _at);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => result.addWithPaintOffset(
    offset: _at,
    position: position,
    hitTest: (result, position) => child?.hitTest(result, position: position) ?? false,
  );

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) => transform.translateByDouble(0, _at.dy, 0, 1);
}

/// The part of the header that leaves: says how far, all of its height but for [keep].
class _Leaving extends SingleChildRenderObjectWidget {
  const _Leaving({required this.way, required this.keep, required super.child});
  final _Way way;
  final double keep;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLeaving(way, keep);

  @override
  void updateRenderObject(BuildContext context, _RenderLeaving renderObject) => renderObject.keep = keep;
}

class _RenderLeaving extends RenderProxyBox {
  _RenderLeaving(this._way, this._keep);
  final _Way _way;

  double _keep;
  set keep(double v) {
    if (v == _keep) return;
    _keep = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    super.performLayout();
    _way.length = math.max(0, size.height - _keep);
  }
}

/// A bar over the end of the page, of the same glass as the header, with a line over it. The Scaffold has to let the page
/// run under it ([Scaffold.extendBody]). A plain colour with [blurOn] off.
class GlassBar extends StatelessWidget {
  const GlassBar({super.key, required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: blurOn,
    builder: (context, blur, _) => ClipRect(
      child: BackdropFilter(
        enabled: blur,
        filter: ui.ImageFilter.blur(sigmaX: _GlassState._sigma, sigmaY: _GlassState._sigma),
        child: Material(
          color: blur ? color.withValues(alpha: _GlassState._tint) : color,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}
