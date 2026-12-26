import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/host.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/analytics.dart';
import 'package:netsieve/screens/apps.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';

/// What the figures of Analytics say of a short session and under a filter, and the search of the
/// app picker.

FlowSummary _flow(int id, {int ageMs = 5000, int status = 200}) => FlowSummary(
      id: id, startedMs: DateTime.now().millisecondsSinceEpoch - ageMs, protocol: 'HTTP/2', scheme: 'https', method: 'GET', host: 'api.example.com',
      port: 443, path: '/v1/items', status: status, contentType: 'application/json', requestSize: 10, responseSize: 10, durationMs: 5, state: 'done', pinned: false);

class _Core implements RustLibApi {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  final core = _Core();
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: core);

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (call) async {
      return call.method == 'listApps'
          ? [
              {'uid': 10001, 'package': 'com.example.weather', 'label': 'Weather', 'system': false, 'debuggable': false, 'launchable': true},
              {'uid': 10002, 'package': 'com.Example.Chat', 'label': 'Talk', 'system': false, 'debuggable': false, 'launchable': true},
            ]
          : null;
    });
    setLanguage('en');
    capture.debugSaveSettings = () async {};
    capture.settings = AppSettings();
    capture.analyticsFilter.reset();
    capture.hostFilter.reset();
  });
  tearDown(() {
    capture.debugSaveSettings = null;
    capture.debugSetFlows([]);
    capture.analyticsFilter.reset();
  });

  Future<void> show(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: Scaffold(body: home)));
    await tester.pumpAndSettle();
  }

  testWidgets('a session of a few seconds has no more requests per minute than there were', (tester) async {
    capture.debugSetFlows([for (var i = 0; i < 5; i++) _flow(i + 1, ageMs: 4000 + i * 100)]);
    await show(tester, const AnalyticsScreen());
    await tester.tap(find.text(t.allTime));
    await tester.pumpAndSettle();
    expect(find.text(t.peakAvg(5, 5)), findsOneWidget);
    // Two minutes: the busiest one is counted, and not twice.
    capture.debugSetFlows([for (var i = 0; i < 4; i++) _flow(i + 1, ageMs: 120000 + i * 100), for (var i = 0; i < 2; i++) _flow(i + 9, ageMs: 1000)]);
    await tester.pumpWidget(const SizedBox());
    await show(tester, const AnalyticsScreen());
    await tester.tap(find.text(t.allTime));
    await tester.pumpAndSettle();
    expect(find.text(t.peakAvg(4, 3)), findsOneWidget);
    // Few requests in a long time are not none.
    capture.debugSetFlows([_flow(1, ageMs: 600000)]);
    await tester.pumpWidget(const SizedBox());
    await show(tester, const AnalyticsScreen());
    await tester.tap(find.text(t.allTime));
    await tester.pumpAndSettle();
    expect(find.textContaining('<1 '), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('with every request hidden by the filter Analytics says so and takes it off', (tester) async {
    capture.debugSetFlows([_flow(1)]);
    capture.analyticsFilter.status.add('5xx');
    await show(tester, const AnalyticsScreen());
    expect(find.text(t.noMatches), findsOneWidget);
    expect(find.text(t.noDataInWindow), findsNothing);
    await tester.tap(find.text(t.resetFilters));
    await tester.pumpAndSettle();
    expect(capture.analyticsFilter.active, 0);
    expect(find.text(t.requestsOverTime), findsOneWidget);
    // An empty period is one still, filter or not.
    capture.debugSetFlows([_flow(1, ageMs: 20 * 60 * 1000)]);
    capture.analyticsFilter.status.add('5xx');
    capture.filterChanged();
    await tester.pumpAndSettle();
    expect(find.text(t.noDataInWindow), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the filter window speaks of hosts only on Hosts', (tester) async {
    capture.debugSetFlows([_flow(1)]);
    for (final (filter, hint) in [(capture.hostFilter, findsOneWidget), (capture.analyticsFilter, findsNothing)]) {
      await show(tester, SessionFilterSheet(key: ValueKey(filter), target: filter, title: 'x'));
      expect(find.text(t.hostsFilterStatusHint), hint);
    }
  });

  testWidgets('the app picker finds with a space at the end and by a package in capitals, and says when nothing is found', (tester) async {
    await Host.listApps(refresh: true);
    await show(tester, const AppsScreen());
    final field = find.byType(TextField);
    await tester.enterText(field, 'Weather ');
    await tester.pumpAndSettle();
    expect(find.text('Weather'), findsOneWidget);
    expect(find.text('Talk'), findsNothing);
    expect(find.text(t.noMatches), findsNothing);
    await tester.enterText(field, 'com.Example.Chat');
    await tester.pumpAndSettle();
    expect(find.text('Talk'), findsOneWidget);
    await tester.enterText(field, 'nothing like this');
    await tester.pumpAndSettle();
    expect(find.text(t.noMatches), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

}
