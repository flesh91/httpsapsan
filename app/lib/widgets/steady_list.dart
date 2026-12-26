import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// A list whose rows come and go while it is read. Each row keeps its state (a swipe or a long press
/// under way) when others push it to another place: [placeOf] says where it is now. Scrolled away
/// from the top, the rows on the screen stay where they are, whatever comes or goes above them; at
/// the top new rows push the others down, as in any list.
class SteadyList extends BoxScrollView {
  const SteadyList({
    super.key,
    super.controller,
    super.padding,
    required this.itemCount,
    required this.placeOf,
    required this.itemBuilder,
  });
  final int itemCount;

  /// The place of the row that [itemBuilder] gave this key; null when it is gone.
  final int? Function(Key key) placeOf;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget buildChildLayout(BuildContext context) => _SteadySliver(
    delegate: SliverChildBuilderDelegate(itemBuilder, childCount: itemCount, findChildIndexCallback: placeOf),
  );
}

class _SteadySliver extends SliverList {
  const _SteadySliver({required super.delegate});

  @override
  RenderSliverList createRenderObject(BuildContext context) =>
      _RenderSteadySliver(childManager: context as SliverMultiBoxAdaptorElement);
}

typedef _Row = ({RenderBox box, int index, double offset});

class _RenderSteadySliver extends RenderSliverList {
  _RenderSteadySliver({required super.childManager});

  /// The rows on the screen at the end of the last layout, from the top; none at the top of the list.
  List<_Row> _held = const [];

  /// The mean height of [_held].
  double _height = 0;

  SliverMultiBoxAdaptorParentData _data(RenderBox box) => box.parentData! as SliverMultiBoxAdaptorParentData;

  bool _inList(RenderBox box) => box.parent == this && !_data(box).keptAlive;

  @override
  void performLayout() {
    // The first row still there. One taken away gives its place to the next.
    final row = constraints.scrollOffset <= 0 ? null : _held.where((r) => _inList(r.box)).firstOrNull;
    _held = const [];
    if (row != null) {
      // Rows were put in or taken out above it. The base class would lay it out after them, too far
      // down, or drop it when there are many. It goes on from this row instead; how high the rows
      // above are it finds out when they are scrolled to, as for any row not built yet.
      final moved = _data(row.box).index! - row.index;
      if (moved != 0) {
        var above = 0;
        for (var c = firstChild; c != null && c != row.box; c = childAfter(c)) {
          above++;
        }
        collectGarbage(above, 0);
        final index = _data(row.box).index!;
        var offset = row.offset + moved * _height;
        if (index == 0) {
          offset = 0;
        } else if (offset <= 0) {
          offset = index * _height;
        }
        _data(row.box).layoutOffset = offset;
        if (_correct(offset, row)) return;
      }
    }
    super.performLayout();
    if (geometry!.scrollOffsetCorrection != null) return;
    // A row above it, built but off the screen, changed its height.
    if (row != null && _inList(row.box) && _correct(_data(row.box).layoutOffset!, row)) return;
    _hold();
  }

  /// Scrolls by as much as [row] moved, to [offset], so it stays where it is on the screen.
  bool _correct(double offset, _Row row) {
    final by = offset - row.offset;
    if (by.abs() < precisionErrorTolerance) return false;
    _held = [(box: row.box, index: _data(row.box).index!, offset: offset)];
    geometry = SliverGeometry(scrollOffsetCorrection: by);
    return true;
  }

  void _hold() {
    final top = constraints.scrollOffset;
    if (top <= 0) return;
    final end = top + constraints.remainingPaintExtent;
    final held = <_Row>[];
    var height = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      final offset = _data(c).layoutOffset!;
      if (offset >= end) break;
      if (offset + paintExtentOf(c) <= top) continue;
      held.add((box: c, index: _data(c).index!, offset: offset));
      height += paintExtentOf(c);
    }
    if (held.isEmpty) return;
    _held = held;
    _height = height / held.length;
  }
}
