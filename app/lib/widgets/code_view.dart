import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show
        ClearSelectionEvent,
        DirectionallyExtendSelectionEvent,
        GranularlyExtendSelectionEvent,
        Selectable,
        SelectAllSelectionEvent,
        SelectedContent,
        SelectionEdgeUpdateEvent,
        SelectionEvent,
        SelectionEventType,
        SelectionResult;
import 'package:flutter/scheduler.dart';

import '../syntax.dart';
import 'highlight.dart';
import '../theme.dart';

/// A document shown as rows of code inside the page's own scroll view. Only the rows near the
/// screen are built, so a body of megabytes costs about as much as a short one. Line numbers
/// sit in a column on the left (outside the selection), indent guides are drawn under the
/// text, and a long line either wraps to its indent or the text scrolls sideways (then only
/// the part of a very long row near the screen is built, too).
class CodeView extends StatefulWidget {
  const CodeView({
    super.key,
    required this.doc,
    this.wrap = true,
    this.lineNumbers = true,
    this.guides = true,
    this.fontSize = 12,
    this.matches = const [],
    this.matchLength = 0,
    this.current = -1,
  });

  final CodeDoc doc;
  final bool wrap;
  final bool lineNumbers;
  final bool guides;
  final double fontSize;

  /// Starts of the search matches, each [matchLength] long; [current] is the one the arrows
  /// are on.
  final List<int> matches;
  final int matchLength;
  final int current;

  @override
  State<CodeView> createState() => CodeViewState();
}

/// Without wrapping, a row longer than twice this many characters is built in pieces of this
/// many columns, only those near the screen.
const _pieceCols = 64;

class CodeViewState extends State<CodeView> {
  late _CodeSelection _selection = _CodeSelection(this);
  final _h = ScrollController();
  final _contentKey = GlobalKey();
  ScrollableState? _scrollable;
  ScrollPosition? _position;

  /// Where this view starts in the scroll view's content; measured after layout.
  double? _contentTop;
  bool _measureQueued = false;

  /// Rows that are built: [_first, _last).
  int _first = 0;
  int _last = 0;
  RowLayout? _rows;

  /// Without wrapping: the stretch of the text, in pixels from its left edge, whose pieces of
  /// long rows are built, and the width the text is shown in.
  double _x0 = 0;
  double _x1 = 0;
  double _textW = 0;

  /// Pieces of the long rows (see [RowLayout.pieces]), made when a row is first built.
  final Map<int, (Int32List, Int32List)> _pieces = {};

  double _charW = 7.2;
  double _lineH = 16.2;
  (double, TextScaler)? _metricsFor;
  CodeStyles? _stylesFor;

  /// Spans of the built rows (and pieces), by [_spanKey].
  final Map<int, InlineSpan> _spans = {};

  @override
  void initState() {
    super.initState();
    _h.addListener(_updateWindow);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scrollable = Scrollable.maybeOf(context, axis: Axis.vertical);
    final pos = scrollable?.position;
    _scrollable = scrollable;
    if (pos != _position) {
      _position?.removeListener(_onScroll);
      _position = pos;
      pos?.addListener(_onScroll);
    }
  }

  @override
  void didUpdateWidget(covariant CodeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget;
    if (old.doc != widget.doc) {
      _rows = null;
      _first = 0;
      _last = 0;
      _forgetRows();
      _newSelection();
    } else if (old.wrap != widget.wrap) {
      _rows = null;
      _forgetRows();
      _newSelection();
    } else if (old.matches != widget.matches || old.current != widget.current || old.matchLength != widget.matchLength) {
      _spans.clear();
    }
  }

  void _forgetRows() {
    _spans.clear();
    _pieces.clear();
  }

  /// Another document, or the rows changed shape: the old selection goes with it.
  void _newSelection() {
    final old = _selection;
    _selection = _CodeSelection(this);
    SchedulerBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    _selection.dispose();
    _h.dispose();
    super.dispose();
  }

  void _onScroll() {
    _updateWindow();
    _queueMeasure();
  }

  void _queueMeasure() {
    if (_measureQueued) return;
    _measureQueued = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _measureQueued = false;
      if (!mounted) return;
      _measure();
      // Before rows built in this frame join the selection: they take it from these places.
      _selection.placeEdges();
      _updateWindow();
    });
  }

  /// Finds where this view starts in the scroll content (its offset on screen plus the
  /// scroll offset): valid only after layout, so it runs after a frame.
  void _measure() {
    final pos = _position;
    final box = context.findRenderObject();
    final vp = _scrollable?.context.findRenderObject();
    if (pos == null || !pos.hasPixels || box is! RenderBox || !box.attached || !box.hasSize || vp is! RenderBox || !vp.attached) return;
    _contentTop = box.localToGlobal(Offset.zero, ancestor: vp).dy + pos.pixels;
  }

  /// The rows on screen, or null before the view has been measured.
  (int, int)? _visible(int n) {
    final pos = _position, top = _contentTop;
    if (pos == null || top == null || !pos.hasPixels || !pos.hasViewportDimension) return null;
    final y0 = pos.pixels - top;
    return ((y0 / _lineH).floor().clamp(0, n), ((y0 + pos.viewportDimension) / _lineH).ceil().clamp(0, n));
  }

  /// The rows to build for [visible]: a screen's worth above and below.
  void _setWindow((int, int) visible, int n) {
    final margin = ((_position?.viewportDimension ?? 800) / _lineH).ceil();
    _first = math.max(0, visible.$1 - margin);
    _last = math.min(n, visible.$2 + margin);
  }

  /// Where the text is scrolled sideways, in pixels.
  double get _hPixels => _h.hasClients && _h.position.hasPixels ? _h.position.pixels : 0.0;

  /// Whether the text shown sideways is outside the built pieces.
  bool get _hOutside {
    if (widget.wrap) return false;
    final x = _hPixels;
    return x < _x0 || x + _textW > _x1;
  }

  /// The pieces to build around [x]: half a screen to either side.
  void _setHWindow(double x) {
    _x0 = x - _textW / 2;
    _x1 = x + _textW * 1.5;
  }

  /// Builds the rows that are on screen, and a screen's worth above and below them.
  void _updateWindow() {
    final rows = _rows;
    if (rows == null || !mounted) return;
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      _queueMeasure();
      return;
    }
    final v = _visible(rows.count);
    final vOut = v != null && (v.$1 < _first || v.$2 > _last);
    final hOut = _hOutside;
    if (!vOut && !hOut) return;
    setState(() {
      if (vOut) _setWindow(v, rows.count);
      if (hOut) _setHWindow(_hPixels);
    });
  }

  /// Whether some of the text is selected.
  bool get hasSelection => _selection._start != _selection._end;

  /// Scrolls the page (and the text sideways, when lines do not wrap) so that [offset] of the
  /// document is in the upper third of the screen.
  void reveal(int offset) {
    final rows = _rows, pos = _position;
    if (rows == null || pos == null || !pos.hasPixels || !pos.hasViewportDimension) return;
    _measure();
    final top = _contentTop;
    if (top == null) return;
    final doc = widget.doc;
    final r = rows.rowOf(doc, offset.clamp(0, doc.text.length));
    final y = top + r * _lineH;
    final target = (y - pos.viewportDimension / 3).clamp(pos.minScrollExtent, pos.maxScrollExtent);
    if ((target - pos.pixels).abs() > pos.viewportDimension * 2) {
      pos.jumpTo(target);
    } else {
      pos.animateTo(target, duration: const Duration(milliseconds: 150), curve: Curves.easeOut);
    }
    if (!widget.wrap && _h.hasClients) {
      final hp = _h.position;
      final x = (rows.hang(doc, r) + rows.colIn(doc, r, offset)) * _charW;
      if (x < hp.pixels || x > hp.pixels + hp.viewportDimension - 4 * _charW) {
        _h.animateTo((x - hp.viewportDimension / 3).clamp(0.0, hp.maxScrollExtent),
            duration: const Duration(milliseconds: 150), curve: Curves.easeOut);
      }
    }
  }

  /// Where the text of a selectable row (or piece of one) starts in the document, from where
  /// it sits; null when it is not laid out.
  int? _offsetOf(Selectable s) {
    final rows = _rows;
    final box = _contentKey.currentContext?.findRenderObject();
    if (rows == null || box is! RenderBox || !box.attached) return null;
    final t = s.getTransformTo(box).getTranslation();
    final r = (t.y / _lineH).round();
    if (r < 0 || r >= rows.count) return null;
    final p = _pieces[r];
    if (p == null) return rows.start[r];
    final col = t.x / _charW - rows.hang(widget.doc, r);
    final (starts, at) = p;
    var k = 0;
    while (k + 1 < at.length && at[k + 1] <= col + 0.5) {
      k++;
    }
    return starts[k];
  }

  /// Where [offset] of the document is on screen (the middle of its row, at the caret before
  /// it); null before layout.
  Offset? _globalAt(int offset) {
    final rows = _rows;
    final box = _contentKey.currentContext?.findRenderObject();
    if (rows == null || box is! RenderBox || !box.attached || !box.hasSize) return null;
    final doc = widget.doc;
    final o = offset.clamp(0, doc.text.length);
    final r = rows.rowOf(doc, o);
    final col = rows.hang(doc, r) + rows.colIn(doc, r, o);
    return box.localToGlobal(Offset(col * _charW, (r + 0.5) * _lineH));
  }

  /// Character width and row height of the monospaced font at this size and text scale.
  void _metrics(BuildContext context, TextStyle base) {
    final scaler = MediaQuery.textScalerOf(context);
    final key = (widget.fontSize, scaler);
    if (_metricsFor == key) return;
    _metricsFor = key;
    final tp = TextPainter(
      text: TextSpan(text: 'M' * 64, style: base),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    _charW = tp.width / 64;
    _lineH = tp.height;
    tp.dispose();
    _rows = null;
    _forgetRows();
  }

  static int _spanKey(int row, int piece) => row * 128 + piece;

  InlineSpan _span(int r, int piece, int start, int end, CodeStyles st) {
    final key = _spanKey(r, piece);
    final cached = _spans[key];
    if (cached != null) return cached;
    if (_spans.length > 8000) _spans.clear();
    return _spans[key] = codeSpan(widget.doc, start, end, st,
        matches: widget.matches, matchLength: widget.matchLength, current: widget.current);
  }

  @override
  Widget build(BuildContext context) {
    final st = CodeStyles.of(Theme.of(context).look, fontSize: widget.fontSize);
    if (!identical(st, _stylesFor)) {
      _stylesFor = st;
      _spans.clear();
    }
    _metrics(context, st.base);
    _queueMeasure();
    return LayoutBuilder(builder: (context, c) => _layout(context, c.maxWidth, st));
  }

  Widget _layout(BuildContext context, double width, CodeStyles st) {
    final doc = widget.doc;
    final scheme = Theme.of(context).colorScheme;
    final gutter = widget.lineNumbers ? '${doc.lineCount}'.length * _charW + 12 : 0.0;
    const gap = 8.0;
    final textW = math.max(0.0, width - gutter - (widget.lineNumbers ? gap : 0));
    // As many columns as fit, less one for the caret: a row is never wider than the view,
    // however large the font (no minimum here, the indent gives way instead).
    final cols = widget.wrap ? math.max(1, (textW / _charW).floor() - 1) : RowLayout.noWrapCols;
    var rows = _rows;
    var fresh = false;
    if (rows == null || rows.cols != cols) {
      rows = _rows = RowLayout.build(doc, cols);
      _forgetRows();
      fresh = true;
    }
    final n = rows.count;
    if (fresh || _last <= _first) {
      // New rows: pick the window now rather than show nothing for a frame. Before the first
      // measurement show the top rows, where the view usually opens.
      final v = _visible(n);
      if (v != null) {
        _setWindow(v, n);
      } else {
        _first = 0;
        _last = math.min(n, 120);
      }
    }
    if (!widget.wrap && (fresh || textW != _textW || _hOutside)) {
      _textW = textW;
      _setHWindow(_hPixels);
    }
    _textW = textW;
    final first = _first.clamp(0, n);
    final last = _last.clamp(first, n);
    final height = n * _lineH;
    final contentW = widget.wrap ? textW : math.max(textW, (rows.widest(doc) + 1) * _charW);

    final lines = <Widget>[];
    final numbers = <Widget>[];
    final numberStyle = st.base.copyWith(color: scheme.outline);
    Widget piece(int r, int k, int col, int a, int b, double top) => Positioned(
          key: ValueKey((r, k)),
          left: col * _charW,
          top: top,
          height: _lineH,
          child: Text.rich(_span(r, k, a, b, st), style: st.base, softWrap: false, maxLines: 1),
        );
    for (var r = first; r < last; r++) {
      final top = r * _lineH;
      final hang = rows.hang(doc, r);
      final a = rows.start[r], b = rows.end(doc, r);
      if (widget.wrap || b - a <= 2 * _pieceCols) {
        lines.add(piece(r, 0, hang, a, b, top));
      } else {
        // A long row without wrapping: only its pieces near the screen.
        final (starts, at) = _pieces[r] ??= rows.pieces(doc, r, _pieceCols);
        final lo = _x0 / _charW - hang, hi = _x1 / _charW - hang;
        for (var k = 0; k < starts.length && k < 128; k++) {
          if (at[k] >= hi) break;
          if (k + 1 < starts.length && at[k + 1] <= lo) continue;
          lines.add(piece(r, k, hang + at[k], starts[k], k + 1 < starts.length ? starts[k + 1] : b, top));
        }
      }
      final line = rows.line[r];
      if (widget.lineNumbers && rows.firstRow[line] == r) {
        numbers.add(Positioned(
          key: ValueKey(r),
          right: gap / 2 + 1,
          top: top,
          height: _lineH,
          child: Text('${line + 1}', style: numberStyle, maxLines: 1),
        ));
      }
    }

    final content = SizedBox(
      key: _contentKey,
      width: contentW,
      height: height,
      child: Stack(clipBehavior: Clip.hardEdge, children: [
        if (widget.guides && doc.levels.isNotEmpty)
          Positioned.fill(
            child: CustomPaint(
              painter: _GuidesPainter(doc, rows, first, last, _charW, _lineH, scheme.outlineVariant),
            ),
          ),
        ...lines,
      ]),
    );
    // The rows register with this view's own selection, directly: a scroll view between them
    // (sideways, without wrapping) would gather them into one piece and join them without
    // line breaks.
    final selectable = SelectionContainer(delegate: _selection, child: content);
    return SizedBox(
      height: height,
      child: SelectionArea(
        key: ObjectKey(_selection),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (widget.lineNumbers) ...[
            SelectionContainer.disabled(
              child: SizedBox(
                width: gutter,
                height: height,
                child: Stack(children: [
                  // The separator only where rows are built: the view may be millions of
                  // pixels tall.
                  Positioned(
                    right: 0,
                    top: first * _lineH,
                    width: 1,
                    height: (last - first) * _lineH,
                    child: ColoredBox(color: scheme.outlineVariant),
                  ),
                  ...numbers,
                ]),
              ),
            ),
            const SizedBox(width: gap),
          ],
          Expanded(
            child: widget.wrap
                ? selectable
                : SingleChildScrollView(controller: _h, scrollDirection: Axis.horizontal, child: selectable),
          ),
        ]),
      ),
    );
  }
}

/// The selection of a code view, kept as offsets into the document: only the rows near the
/// screen exist, so the rows cannot hold it. Copying takes the document's own text between the
/// two edges (indent, blank lines and line breaks as they are, a CR or U+2028 that a row draws
/// as a picture as itself), "select all" takes the whole body however long, and rows built
/// anew while scrolling take their selection from where the edges are in the document now,
/// not from where a finger was before the page moved.
class _CodeSelection extends StaticSelectionContainerDelegate {
  _CodeSelection(this._view);
  final CodeViewState _view;

  /// Where the selection started and where it ends in the document (the start may come after
  /// the end); null when nothing is selected.
  int? _start, _end;

  /// Puts the edges the rows replay (when rows come and go) where the document offsets are on
  /// screen now.
  void placeEdges() {
    final a = _start, b = _end;
    if (a == null || b == null) return;
    final pa = _view._globalAt(a), pb = _view._globalAt(b);
    if (pa != null) updateLastSelectionEdgeLocation(globalSelectionEdgeLocation: pa, forEnd: false);
    if (pb != null) updateLastSelectionEdgeLocation(globalSelectionEdgeLocation: pb, forEnd: true);
  }

  /// The document offset of the start or end edge as the built rows have it.
  int? _edge({required bool end}) {
    final i = end ? currentSelectionEndIndex : currentSelectionStartIndex;
    if (i < 0 || i >= selectables.length) return null;
    final s = selectables[i];
    final range = s.getSelection();
    final at = _view._offsetOf(s);
    if (range == null || at == null) return null;
    return at + (end ? range.endOffset : range.startOffset);
  }

  @override
  SelectionResult dispatchSelectionEvent(SelectionEvent event) {
    placeEdges();
    final result = super.dispatchSelectionEvent(event);
    switch (event) {
      case ClearSelectionEvent():
        _start = _end = null;
      case SelectAllSelectionEvent():
        _start = 0;
        _end = _view.widget.doc.text.length;
      case SelectionEdgeUpdateEvent(type: SelectionEventType.startEdgeUpdate):
        _start = _edge(end: false);
        _end ??= _edge(end: true);
      case SelectionEdgeUpdateEvent():
        _end = _edge(end: true);
        _start ??= _edge(end: false);
      case GranularlyExtendSelectionEvent(:final isEnd) || DirectionallyExtendSelectionEvent(:final isEnd):
        // One edge moves; the other stays where the document has it.
        if (isEnd) {
          _end = _edge(end: true);
        } else {
          _start = _edge(end: false);
        }
      default:
        // A word or a paragraph: both edges are on screen.
        _start = _edge(end: false);
        _end = _edge(end: true);
    }
    return result;
  }

  @override
  void didChangeSelectables() {
    placeEdges();
    super.didChangeSelectables();
  }

  @override
  SelectedContent? getSelectedContent() {
    var a = _start, b = _end;
    if (a == null || b == null) {
      // Not tracked (should not happen): what the built rows have selected.
      for (final s in selectables) {
        final range = s.getSelection();
        final at = _view._offsetOf(s);
        if (range == null || at == null || range.startOffset == range.endOffset) continue;
        final int lo = at + math.min(range.startOffset, range.endOffset);
        final int hi = at + math.max(range.startOffset, range.endOffset);
        final pa = a, pb = b;
        a = pa == null || lo < pa ? lo : pa;
        b = pb == null || hi > pb ? hi : pb;
      }
    }
    final text = selectionText(_view.widget.doc, a, b);
    return text == null ? null : SelectedContent(plainText: text);
  }
}

/// Thin vertical lines, one per indent step, under the rows that are built.
class _GuidesPainter extends CustomPainter {
  _GuidesPainter(this.doc, this.rows, this.first, this.last, this.charW, this.lineH, this.color);
  final CodeDoc doc;
  final RowLayout rows;
  final int first, last;
  final double charW, lineH;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final unit = doc.indentUnit;
    for (var r = first; r < last; r++) {
      final level = doc.levels[rows.line[r]];
      if (level == 0) continue;
      final limit = math.min(level * unit, rows.maxHang);
      final y0 = r * lineH;
      for (var k = 0; k < level; k++) {
        final col = k * unit;
        if (col >= limit) break;
        // Under the middle of the first character of the enclosing level, on a whole pixel.
        final x = ((col + 0.5) * charW).floorToDouble() + 0.5;
        canvas.drawLine(Offset(x, y0), Offset(x, y0 + lineH), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GuidesPainter o) =>
      o.doc != doc || o.rows != rows || o.first != first || o.last != last || o.charW != charW || o.lineH != lineH || o.color != color;
}
