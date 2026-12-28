// The header that leaves with the page scrolled down and comes back with it scrolled up.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/common.dart';

const _status = 40.0, _chips = 48.0, _whole = _status + kToolbarHeight + _chips;

Widget _app(Widget home, {MediaQueryData Function(MediaQueryData)? media}) => MaterialApp(
  theme: appTheme(Brightness.dark),
  builder: (context, child) {
    final m = MediaQuery.of(context).copyWith(padding: const EdgeInsets.only(top: _status), viewPadding: const EdgeInsets.only(top: _status));
    return MediaQuery(data: media?.call(m) ?? m, child: child!);
  },
  home: home,
);

Widget _screen({int rows = 60, bool fixed = false, bool pinned = false, ScrollController? controller, VoidCallback? onButton, void Function(int)? onRow}) => HidingScaffold(
  appBar: AppBar(title: const Text('Title'), actions: [IconButton(onPressed: onButton ?? () {}, icon: const Icon(Icons.add))]),
  below: const [SizedBox(height: _chips, child: Text('chips'))],
  fixed: [if (fixed) const SizedBox(height: 30, child: Text('filters'))],
  pinned: pinned,
  body: (context) => ListView.builder(
    controller: controller,
    padding: clearOfBars(context, EdgeInsets.zero),
    itemCount: rows,
    itemExtent: 50,
    itemBuilder: (_, i) => GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => onRow?.call(i), child: Text('row $i')),
  ),
);

double _top(WidgetTester tester) => tester.getTopLeft(find.byType(AppBar)).dy;

/// A slow drag of the page by [dy], with no throw at its end.
Future<void> _drag(WidgetTester tester, double dy) async {
  final g = await tester.startGesture(const Offset(300, 400));
  for (var i = 0; i < 20; i++) {
    await g.moveBy(Offset(0, dy / 20), timeStamp: Duration(milliseconds: 50 * (i + 1)));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await g.up(timeStamp: const Duration(milliseconds: 1500));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the page starts under the header and runs on to the edge of the screen', (tester) async {
    await tester.pumpWidget(_app(_screen()));
    expect(tester.getTopLeft(find.byType(ListView)).dy, 0);
    expect(tester.getTopLeft(find.text('row 0')).dy, _whole);
  });

  testWidgets('scrolled down the header goes, with its filters; scrolled up it is back from any place', (tester) async {
    await tester.pumpWidget(_app(_screen()));
    await _drag(tester, -300);
    // All but the status bar's height, where the page shows through.
    expect(_top(tester), -(_whole - _status));
    expect(tester.getBottomLeft(find.text('chips')).dy, lessThanOrEqualTo(_status));
    await _drag(tester, -300);
    await _drag(tester, 170);
    expect(_top(tester), 0);
  });

  testWidgets('it leaves with the finger, and slides back in its own time however fast the page is thrown', (tester) async {
    await tester.pumpWidget(_app(_screen()));
    final g = await tester.startGesture(const Offset(300, 400));
    await g.moveBy(const Offset(0, -20));
    await g.moveBy(const Offset(0, -30));
    await tester.pump();
    final from = _top(tester);
    await g.moveBy(const Offset(0, -20));
    await tester.pump();
    expect(_top(tester), moreOrLessEquals(from - 20));
    await g.up();
    await tester.pumpAndSettle();
    await _drag(tester, -900);
    expect(_top(tester), -(_whole - _status));

    await tester.fling(find.byType(ListView), const Offset(0, 300), 5000);
    final way = <double>[];
    for (var i = 0; i < 40 && _top(tester) < 0; i++) {
      way.add(_top(tester));
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Close to half a second, and no frame of it a jump.
    expect(way.length, inInclusiveRange(24, 32));
    for (var i = 1; i < way.length; i++) {
      expect(way[i] - way[i - 1], inInclusiveRange(0, 12));
    }
    await tester.pumpAndSettle();
    expect(_top(tester), 0);
  });

  testWidgets('a finger that only trembles does not call it', (tester) async {
    await tester.pumpWidget(_app(_screen()));
    await _drag(tester, -400);
    final g = await tester.startGesture(const Offset(300, 400));
    await g.moveBy(const Offset(0, -30));
    await g.moveBy(const Offset(0, 5));
    await g.up();
    await tester.pumpAndSettle();
    expect(_top(tester), -(_whole - _status));
  });

  testWidgets('the filters stay under the status bar, and work there', (tester) async {
    await tester.pumpWidget(_app(_screen(fixed: true)));
    expect(tester.getTopLeft(find.text('row 0')).dy, _whole + 30);
    expect(tester.getTopLeft(find.text('filters')).dy, _whole);
    await _drag(tester, -300);
    expect(tester.getTopLeft(find.text('filters')).dy, _status);
    expect(tester.getBottomLeft(find.text('chips')).dy, lessThanOrEqualTo(_status));
    // The glass is under them too.
    expect(tester.getSize(find.byType(BackdropFilter)).height, _status + 30);
    await _drag(tester, 100);
    expect(tester.getTopLeft(find.text('filters')).dy, _whole);
  });

  testWidgets('near the top it stays: no gap in its place', (tester) async {
    await tester.pumpWidget(_app(_screen()));
    await _drag(tester, -70);
    expect(_top(tester), 0);
  });

  testWidgets('a short page keeps its header', (tester) async {
    await tester.pumpWidget(_app(_screen(rows: 3)));
    await _drag(tester, -300);
    expect(_top(tester), 0);
  });

  testWidgets('a list that got short brings the header back', (tester) async {
    await tester.pumpWidget(_app(_screen()));
    await _drag(tester, -400);
    expect(_top(tester), lessThan(0));
    await tester.pumpWidget(_app(_screen(rows: 3)));
    await tester.pumpAndSettle();
    expect(_top(tester), 0);
  });

  testWidgets('pinned, or with a screen reader, it does not go; pinned later, it comes back', (tester) async {
    await tester.pumpWidget(_app(_screen(pinned: true)));
    await _drag(tester, -300);
    expect(_top(tester), 0);
    await tester.pumpWidget(_app(_screen()));
    await _drag(tester, -300);
    expect(_top(tester), lessThan(0));
    await tester.pumpWidget(_app(_screen(pinned: true)));
    await tester.pumpAndSettle();
    expect(_top(tester), 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(_screen(), media: (m) => m.copyWith(accessibleNavigation: true)));
    await _drag(tester, -300);
    expect(_top(tester), 0);
  });

  testWidgets('a page that scrolls by itself: the header stays on the way down, and does not cover what is above', (tester) async {
    final c = ScrollController();
    addTearDown(c.dispose);
    await tester.pumpWidget(_app(_screen(controller: c)));
    c.animateTo(600, duration: const Duration(milliseconds: 150), curve: Curves.easeOut);
    await tester.pumpAndSettle();
    expect(_top(tester), 0);
    c.animateTo(300, duration: const Duration(milliseconds: 150), curve: Curves.easeOut);
    await tester.pumpAndSettle();
    expect(_top(tester), -(_whole - _status));
    c.jumpTo(0);
    await tester.pumpAndSettle();
    expect(_top(tester), 0);
  });

  testWidgets('taps reach the header while it is there, and the page once it is gone', (tester) async {
    var button = 0;
    final rows = <int>[];
    await tester.pumpWidget(_app(_screen(onButton: () => button++, onRow: rows.add)));
    await _drag(tester, -300);
    await _drag(tester, 170);
    await tester.tap(find.byIcon(Icons.add));
    // Between the buttons: not a row under the header.
    await tester.tapAt(const Offset(500, _status + 20));
    expect(button, 1);
    expect(rows, isEmpty);
    await _drag(tester, -300);
    await tester.tapAt(const Offset(500, _status + 20));
    expect(rows, hasLength(1));
  });

  testWidgets('another tab brings it back, and a list inside the page does not move it', (tester) async {
    Widget list(String name) => Builder(
      builder: (context) => ListView(
        key: Key(name),
        padding: clearOfBars(context, EdgeInsets.zero),
        children: [
          SizedBox(height: 150, child: ListView(key: Key('$name-inner'), children: [for (var i = 0; i < 40; i++) Text('$i')])),
          const SizedBox(height: 3000),
        ],
      ),
    );
    await tester.pumpWidget(_app(DefaultTabController(
      length: 2,
      child: HidingScaffold(
        appBar: AppBar(bottom: const TabBar(tabs: [Tab(text: 'A'), Tab(text: 'B')])),
        body: (_) => TabBarView(children: [list('a'), list('b')]),
      ),
    )));
    await tester.drag(find.byKey(const Key('a-inner')), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(_top(tester), 0);
    await _drag(tester, -500);
    expect(_top(tester), lessThan(0));
    DefaultTabController.of(tester.element(find.byType(TabBarView))).animateTo(1);
    await tester.pumpAndSettle();
    expect(_top(tester), 0);
  });

  testWidgets('blurred only with some of the page under it', (tester) async {
    await tester.pumpWidget(_app(_screen()));
    expect(find.byType(BackdropFilter), findsNothing);
    await _drag(tester, -300);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(tester.getSize(find.byType(BackdropFilter)).height, _status + 8);
    // The header leaves nothing to hear behind it.
    expect(tester.renderObject<RenderAnimatedOpacity>(find.descendant(of: find.byType(HidingScaffold), matching: find.byType(FadeTransition)).first).opacity.value, 0);
  });

  testWidgets('with the blur off the header, the bottom bar and the row of filters are plain, and move as before', (tester) async {
    addTearDown(() => blurOn.value = true);
    const bar = Color(0xFF123456);
    await tester.pumpWidget(_app(HidingScaffold(
      appBar: AppBar(title: const Text('Title')),
      fixed: [QuickChips(children: [for (var i = 0; i < 40; i++) QuickChip('chip $i', on: false, onTap: () {})])],
      bottomNavigationBar: const GlassBar(color: bar, child: SizedBox(height: 50)),
      body: (context) => ListView(padding: clearOfBars(context, EdgeInsets.zero), children: const [SizedBox(height: 3000)]),
    )));
    await _drag(tester, -300);
    Iterable<BackdropFilter> blurs() => tester.widgetList<BackdropFilter>(find.byType(BackdropFilter)).where((b) => b.enabled);
    Color? bottom() => tester.widget<Material>(find.descendant(of: find.byType(GlassBar), matching: find.byType(Material)).first).color;
    final gone = _top(tester);
    expect(gone, lessThan(0));
    expect(blurs().length, greaterThan(2));
    expect(bottom()!.a, lessThan(1));

    // At once, on the screen that is open.
    blurOn.value = false;
    await tester.pumpAndSettle();
    expect(blurs(), isEmpty);
    expect(bottom(), bar);
    // The page does not show through what is left of the header.
    final ground = tester.widget<ColoredBox>(find.descendant(of: find.byType(Positioned), matching: find.byType(ColoredBox)).first);
    expect(ground.color.a, 1);
    expect(_top(tester), gone);
    await _drag(tester, 170);
    expect(_top(tester), 0);

    blurOn.value = true;
    await tester.pumpAndSettle();
    expect(blurs(), isNotEmpty);
  });

  testWidgets('with the blur off the page ends right at the status bar', (tester) async {
    addTearDown(() => blurOn.value = true);
    blurOn.value = false;
    await tester.pumpWidget(_app(_screen()));
    await _drag(tester, -300);
    final ground = find.descendant(of: find.byType(Positioned), matching: find.byType(ColoredBox)).first;
    expect(tester.getSize(ground).height, _status);
  });

  testWidgets('a line under the header in every theme, the colour of the one over the bottom bar', (tester) async {
    for (final look in Look.values) {
      final theme = lookTheme(look);
      await tester.pumpWidget(MaterialApp(key: ValueKey(look), theme: theme, home: _screen()));
      final line = find.byWidgetPredicate((w) => w is Container && w.color == theme.colorScheme.outlineVariant && w.constraints?.maxHeight == 1);
      expect(line, findsOneWidget, reason: look.name);
      // Right where the header ends, so that the first row starts under it.
      expect(tester.getRect(line).bottom, tester.getTopLeft(find.text('row 0')).dy, reason: look.name);
      expect(theme.appBarTheme.shape, Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)), reason: look.name);
    }
  });

  testWidgets('over filters the line is under the bar and leaves with it: the filters have none', (tester) async {
    await tester.pumpWidget(_app(_screen(fixed: true)));
    final line = appTheme(Brightness.dark).colorScheme.outlineVariant;
    final bar = find.byWidgetPredicate((w) => w is Container && w.foregroundDecoration == BoxDecoration(border: Border(bottom: BorderSide(color: line))));
    final others = find.byWidgetPredicate((w) => (w is Container && w.color == line) || (w is ColoredBox && w.color == line));
    expect(tester.getBottomLeft(bar).dy, _status + kToolbarHeight);
    expect(others, findsNothing);
    await _drag(tester, -300);
    expect(tester.getBottomLeft(bar).dy, lessThanOrEqualTo(_status));
    expect(tester.widget<FadeTransition>(find.ancestor(of: bar, matching: find.byType(FadeTransition)).first).opacity.value, 0);
    expect(others, findsNothing);
    await _drag(tester, 170);
    expect(tester.getBottomLeft(bar).dy, _status + kToolbarHeight);
  });

  testWidgets('the page runs on under the buttons at its foot, and its end is clear of them', (tester) async {
    addTearDown(() => blurOn.value = true);
    final c = ScrollController();
    addTearDown(c.dispose);
    await tester.pumpWidget(_app(HidingScaffold(
      appBar: AppBar(title: const Text('Title')),
      foot: const SizedBox(height: 60, child: Text('Done')),
      body: (context) => ListView.builder(
        controller: c,
        padding: clearOfBars(context, EdgeInsets.zero),
        itemCount: 60,
        itemExtent: 50,
        itemBuilder: (_, i) => Text('row $i'),
      ),
    )));
    expect(tester.getRect(find.byType(ListView)).bottom, 600);
    expect(tester.getRect(find.byType(GlassBar)), const Rect.fromLTWH(0, 540, 800, 60));
    expect(find.descendant(of: find.byType(GlassBar), matching: find.byType(BackdropFilter)), findsOneWidget);
    c.jumpTo(c.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('row 59')).dy + 50, 540);
    blurOn.value = false;
    await tester.pumpAndSettle();
    expect(tester.widget<BackdropFilter>(find.descendant(of: find.byType(GlassBar), matching: find.byType(BackdropFilter))).enabled, isFalse);
  });

  testWidgets('a menu open in the header survives the first filter', (tester) async {
    String? picked;
    Widget screen(bool fixed) => _app(HidingScaffold(
      appBar: AppBar(actions: [
        PopupMenuButton<String>(onSelected: (v) => picked = v, itemBuilder: (_) => const [PopupMenuItem(value: 'a', child: Text('item'))]),
      ]),
      fixed: [if (fixed) const SizedBox(height: 30, child: Text('filters'))],
      body: (_) => const SizedBox(),
    ));
    await tester.pumpWidget(screen(false));
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.pumpWidget(screen(true));
    await tester.tap(find.text('item'));
    await tester.pumpAndSettle();
    expect(picked, 'a');
  });

  testWidgets('what is written with no keyboard on the screen stays above the buttons', (tester) async {
    await tester.pumpWidget(_app(HidingScaffold(
      appBar: AppBar(title: const Text('Title')),
      form: true,
      foot: const SizedBox(height: 100, child: Text('Save')),
      body: (context) => ListView(
        padding: clearOfBars(context, EdgeInsets.zero),
        children: const [SizedBox(height: 300), TextField(maxLines: null), SizedBox(height: 900)],
      ),
    )));
    double bottom() => tester.getRect(find.byType(ListView)).bottom;
    expect(bottom(), 600);
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(bottom(), 500);
    for (var i = 1; i < 16; i++) {
      await tester.enterText(find.byType(TextField), List.filled(i, 'line').join('\n'));
      await tester.pumpAndSettle();
    }
    expect(tester.getRect(find.byType(EditableText)).bottom, lessThanOrEqualTo(500));
    // Done with it, the page is under the buttons again.
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pumpAndSettle();
    expect(bottom(), 600);
  });
}
