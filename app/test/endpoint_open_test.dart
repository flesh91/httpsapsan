import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show PlatformInt64;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/flow_detail.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/common.dart';

class _Core implements RustLibApi {
  @override
  Future<FlowDetail?> crateApiGetFlow({required PlatformInt64 id}) async => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

FlowSummary _flow(int id, {String method = 'GET', String host = 'api.example.com', required String path, int minutesAgo = 0}) => FlowSummary(
      id: id,
      startedMs: DateTime.now().millisecondsSinceEpoch - minutesAgo * 60000 - 1000 + id,
      protocol: 'HTTP/2',
      scheme: 'https',
      method: method,
      host: host,
      port: 443,
      path: path,
      status: 200,
      requestSize: 10,
      responseSize: 100,
      durationMs: 20,
      state: 'done',
      pinned: false,
    );

/// A tap on an endpoint (Hosts, Analytics): its only request opens itself, several as a list.
void main() {
  RustLib.initMock(api: _Core());

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async => call.method == 'listApps' ? <Object>[] : null,
    );
    setLanguage('en');
    capture.settings.firstRunDone = true;
    capture.debugSetFlows([
      _flow(1, path: '/v1/items?page=1'),
      _flow(2, path: '/v1/items?page=2'),
      _flow(3, path: '/v1/one?id=7'),
      // Another method and another host: not the same endpoint.
      _flow(4, method: 'POST', path: '/v1/one'),
      _flow(5, host: 'cdn.other.org', path: '/v1/one'),
    ]);
    debugResetHomeTab();
  });
  tearDown(() => capture.debugSetFlows([]));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(WidgetTester tester, String section) async {
    tester.view.physicalSize = const Size(412, 1400) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: const HomeScreen()));
    await tester.pump();
    await tester.tap(find.byKey(ValueKey(section)));
    await settle(tester);
  }

  /// The endpoint's row: its method and path (after the host in the analytics) are in it.
  Finder endpoint(String method, String path) => find
      .ancestor(of: find.byWidgetPredicate((w) => w is Text && (w.data?.endsWith(path) ?? false)), matching: find.byType(InkWell))
      .hitTestable()
      .evaluate()
      .where((e) => find.descendant(of: find.byElementPredicate((x) => x == e), matching: find.widgetWithText(Pill, method)).evaluate().isNotEmpty)
      .map((e) => find.byElementPredicate((x) => x == e))
      .first;

  Future<void> check(WidgetTester tester) async {
    await tester.tap(endpoint('GET', '/v1/one'));
    await settle(tester);
    expect(find.byType(HostFlowsScreen), findsNothing);
    expect(tester.widget<FlowDetailScreen>(find.byType(FlowDetailScreen)).id, 3);
    Navigator.of(tester.element(find.byType(FlowDetailScreen))).pop();
    await settle(tester);
    // Back where the tap was, the host still unfolded.
    await tester.tap(endpoint('GET', '/v1/items'));
    await settle(tester);
    expect(find.byType(FlowDetailScreen), findsNothing);
    expect(find.descendant(of: find.byType(HostFlowsScreen), matching: find.byType(FlowRow)), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('from the unfolded host', (tester) async {
    await open(tester, 'nav-hosts');
    await tester.tap(find.byKey(const ValueKey('endpoints-api.example.com')));
    await tester.pump();
    await check(tester);
  });

  testWidgets('from the busiest endpoints of the analytics', (tester) async {
    // One host: its rows there differ by method and path alone.
    capture.debugSetFlows([for (final f in capture.sessionFlows) if (f.host == 'api.example.com') f]);
    await open(tester, 'nav-analytics');
    await check(tester);
  });

  testWidgets('analytics: the one request of the period opens, though the session has more', (tester) async {
    capture.debugSetFlows([
      for (var i = 1; i <= 3; i++) _flow(i, path: '/v1/one', minutesAgo: 30),
      _flow(7, path: '/v1/one'),
    ]);
    await open(tester, 'nav-analytics');
    await tester.tap(endpoint('GET', '/v1/one'));
    await settle(tester);
    expect(tester.widget<FlowDetailScreen>(find.byType(FlowDetailScreen)).id, 7);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
