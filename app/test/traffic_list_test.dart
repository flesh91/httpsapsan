import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show Int64List, PlatformInt64;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/flow_actions.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/compose.dart';
import 'package:netsieve/screens/flow_detail.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/src/rust/api.dart' show FlowBatch;
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/widgets/common.dart';
import 'package:netsieve/widgets/pip_view.dart';
import 'package:netsieve/widgets/steady_list.dart';
import 'package:netsieve/widgets/swipe_away.dart';
import 'package:netsieve/widgets/undo_bar.dart';

/// The traffic and the hosts while requests come in, what is deleted and how, the search, and the
/// screens under the floating window.

const _shop = AppInfo(uid: 10123, package: 'com.example.shop', label: 'Demo Shop');

FlowSummary _flow(int id, {String host = 'api.example.com', String? path, bool pinned = false, String? error}) => FlowSummary(
  id: id,
  startedMs: 1700000000000 + id * 1000,
  protocol: 'HTTP/2',
  scheme: 'https',
  method: 'GET',
  host: host,
  port: 443,
  path: path ?? '/v1/items/$id',
  status: error == null ? 200 : null,
  contentType: 'application/json',
  requestSize: 1000,
  responseSize: 4096,
  durationMs: 120,
  state: error == null ? 'done' : 'error',
  error: error,
  app: _shop,
  pinned: pinned,
);

class _Core implements RustLibApi {
  String? harError;

  Completer<void>? replaying;

  @override
  Future<PlatformInt64> crateApiReplayFlow({required PlatformInt64 id}) async {
    await replaying?.future;
    return 99;
  }

  @override
  Future<String> crateApiExportHar({required Int64List ids}) async {
    exported = [for (final id in ids) id.toInt()];
    return harError == null ? '{}' : throw Exception(harError);
  }

  /// What the last export was asked for; nothing means everything the core has.
  List<int>? exported;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final core = _Core();
  RustLib.initMock(api: core);
  late List<List<int>> deleted;
  late int cleared;
  Object? saveError;

  setUp(() {
    deleted = [];
    cleared = 0;
    saveError = null;
    core.harError = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async => switch (call.method) {
        'listApps' => <Object>[],
        'saveFile' => saveError == null ? '/sdcard/x.har' : throw saveError!,
        _ => null,
      },
    );
    setLanguage('en');
    debugResetHomeTab();
    capture
      ..debugSaveSettings = (() async {})
      ..debugDeleteFlows = ((ids) async => deleted.add(ids))
      ..debugClearFlows = (() async => cleared++)
      ..settings = AppSettings(onlyApps: ['com.example.shop'], firstRunDone: true)
      ..running = false
      ..pip = false
      ..lastError = null
      ..interceptState = null
      ..ca = CaInfo(pem: 'x', der: Uint8List(0), commonName: 'c', subjectHash: 'h')
      ..trust = (user: true, system: true);
    capture.filter.scope = const [];
    capture.debugSetFlows([]);
    capture.showAllTraffic();
    capture.showAllHosts();
  });
  tearDown(() {
    capture
      ..debugSaveSettings = null
      ..debugDeleteFlows = null
      ..debugClearFlows = null
      ..pip = false;
  });

  void arrive(List<FlowSummary> flows) =>
      capture.debugOnBatch(FlowBatch(cleared: false, removed: Int64List(0), flows: flows, heldCount: 0, heldGeneration: 0, savedRevision: 0, stepsRevision: 0));

  Future<void> open(WidgetTester tester, {String tab = 'traffic'}) async {
    tester.view.physicalSize = const Size(412, 900) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const HttpSapsanApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('nav-$tab')));
    await tester.pumpAndSettle();
  }

  /// Lets the snack bars and the timers end.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  Finder row(int id) => find.text('/v1/items/$id', findRichText: true);
  List<int> all() => [for (final f in capture.all) f.id.toInt()];
  double top(WidgetTester tester, Finder f) => tester.getTopLeft(f).dy;
  Finder list(Type rowType) =>
      find.ancestor(of: find.byType(rowType).first, matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down)).first;

  Future<void> swipe(WidgetTester tester, Finder f) async {
    await tester.drag(f, const Offset(-500, 0));
    await tester.pumpAndSettle();
  }

  testWidgets('the first card is as far under the filters in the traffic as in the hosts', (tester) async {
    for (final tab in ['traffic', 'hosts']) {
      capture.debugSetFlows([_flow(1), _flow(2)]);
      await open(tester, tab: tab);
      final card = find.descendant(of: find.byType(SteadyList), matching: find.byType(Card)).first;
      final shape = tester.getRect(find.descendant(of: card, matching: find.byType(Material)).first);
      expect(shape.top - tester.getRect(find.byType(QuickChips)).bottom, 12, reason: tab);
      await close(tester);
    }
  });

  group('requests coming in', () {
    for (final tab in ['traffic', 'hosts']) {
      testWidgets('a swipe under way in the $tab still takes the row away', (tester) async {
        capture.debugSetFlows([_flow(1, host: 'a.example.com', path: '/a'), _flow(2, host: 'b.example.com', path: '/b')]);
        await open(tester, tab: tab);
        final target = tab == 'traffic' ? find.text('/a', findRichText: true) : find.text('a.example.com');
        final finger = await tester.startGesture(tester.getCenter(target));
        await finger.moveBy(const Offset(-60, 0));
        await finger.moveBy(const Offset(-60, 0));
        await tester.pump();
        arrive([_flow(3, host: 'c.example.com', path: '/c')]);
        await tester.pump();
        await finger.moveBy(const Offset(-200, 0));
        await tester.pump();
        await finger.up();
        // The card slides away and its space closes: a request comes then too.
        await tester.pump(const Duration(milliseconds: 100));
        arrive([_flow(4, host: 'd.example.com', path: '/d')]);
        await tester.pumpAndSettle();
        expect(target, findsNothing);
        expect(find.text(t.undo), findsOneWidget);
        await close(tester);
        await tester.pump();
      });
    }

    testWidgets('a long press under way still opens the menu', (tester) async {
      capture.debugSetFlows([_flow(1), _flow(2)]);
      await open(tester);
      final finger = await tester.startGesture(tester.getCenter(row(1)));
      await tester.pump(const Duration(milliseconds: 200));
      arrive([_flow(3)]);
      // The frame with the new row, before the press is long enough.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await close(tester);
    });

    testWidgets('the rows of a scrolled list stay where they are, however many come', (tester) async {
      // Two pinned on top: new requests go between them and the rest.
      capture.debugSetFlows([_flow(1, pinned: true), _flow(2, pinned: true), for (var i = 3; i <= 60; i++) _flow(i)]);
      await open(tester);
      await tester.drag(list(FlowRow), const Offset(0, -900));
      await tester.pumpAndSettle();
      final seen = [for (final e in find.byType(FlowRow).hitTestable().evaluate()) (e.widget as FlowRow).flow.id.toInt()];
      final id = seen[seen.length ~/ 2];
      final at = top(tester, row(id));
      arrive([_flow(61)]);
      await tester.pumpAndSettle();
      expect(top(tester, row(id)), moreOrLessEquals(at, epsilon: 0.5));
      // More than there is room for on the screen, of another height.
      arrive([for (var i = 62; i <= 120; i++) _flow(i, error: 'connection reset')]);
      await tester.pumpAndSettle();
      expect(top(tester, row(id)), moreOrLessEquals(at, epsilon: 0.5));
      // One above the screen goes away.
      await capture.deleteFlowIds([110]);
      await tester.pumpAndSettle();
      expect(top(tester, row(id)), moreOrLessEquals(at, epsilon: 0.5));
      // Up again, everything is there, from the newest on.
      for (var i = 0; i < 40; i++) {
        await tester.fling(list(FlowRow), const Offset(0, 500), 5000);
        await tester.pumpAndSettle();
      }
      expect(find.text(t.pinned), findsWidgets);
      expect(row(2), findsOneWidget);
      expect(row(120), findsOneWidget);
      // At the top a new one pushes the others down, as before.
      final newest = top(tester, row(120));
      arrive([_flow(121)]);
      await tester.pumpAndSettle();
      expect(top(tester, row(121)), moreOrLessEquals(newest, epsilon: 0.5));
      expect(top(tester, row(120)), greaterThan(newest));
      await close(tester);
    });

    testWidgets('a finger drags a scrolled list on while requests come', (tester) async {
      capture.debugSetFlows([for (var i = 1; i <= 60; i++) _flow(i)]);
      await open(tester);
      await tester.drag(list(FlowRow), const Offset(0, -900));
      await tester.pumpAndSettle();
      final seen = [for (final e in find.byType(FlowRow).hitTestable().evaluate()) (e.widget as FlowRow).flow.id.toInt()];
      final id = seen[seen.length ~/ 2];
      final at = top(tester, row(id));
      final finger = await tester.startGesture(tester.getCenter(list(FlowRow)));
      await finger.moveBy(const Offset(0, -30));
      await finger.moveBy(const Offset(0, -30));
      await tester.pump();
      final moved = top(tester, row(id));
      arrive([_flow(61), _flow(62)]);
      await tester.pump();
      expect(top(tester, row(id)), moreOrLessEquals(moved, epsilon: 0.5));
      await finger.moveBy(const Offset(0, -20));
      await tester.pump();
      expect(top(tester, row(id)), moreOrLessEquals(moved - 20, epsilon: 0.5));
      expect(moved, lessThan(at));
      await finger.up();
      await close(tester);
    });

    testWidgets('the hosts change places only at the top of their list', (tester) async {
      capture.debugSetFlows([for (var i = 1; i <= 30; i++) _flow(i, host: 'h$i.example.com')]);
      await open(tester, tab: 'hosts');
      await tester.drag(list(SwipeAway), const Offset(0, -700));
      await tester.pumpAndSettle();
      List<String> hosts() => [
        for (final e in find.textContaining(RegExp(r'^h\d+\.example\.com$')).hitTestable().evaluate()) (e.widget as Text).data!,
      ];
      final before = hosts();
      final at = top(tester, find.text(before[2]));
      // The one at the bottom of the screen speaks, one from below it, and a new one.
      arrive([_flow(31, host: before.last), _flow(32, host: 'h1.example.com'), _flow(33, host: 'h99.example.com')]);
      await tester.pumpAndSettle();
      expect(hosts(), before);
      expect(top(tester, find.text(before[2])), moreOrLessEquals(at, epsilon: 0.5));
      for (var i = 0; i < 6; i++) {
        await tester.fling(list(SwipeAway), const Offset(0, 500), 5000);
        await tester.pumpAndSettle();
      }
      expect(hosts().take(3), ['h99.example.com', 'h1.example.com', before.last]);
      await close(tester);
    });
  });

  group('a request swiped away', () {
    testWidgets('comes back with Undo, whatever came and was filtered meanwhile', (tester) async {
      capture.debugSetFlows([_flow(1), _flow(2), _flow(3)]);
      await open(tester);
      await swipe(tester, row(2));
      expect(row(2), findsNothing);
      expect(find.text(t.deleted), findsOneWidget);
      arrive([_flow(4), _flow(2)]);
      capture.setQuery('items');
      await tester.pump();
      expect(row(2), findsNothing);
      expect(capture.sessionFlows, hasLength(3));
      await tester.tap(find.text(t.undo));
      await tester.pumpAndSettle();
      expect(row(2), findsOneWidget);
      await close(tester);
      expect(deleted, isEmpty);
      expect(all(), [1, 2, 3, 4]);
    });

    testWidgets('is deleted once the snack bar goes, or the next one is swiped', (tester) async {
      capture.debugSetFlows([_flow(1), _flow(2), _flow(3)]);
      await open(tester);
      await swipe(tester, row(2));
      expect(deleted, isEmpty);
      await swipe(tester, row(3));
      expect(deleted, [
        [2],
      ]);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(deleted, [
        [2],
        [3],
      ]);
      expect(all(), [1]);
      await close(tester);
    });

    testWidgets('is deleted when its screen is left', (tester) async {
      capture.debugSetFlows([_flow(1), _flow(2)]);
      await open(tester, tab: 'hosts');
      await tester.tap(find.text('api.example.com'));
      await tester.pumpAndSettle();
      await swipe(tester, row(2));
      expect(deleted, isEmpty);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(deleted, [
        [2],
      ]);
      expect(find.text(t.undo), findsNothing);
      await close(tester);
      expect(deleted, hasLength(1));
    });
  });

  testWidgets('Undo brings a host back to its place in a scrolled list', (tester) async {
    capture.debugSetFlows([for (var i = 1; i <= 30; i++) _flow(i, host: 'h$i.example.com')]);
    await open(tester, tab: 'hosts');
    await tester.drag(list(SwipeAway), const Offset(0, -700));
    await tester.pumpAndSettle();
    List<String> hosts() => [
      for (final e in find.textContaining(RegExp(r'^h\d+\.example\.com$')).hitTestable().evaluate()) (e.widget as Text).data!,
    ];
    final before = hosts();
    await swipe(tester, find.text(before[2]));
    expect(hosts(), isNot(contains(before[2])));
    await tester.tap(find.text(t.undo));
    await tester.pumpAndSettle();
    expect(hosts().take(4), before.take(4));
    await close(tester);
    expect(deleted, isEmpty);
  });

  testWidgets('sending a request again takes no Undo away and holds none back', (tester) async {
    capture.debugSetFlows([_flow(1), _flow(2), _flow(3)]);
    await open(tester);
    await swipe(tester, row(2));
    core.replaying = Completer<void>();
    final sent = replayFlow(tester.element(row(3)), 3);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(t.undo), findsOneWidget);
    expect(deleted, isEmpty);
    // The server says nothing yet: the next swipe has its Undo at once.
    await swipe(tester, row(1));
    expect(deleted, [
      [2],
    ]);
    expect(find.text(t.sending), findsNothing);
    expect(find.text(t.undo), findsOneWidget);
    core.replaying!.completeError(Exception('refused'));
    await sent;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(t.undo), findsOneWidget);
    await tester.tap(find.text(t.undo));
    // Then the failure is said.
    await tester.pumpAndSettle();
    expect(find.textContaining('refused'), findsOneWidget);
    expect(capture.sessionFlows, hasLength(2));
    await close(tester);
    expect(deleted, hasLength(1));
  });

  testWidgets('sent again from the menu, the answer does not open over a screen opened meanwhile', (tester) async {
    capture.debugSetFlows([_flow(1)]);
    await open(tester);
    final slow = core.replaying = Completer<void>();
    await tester.longPress(row(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.replay));
    await tester.pumpAndSettle();
    final nav = Navigator.of(tester.element(row(1)));
    unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('another')))));
    await tester.pumpAndSettle();
    slow.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('another').hitTestable(), findsOneWidget);
    expect(find.byType(FlowDetailScreen, skipOffstage: false), findsNothing);
    await close(tester);
  });

  testWidgets('the Undo of a deleted rule stays while a request is sent again', (tester) async {
    capture.debugSetFlows([_flow(1), _flow(2)]);
    await open(tester);
    final messenger = ScaffoldMessenger.of(tester.element(row(1)));
    showUndo(messenger, SnackBar(content: const Text('rule'), persist: false, action: SnackBarAction(label: t.undo, onPressed: () {})));
    await tester.pumpAndSettle();
    core.replaying = Completer<void>()..completeError(Exception('refused'));
    await replayFlow(tester.element(row(1)), 1);
    await tester.pump(const Duration(milliseconds: 600));
    expect((find.text('rule').evaluate().length, find.textContaining('refused').evaluate().length), (1, 0));
    // The failure is not in the queue before the Undo of a swipe.
    await swipe(tester, row(2));
    await tester.pump(const Duration(milliseconds: 600));
    expect((find.text('rule').evaluate().length, find.text(t.undo).evaluate().length, find.textContaining('refused').evaluate().length), (0, 1, 0));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 2));
    expect(find.textContaining('refused'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a request on its way holds back no other message', (tester) async {
    capture.debugSetFlows([_flow(1), _flow(2), _flow(3)]);
    await open(tester);
    final slow = core.replaying = Completer<void>();
    final first = replayFlow(tester.element(row(3)), 3);
    await tester.pumpAndSettle();
    expect(find.text(t.sending), findsOneWidget);
    core.replaying = Completer<void>()..completeError(Exception('refused'));
    await replayFlow(tester.element(row(2)), 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('refused'), findsOneWidget);
    slow.completeError(Exception('timed out'));
    await first;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('timed out'), findsOneWidget);
    await close(tester);
  });

  testWidgets('with a screen reader a failure that comes at once is said', (tester) async {
    late BuildContext top;
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(accessibleNavigation: true), child: child!),
      initialRoute: '/top',
      routes: {
        '/': (_) => const Scaffold(),
        '/top': (_) => Scaffold(body: Builder(builder: (context) {
          top = context;
          return const SizedBox();
        })),
      },
    ));
    await tester.pumpAndSettle();
    core.replaying = Completer<void>();
    final sent = replayFlow(top, 3);
    await tester.pump(const Duration(milliseconds: 100));
    core.replaying!.completeError(Exception('refused'));
    await sent;
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('refused'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('a host swiped away leaves its pinned requests', (tester) async {
    capture.debugSetFlows([_flow(1), _flow(2, pinned: true), _flow(3, host: 'b.example.com')]);
    await open(tester, tab: 'hosts');
    await swipe(tester, find.text('api.example.com'));
    expect(find.text(t.hostRemoved('api.example.com', 1)), findsOneWidget);
    // The host stays with the pinned one.
    expect(find.text('api.example.com'), findsOneWidget);
    expect([for (final f in capture.sessionFlows) f.id.toInt()], [2, 3]);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(deleted, [
      [1],
    ]);
    // Nothing but pinned: the card comes back.
    await swipe(tester, find.text('api.example.com'));
    expect(find.text(t.pinnedStay(1)), findsOneWidget);
    expect(find.text('api.example.com'), findsOneWidget);
    await close(tester);
    expect(all(), [2, 3]);
  });

  group('Clear on the traffic', () {
    final button = find.byKey(const ValueKey('traffic-delete'));

    testWidgets('asks, and clears everything but the pinned', (tester) async {
      capture.debugSetFlows([_flow(1), _flow(2, host: 'b.example.com'), _flow(3, pinned: true)]);
      await open(tester);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text(t.clearAllTitle), findsOneWidget);
      expect(find.text(t.deleteHostsText(2, 2, 1)), findsOneWidget);
      await tester.tap(find.text(t.cancel));
      await tester.pumpAndSettle();
      expect(cleared, 0);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.clear));
      await tester.pumpAndSettle();
      expect(cleared, 1);
      await close(tester);
    });

    testWidgets('takes only what the search shows, and says so', (tester) async {
      capture.debugSetFlows([_flow(1, path: '/weather/1'), _flow(2, path: '/weather/2', pinned: true), _flow(3)]);
      await open(tester);
      capture.setQuery('weather');
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text(t.deleteShownFlowsTitle), findsOneWidget);
      expect(find.text(t.deleteFlowsText(1, 1)), findsOneWidget);
      // One that comes while it asks was not counted.
      arrive([_flow(4, path: '/weather/4')]);
      await tester.pump();
      await tester.tap(find.text(t.delete));
      await tester.pumpAndSettle();
      expect(cleared, 0);
      expect(deleted, [
        [1],
      ]);
      expect(all(), [2, 3, 4]);
      await close(tester);
    });
  });

  group('the selected hosts', () {
    final sheet = find.byType(BottomSheet);
    Finder tile(String host) => find.descendant(of: sheet, matching: find.widgetWithText(CheckboxListTile, host));

    Future<void> openFilters(WidgetTester tester, Finder reveal) async {
      await tester.tap(find.byTooltip(t.filters).first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(reveal, 120, scrollable: find.descendant(of: sheet, matching: find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
    }

    testWidgets('a space after the name still finds a host; without a match it does not say there are none', (tester) async {
      capture.debugSetFlows([for (var i = 1; i <= 9; i++) _flow(i, host: 'h$i.example.com')]);
      await open(tester);
      final search = find.widgetWithText(TextField, t.searchHosts);
      await openFilters(tester, search);
      await tester.enterText(search, 'H7.example ');
      await tester.pumpAndSettle();
      expect(tile('h7.example.com'), findsOneWidget);
      expect(tile('h1.example.com'), findsNothing);
      await tester.enterText(search, 'nowhere');
      await tester.pumpAndSettle();
      expect(find.text(t.noHostsYet), findsNothing);
      expect(find.text(t.noMatches), findsOneWidget);
      await close(tester);
    });

    testWidgets('a tick filters the list and moves no row', (tester) async {
      capture.debugSetFlows([_flow(1, host: 'a.example.com'), _flow(2, host: 'a.example.com'), _flow(3, host: 'b.example.com', path: '/b')]);
      await open(tester);
      await openFilters(tester, tile('b.example.com'));
      expect(top(tester, tile('a.example.com')), lessThan(top(tester, tile('b.example.com'))));
      await tester.tap(tile('b.example.com'));
      // Now the busiest: its row stays too.
      arrive([for (var i = 4; i < 9; i++) _flow(i, host: 'b.example.com', path: '/b')]);
      await tester.pumpAndSettle();
      expect(top(tester, tile('a.example.com')), lessThan(top(tester, tile('b.example.com'))));
      await tester.tap(find.text(t.apply));
      await tester.pumpAndSettle();
      expect({for (final f in capture.visible) f.host}, {'b.example.com'});
      expect(capture.settings.scopeOnly, isFalse);
      await close(tester);
    });

    testWidgets('a capture kept to them says so on the traffic, and Reset ends it', (tester) async {
      capture.settings
        ..scopeHosts = ['a.example.com']
        ..scopeOnly = true;
      capture.filter.scope = capture.settings.scopeHosts;
      capture.debugSetFlows([_flow(1, host: 'a.example.com')]);
      await open(tester);
      final chip = find.byKey(const ValueKey('scope-only-chip'));
      expect(chip, findsOneWidget);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      // At once: the window goes with it.
      await tester.tap(find.descendant(of: sheet, matching: find.text(t.resetFilters)));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(capture.settings.scopeOnly, isFalse);
      expect(capture.settings.scopeHosts, isEmpty);
      expect(chip, findsNothing);
      // The same from the bar.
      capture.settings
        ..scopeHosts = ['a.example.com']
        ..scopeOnly = true;
      capture.filterChanged();
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.resetFilters));
      await tester.pumpAndSettle();
      expect(capture.settings.scopeOnly, isFalse);
      expect(chip, findsNothing);
      await close(tester);
    });
  });

  group('the search', () {
    test('finds a pasted address, encoded or as people read it', () {
      final kava = Uri.encodeQueryComponent('Кава з молоком');
      capture.debugSetFlows([
        _flow(1, host: 'api.shop.example', path: '/v2/orders?id=7'),
        _flow(2, host: 'api.shop.example', path: '/v2/search?q=$kava'),
        _flow(3, host: 'other.example', path: '/v2/bad?q=%FF%2'),
      ]);
      List<int> found(String q) {
        capture.setQuery(q);
        return [for (final f in capture.visible) f.id.toInt()];
      }

      expect(found('https://api.shop.example/v2/orders?id=7'), [1]);
      expect(found(' https://api.shop.example:443/v2/orders'), [1]);
      expect(found('https://api.shop.example'), [1, 2]);
      expect(found('https://api.shop.example/v2/search?q=$kava'), [2]);
      expect(found('https://api.shop.example/v2/search?q=Кава з молоком'), [2]);
      expect(found('кава з'), [2]);
      expect(found('get api.shop'), [1, 2]);
      expect(found('%FF'), [3]);
      expect(found('https://nowhere.example'), isEmpty);
    });

    testWidgets('finds a host and its endpoint by a pasted address', (tester) async {
      capture.debugSetFlows([
        _flow(1, host: 'api.shop.example', path: '/v2/orders'),
        _flow(2, host: 'api.shop.example', path: '/v2/${Uri.encodeComponent('кава')}'),
        _flow(3, host: 'other.example'),
      ]);
      await open(tester, tab: 'hosts');
      for (final q in ['https://api.shop.example', 'https://api.shop.example:443/', 'https://api.shop.example/v2/orders?id=7', 'кава']) {
        capture.setHostQuery(q);
        await tester.pumpAndSettle();
        expect(find.text('api.shop.example'), findsOneWidget, reason: q);
        expect(find.text('other.example'), findsNothing, reason: q);
      }
      await close(tester);
    });

    testWidgets('with nothing found says so and leads back', (tester) async {
      capture.debugSetFlows([_flow(1), _flow(2)]);
      await open(tester);
      final none = find.byKey(const ValueKey('no-matches'));
      Finder reset() => find.descendant(of: none, matching: find.text(t.resetFilters));
      capture.setQuery('zzzz');
      await tester.pumpAndSettle();
      expect(none, findsOneWidget);
      expect(find.text(t.emptyTrafficText), findsNothing);
      await tester.tap(reset());
      await tester.pumpAndSettle();
      expect(row(1), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('nav-hosts')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(t.tunnelledHostsN(0)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.tunnelledHostsN(0)));
      await tester.pumpAndSettle();
      expect(none, findsOneWidget);
      await tester.tap(reset());
      await tester.pumpAndSettle();
      expect(find.text('api.example.com'), findsOneWidget);
      await close(tester);
    });
  });

  testWidgets('the chip of an app filter has the name of the app', (tester) async {
    capture.debugSetFlows([_flow(1)]);
    capture.filter.apps.addAll(['com.example.shop', 'com.example.gone']);
    await open(tester);
    expect(find.widgetWithText(InputChip, 'Demo Shop'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'gone'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a HAR export leaves out what was swiped away', (tester) async {
    capture.debugSetFlows([_flow(1), _flow(2)]);
    await open(tester);
    Future<List<int>?> export() async {
      await tester.tap(find.byType(MoreMenu).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text(t.exportHar));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      return core.exported;
    }

    expect(await export(), isEmpty);
    await swipe(tester, row(2));
    expect(await export(), [1]);
    expect(deleted, isEmpty);
    // Nothing left is not everything.
    await swipe(tester, row(1));
    expect(await export(), [0]);
    await close(tester);
  });

  testWidgets('a HAR export that fails says why', (tester) async {
    capture.debugSetFlows([_flow(1)]);
    await open(tester);
    Future<void> export() async {
      await tester.tap(find.byType(MoreMenu).hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.exportHar));
      await tester.pumpAndSettle();
    }

    saveError = PlatformException(code: 'save', message: 'No space left on device');
    await export();
    expect(find.textContaining('No space left on device'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    core.harError = 'the core is busy';
    await export();
    expect(find.textContaining('the core is busy'), findsOneWidget);
    await close(tester);
  });

  group('the floating window', () {
    const small = Size(130, 231);

    /// As on Android: the size changes and the word comes apart, in either order.
    Future<void> float(WidgetTester tester, {bool sizeFirst = true}) async {
      void size() => tester.view.physicalSize = small * 3;
      void word() {
        capture.pip = true;
        capture.filterChanged();
      }

      (sizeFirst ? size : word)();
      await tester.pump();
      (sizeFirst ? word : size)();
      await tester.pump(const Duration(milliseconds: 500));
    }

    Future<void> back(WidgetTester tester) async {
      capture.pip = false;
      capture.filterChanged();
      await tester.pump();
      tester.view.physicalSize = const Size(412, 900) * 3;
      await tester.pumpAndSettle();
    }

    for (final sizeFirst in [true, false]) {
      testWidgets('keeps the screens and what was typed, ${sizeFirst ? 'size' : 'word'} first', (tester) async {
        capture.debugSetFlows([for (var i = 1; i <= 40; i++) _flow(i)]);
        await open(tester);
        await tester.drag(list(FlowRow), const Offset(0, -600));
        await tester.pumpAndSettle();
        final seen = (find.byType(FlowRow).hitTestable().evaluate().elementAt(2).widget as FlowRow).flow.id.toInt();
        final at = top(tester, row(seen));
        Navigator.of(tester.element(find.byType(CaptureFab))).push(MaterialPageRoute<void>(builder: (_) => const NewRequestScreen()));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(EditableText).first, 'https://typed.example/v1');
        await tester.pump();
        final width = tester.getSize(find.byType(NewRequestScreen)).width;
        await float(tester, sizeFirst: sizeFirst);
        expect(find.byType(PipView), findsOneWidget);
        expect(find.byType(NewRequestScreen), findsNothing);
        final hidden = find.byType(NewRequestScreen, skipOffstage: false);
        expect(tester.getSize(hidden).width, width);
        expect(MediaQuery.sizeOf(tester.element(hidden)), const Size(412, 900));
        expect(TickerMode.valuesOf(tester.element(hidden)).enabled, isFalse);
        await back(tester);
        expect(find.byType(PipView), findsNothing);
        expect(find.text('https://typed.example/v1'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        if (find.byType(AlertDialog).evaluate().isEmpty) {
          expect(top(tester, row(seen)), moreOrLessEquals(at, epsilon: 0.5));
        }
        await close(tester);
      });
    }

    testWidgets('it leads back to the section or the screen that was left', (tester) async {
      capture.debugSetFlows([_flow(1)]);
      await open(tester, tab: 'overview');
      HomeTab section() => HomeTab.values.singleWhere((tab) {
        final button = find.ancestor(of: find.byKey(ValueKey('nav-${tab.name}')), matching: find.byType(Semantics)).first;
        return tester.widget<Semantics>(button).properties.selected ?? false;
      });
      for (final tab in [...HomeTab.values, HomeTab.overview]) {
        await tester.tap(find.byKey(ValueKey('nav-${tab.name}')));
        await tester.pumpAndSettle();
        await float(tester);
        // A request comes while the window is there.
        arrive([_flow(100 + tab.index)]);
        await tester.pump();
        await back(tester);
        expect(section(), tab);
        expect(find.byKey(const ValueKey('capture-card')).hitTestable(), tab == HomeTab.overview ? findsOneWidget : findsNothing);
      }
      Navigator.of(tester.element(find.byType(CaptureFab))).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('other'))));
      await tester.pumpAndSettle();
      await float(tester);
      await back(tester);
      expect(find.text('other'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(section(), HomeTab.overview);
      await close(tester);
    });

    testWidgets('the plate under the buttons knows the open screen after it', (tester) async {
      tester.view.viewPadding = const FakeViewPadding(bottom: 48 * 3);
      await open(tester);
      final plate = find.byKey(const ValueKey('buttons-plate'));
      Navigator.of(tester.element(find.byType(CaptureFab))).push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();
      expect(plate, findsOneWidget);
      await float(tester);
      expect(plate, findsNothing);
      await back(tester);
      expect(plate, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(plate, findsNothing);
      await close(tester);
    });

    testWidgets('a field left with the keyboard is laid out without it', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('search-button')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'orders');
      await tester.pump();
      capture.pip = true;
      capture.filterChanged();
      tester.view
        ..physicalSize = small * 3
        ..viewInsets = FakeViewPadding.zero;
      await tester.pump();
      final field = find.byType(TextField, skipOffstage: false);
      expect(MediaQuery.viewInsetsOf(tester.element(field)).bottom, 0);
      await back(tester);
      expect(find.widgetWithText(TextField, 'orders'), findsOneWidget);
      expect(capture.query, 'orders');
      await close(tester);
    });
  });
}
