import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show Int64List;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/findings.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/findings.dart';
import 'package:netsieve/screens/flow_detail.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/common.dart';

/// The security findings: the row on the overview, the marks and the chip in the traffic, the
/// list, one finding, and what the user says of it.

const _secret = 'not-a-real-key-0123456789';

Finding _finding(int n, {FindingRule rule = FindingRule.objectId, RiskLevel level = RiskLevel.medium, bool unproven = false, String subject = 'orders',
        FindingPlace place = FindingPlace.responseBody, String text = '"k": "$_secret"', String? secret = _secret, FindingVerdict? verdict, List<int> flows = const [1]}) =>
    Finding(
      key: 'k$n', method: 'GET', host: 'api.example.com', path: '/v1/orders/{id}', verdict: verdict, flows: Int64List.fromList(flows), lastMs: n,
      found: FlowFinding(rule: rule, level: level, unproven: unproven, subject: subject, place: place, text: text, secret: secret),
    );

Finding _marked(Finding f, FindingVerdict? v) => Finding(key: f.key, method: f.method, host: f.host, path: f.path, found: f.found, verdict: v, flows: f.flows, lastMs: f.lastMs);

FlowSummary _flow(int id, {RiskLevel? risk, String path = '/v1/items'}) => FlowSummary(
      id: id, startedMs: DateTime.now().millisecondsSinceEpoch - 5000, protocol: 'HTTP/2', scheme: 'https', method: 'GET', host: 'api.example.com', port: 443,
      path: path, status: 200, contentType: 'application/json', requestSize: 10, responseSize: 10, durationMs: 5, state: 'done', pinned: false, risk: risk);

class _Core implements RustLibApi {
  List<Finding> all = [];
  int examples = 0;
  @override
  Future<List<Finding>> crateApiFindingsList() async => [...all];
  @override
  Future<void> crateApiFindingMark({required String key, FindingVerdict? verdict}) async =>
      all = [for (final f in all) f.key == key ? _marked(f, verdict) : f];
  @override
  Future<String> crateApiFindingsFalseExport() async => jsonEncode({'examples': List.filled(examples, {})});
  @override
  Future<List<String>> crateApiAutoBypassedHosts() async => const [];
  @override
  Future<FlowDetail?> crateApiGetFlow({required int id}) async => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  final core = _Core();
  RustLib.initMock(api: core);
  final saved = <String>[];

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (call) async {
      if (call.method == 'saveFile') {
        saved.add((call.arguments as Map)['name'] as String);
        return 'Download/file.json';
      }
      return call.method == 'listApps' ? <Object>[] : null;
    });
    saved.clear();
    setLanguage('en');
    debugResetHomeTab();
    capture.debugSaveSettings = () async {};
    capture.settings = AppSettings(onlyApps: ['com.example.shop'], firstRunDone: true);
    capture.filter.reset();
    core.examples = 0;
    core.all = [
      _finding(1, rule: FindingRule.secretKey, level: RiskLevel.high, subject: 'Stripe', flows: [1, 2]),
      _finding(2, unproven: true, secret: null, text: '/v1/orders/20417', place: FindingPlace.url, flows: [3]),
      _finding(3, rule: FindingRule.serverVersion, level: RiskLevel.low, subject: 'nginx/1.18.0', secret: null),
    ];
    capture.debugSetFlows([_flow(1, risk: RiskLevel.high), _flow(2, risk: RiskLevel.high), _flow(3, risk: RiskLevel.medium), _flow(4, risk: RiskLevel.low), _flow(5)]);
    await capture.refreshFindings();
  });
  tearDown(() {
    capture.debugSaveSettings = null;
    capture.settings = AppSettings();
    capture.debugSetFlows([]);
    capture.findings = const [];
  });

  Widget app(Widget home, {double scale = 1}) => MaterialApp(
        theme: appTheme(Brightness.dark),
        locale: t.locale,
        home: home,
        builder: (context, child) =>
            MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
      );
  // Not pumpAndSettle: the overview keeps a clock.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  // The home screen leaves a short timer behind.
  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 760) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('the overview tells of them, and not once they are off or none is left', (tester) async {
    await tester.pumpWidget(app(const HomeScreen()));
    await settle(tester);
    final row = find.byKey(const ValueKey('findings-row'));
    expect(find.descendant(of: row, matching: find.text('1 high')), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('+2')), findsOneWidget);
    capture.settings.findProblems = false;
    capture.filterChanged();
    await settle(tester);
    expect(row, findsNothing);
    capture.settings.findProblems = true;
    core.all = [for (final f in core.all) _marked(f, FindingVerdict.falsePositive)];
    await capture.refreshFindings();
    await settle(tester);
    expect(row, findsNothing);
    await leave(tester);
  });

  testWidgets('the traffic marks the requests with a finding, and its chip counts and leaves only them', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(const HomeScreen()));
    await settle(tester);
    await tester.tap(find.text(t.navTraffic).last);
    await settle(tester);
    int rows() => tester.widgetList(find.byType(FlowRow)).length;
    expect(rows(), 5);
    expect(find.descendant(of: find.byType(FlowRow), matching: find.byIcon(findingsIcon)), findsNWidgets(4));
    // As many as the chip leaves in the list.
    expect(find.widgetWithText(QuickChip, '4'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chip-findings')));
    await settle(tester);
    expect(rows(), 4);
    await tester.tap(find.widgetWithText(QuickChip, 'ALL'));
    await settle(tester);
    expect(rows(), 5);
    await leave(tester);
  });

  testWidgets('a chip that is on is filled with its colour', (tester) async {
    for (final on in [false, true]) {
      await tester.pumpWidget(app(Row(children: [QuickChip('GET', on: on, tone: const Tone(Color(0xFF111111), Color(0xFF60B2FF)), onTap: () {})])));
      await tester.pumpAndSettle();
      final chip = tester.widget<Material>(find.descendant(of: find.byType(QuickChip), matching: find.byType(Material)));
      expect(chip.color == const Color(0xFF60B2FF), on);
      expect(tester.getSemantics(find.text('GET')).flagsCollection.isSelected.toBoolOrNull() ?? false, on);
    }
  });

  testWidgets('the list by level', (tester) async {
    await tester.pumpWidget(app(const FindingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Secret Stripe key in a response'), findsOneWidget);
    expect(find.text('to check'), findsOneWidget);
    expect(find.text('×2'), findsOneWidget);
    await tester.tap(find.text('LOW 1'));
    await tester.pumpAndSettle();
    expect(find.text('Secret Stripe key in a response'), findsNothing);
    expect(find.text('The server tells its version: nginx/1.18.0'), findsOneWidget);
  });

  testWidgets('one finding: the secret is covered until asked for, a tap opens the request', (tester) async {
    await tester.pumpWidget(app(FindingScreen(finding: capture.findings.first)));
    await tester.pumpAndSettle();
    bool shown() => find.textContaining(_secret, findRichText: true).evaluate().isNotEmpty;
    expect(shown(), isFalse);
    await tester.tap(find.byKey(const ValueKey('finding-reveal')));
    await tester.pumpAndSettle();
    expect(shown(), isTrue);
    await tester.tap(find.byKey(const ValueKey('finding-requests')));
    await tester.pumpAndSettle();
    expect(find.byType(FlowRow), findsNWidgets(2));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finding-evidence')));
    await settle(tester);
    expect(find.byType(FlowDetailScreen), findsOneWidget);
  });

  testWidgets('a false one leaves the list, stays under its chip, and a second tap brings it back', (tester) async {
    await tester.pumpWidget(app(const FindingsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Access by number: orders'));
    await tester.pumpAndSettle();
    final no = find.byKey(const ValueKey('finding-falsePositive'));
    await tester.ensureVisible(no);
    await tester.tap(no);
    await tester.pumpAndSettle();
    expect(capture.openFindings.length, 2);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Access by number: orders'), findsNothing);
    await tester.tap(find.text('FALSE 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Access by number: orders'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(no);
    await tester.tap(no);
    await tester.pumpAndSettle();
    expect(capture.openFindings.length, 3);
    final yes = find.byKey(const ValueKey('finding-confirmed'));
    await tester.tap(yes);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Pill, 'Confirmed'), findsOneWidget);
    await tester.tap(find.text('CONFIRMED 1'));
    await tester.pumpAndSettle();
    expect(find.text('Access by number: orders'), findsOneWidget);
    expect(find.widgetWithText(Pill, 'Confirmed'), findsOneWidget, reason: 'only the confirmed one is left');
    expect(find.text('to check'), findsNothing);
  });

  testWidgets('the false ones go to a file, and nothing does without them', (tester) async {
    await tester.pumpWidget(app(const FindingsScreen()));
    Future<void> save() async {
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('findings-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.findingsSaveFalse));
      await tester.pumpAndSettle();
    }

    await save();
    expect(find.text(t.findingsNoFalse), findsOneWidget);
    expect(saved, isEmpty);
    core.examples = 1;
    await save();
    expect(saved.single, startsWith('httpsapsan-false-'));
  });

  test('the switch is kept, tells the core, and the filter is counted and reset', () {
    expect(AppSettings().toCore().findProblems, isTrue);
    expect(AppSettings.fromJson((AppSettings()..findProblems = false).toJson()).toCore().findProblems, isFalse);
    final f = FlowFilter()..onlyFindings = true;
    expect((f.active, f.copy().onlyFindings, f.matches(_flow(1)), f.matches(_flow(1, risk: RiskLevel.low))), (1, true, false, true));
    f.reset();
    expect(f.active, 0);
  });

  test('a covered secret keeps little of itself', () {
    expect(maskedSecret(_secret), startsWith('not-a-re'));
    expect(maskedSecret(_secret), isNot(contains('0123')));
    expect(maskedSecret('hunter22'), isNot(contains('h')));
  });

  // Every rule in every language on a small phone with text twice as large.
  for (final lang in appLanguages) {
    testWidgets('every finding fits, $lang', (tester) async {
      phone(tester);
      setLanguage(lang);
      core.all = [
        for (final (i, r) in FindingRule.values.indexed)
          _finding(i, rule: r, level: RiskLevel.values[i % 3], unproven: i.isEven, flows: [1, 2], verdict: i % 5 == 0 ? FindingVerdict.confirmed : null,
              subject: switch (r) { FindingRule.jwtLong => '365', FindingRule.personalToTracker => 'phone', _ => 'orders' }),
      ];
      await capture.refreshFindings();
      await tester.pumpWidget(app(const HomeScreen(), scale: 2));
      await settle(tester);
      await tester.pumpWidget(app(const FindingsScreen(), scale: 2));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
      for (final f in capture.findings) {
        expect(findingTitle(f.found), isNot(contains('{')));
        await tester.pumpWidget(app(FindingScreen(key: ValueKey(f.key), finding: f), scale: 2));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
        await tester.pumpAndSettle();
      }
    });
  }
}
