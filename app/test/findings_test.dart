import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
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
        FindingPlace place = FindingPlace.responseBody, String text = '"k": "$_secret"', String? secret = _secret, FindingVerdict? verdict, List<int> flows = const [1], String path = '/v1/orders/{id}'}) =>
    Finding(
      key: 'k$n', group: '${rule.name}|$subject', method: 'GET', host: 'api.example.com', path: path, verdict: verdict, flows: Int64List.fromList(flows), lastMs: n,
      found: FlowFinding(rule: rule, level: level, unproven: unproven, subject: subject, place: place, text: text, secret: secret),
    );

Finding _marked(Finding f, FindingVerdict? v) => Finding(key: f.key, group: f.group, method: f.method, host: f.host, path: f.path, found: f.found, verdict: v, flows: f.flows, lastMs: f.lastMs);

FlowSummary _flow(int id, {RiskLevel? risk, String path = '/v1/items'}) => FlowSummary(
      id: id, startedMs: DateTime.now().millisecondsSinceEpoch - 5000, protocol: 'HTTP/2', scheme: 'https', method: 'GET', host: 'api.example.com', port: 443,
      path: path, status: 200, contentType: 'application/json', requestSize: 10, responseSize: 10, durationMs: 5, state: 'done', pinned: false, risk: risk);

class _Core implements RustLibApi {
  List<Finding> all = [];
  int examples = 0;

  /// The saved ones: with the id of a copy of the request.
  List<Finding> kept = [];
  @override
  Future<List<Finding>> crateApiFindingsSaved() async => [for (final f in kept) _marked(f, all.where((a) => a.key == f.key).firstOrNull?.verdict ?? f.verdict)];
  @override
  Future<void> crateApiFindingsSave({required List<String> keys, required bool on_}) async {
    if (!on_) return kept.removeWhere((f) => keys.contains(f.key));
    for (final f in all) {
      if (!keys.contains(f.key) || kept.any((k) => k.key == f.key)) continue;
      kept.add(Finding(key: f.key, group: f.group, method: f.method, host: f.host, path: f.path, found: f.found, flows: Int64List.fromList([-1 - kept.length]), lastMs: f.lastMs));
    }
  }
  @override
  Future<List<Finding>> crateApiFindingsList() async => [...all];
  @override
  Future<void> crateApiFindingsMark({required List<String> keys, FindingVerdict? verdict}) async {
    all = [for (final f in all) keys.contains(f.key) ? _marked(f, verdict) : f];
    kept = [for (final f in kept) keys.contains(f.key) ? _marked(f, verdict) : f];
  }
  @override
  Future<String> crateApiFindingsFalseExport() async => jsonEncode({'examples': List.filled(examples, {})});
  @override
  Future<List<String>> crateApiAutoBypassedHosts() async => const [];
  @override
  Future<FlowDetail?> crateApiGetFlow({required int id}) async => id >= 0
      ? null
      : FlowDetail(
          summary: _flow(id, path: '/v1/orders/20417'), url: 'https://api.example.com/v1/orders/20417', httpVersion: 'HTTP/2', clientAddr: '', serverAddr: '',
          requestHeaders: const [], responseHeaders: const [], requestBodyTruncated: false, responseBodyTruncated: false, wsMessages: const []);
  @override
  Future<BodyView?> crateApiGetBody({required int id, required bool response, required bool decode}) async => null;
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
    core.kept = [];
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
    capture.savedFindings = const [];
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

  Finder tab(int i) => find.byType(Tab).at(i);
  List<String> tabs(WidgetTester tester) => [for (final x in tester.widgetList<Text>(find.descendant(of: find.byType(Tab), matching: find.byType(Text)))) x.semanticsLabel!];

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
    await tester.tap(find.text('Low 1'));
    await tester.pumpAndSettle();
    expect(find.text('Secret Stripe key in a response'), findsNothing);
    expect(find.text('The server tells its version: nginx/1.18.0'), findsOneWidget);
    // Several levels at once; with none on, all of them.
    await tester.tap(find.text('High 1'));
    await tester.pumpAndSettle();
    expect(find.text('Secret Stripe key in a response'), findsOneWidget);
    expect(find.text('Access by number: orders'), findsNothing);
    await tester.tap(find.text('High 1'));
    await tester.tap(find.text('Low 1'));
    await tester.pumpAndSettle();
    expect(find.text('Access by number: orders'), findsOneWidget);
    // The only one of a level goes: its chip too, and the list is not left empty.
    await tester.tap(find.text('Low 1'));
    await tester.pumpAndSettle();
    core.all = [for (final f in core.all) if (f.found.level != RiskLevel.low) f];
    await capture.refreshFindings();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('findings-low')), findsNothing);
    expect(find.text('Access by number: orders'), findsOneWidget);
    // All of one level: nothing to choose from.
    core.all = [core.all.first];
    await capture.refreshFindings();
    await tester.pumpAndSettle();
    expect(find.byType(QuickChip), findsNothing);
    expect(find.text('Secret Stripe key in a response'), findsOneWidget);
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
    await tester.tap(tab(2));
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
    // The tab stays when its last one is taken out of it.
    expect(find.text(t.findingsNoFalse), findsOneWidget);
    await tester.tap(tab(1));
    await tester.pumpAndSettle();
    expect(find.text('Access by number: orders'), findsOneWidget);
    expect(find.widgetWithText(Pill, 'Confirmed'), findsNothing, reason: 'the tab says it');
    expect(find.text('to check'), findsNothing);
  });

  testWidgets('the tabs count what they have, and the names fit or scroll', (tester) async {
    phone(tester);
    core.all = [core.all[0], _marked(core.all[1], FindingVerdict.confirmed), _marked(core.all[2], FindingVerdict.falsePositive)];
    await capture.refreshFindings();
    for (final (lang, scale) in [('en', 1.0), ('uk', 1.0), ('uk', 2.0), ('ru', 1.3), ('tr', 1.0)]) {
      setLanguage(lang);
      await tester.pumpWidget(app(FindingsScreen(key: UniqueKey()), scale: scale));
      await tester.pumpAndSettle();
      expect(tabs(tester), ['${t.findingsOpen} 1', '${t.findingsConfirmed} 1', '${t.findingsFalse} 1']);
      for (final x in tester.renderObjectList<RenderParagraph>(find.descendant(of: find.byType(Tab), matching: find.byType(RichText)))) {
        expect(x.didExceedMaxLines, isFalse, reason: '$lang $scale');
      }
    }
    // Not equal, but all three fit: they take the whole width.
    tester.view.physicalSize = const Size(560, 900) * tester.view.devicePixelRatio;
    setLanguage('uk');
    await tester.pumpWidget(app(FindingsScreen(key: UniqueKey())));
    await tester.pumpAndSettle();
    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.isScrollable, isTrue);
    expect(tester.getRect(tab(2)).right + bar.labelPadding!.horizontal / 2, inInclusiveRange(550, 560));
    setLanguage('en');
    // Only confirmed ones: the overview counts them, so they are what opens.
    core.all = [_marked(core.all[1], FindingVerdict.confirmed)];
    await capture.refreshFindings();
    await tester.pumpWidget(app(FindingsScreen(key: UniqueKey())));
    await tester.pumpAndSettle();
    expect(find.text('Access by number: orders'), findsOneWidget);
    await tester.tap(tab(0));
    await tester.pumpAndSettle();
    expect(find.text(t.findingsNoOpen), findsOneWidget);
  });

  testWidgets('one endpoint, its requests gone and saved: a mark shows and comes off', (tester) async {
    core.kept = [_finding(2, unproven: true, secret: null, text: '/v1/orders/20417', place: FindingPlace.url, flows: [-1])];
    await capture.refreshFindings();
    await tester.pumpWidget(app(FindingScreen(finding: capture.findings.firstWhere((f) => f.key == 'k2'), alone: true)));
    await tester.pumpAndSettle();
    core.all = [];
    await capture.refreshFindings();
    await tester.pumpAndSettle();
    final yes = find.byKey(const ValueKey('finding-confirmed'));
    await tester.ensureVisible(yes);
    for (final on in [true, false]) {
      await tester.tap(yes);
      await tester.pumpAndSettle();
      expect(capture.savedFindings.single.verdict, on ? FindingVerdict.confirmed : null);
      expect(find.widgetWithText(Pill, 'Confirmed'), on ? findsOneWidget : findsNothing);
    }
  });

  testWidgets('a group whose requests are gone: one marked on its own leaves the others', (tester) async {
    core.all = [for (var i = 1; i <= 2; i++) _finding(i, unproven: true, secret: null, text: '/v1/orders/20417/a$i', place: FindingPlace.url, path: '/v1/orders/{id}/a$i')];
    core.kept = [for (final f in core.all) f];
    await capture.refreshFindings();
    await tester.pumpWidget(app(FindingScreen(finding: capture.findings.first)));
    await tester.pumpAndSettle();
    core.all = [];
    await capture.refreshFindings();
    await tester.pumpAndSettle();
    expect(find.text(t.endpointsN(2)), findsOneWidget);
    await capture.markFindings([core.kept.first], FindingVerdict.confirmed);
    await tester.pumpAndSettle();
    expect(find.text(t.endpointsN(2)), findsNothing);
    expect(find.widgetWithText(Pill, 'Confirmed'), findsNothing, reason: 'the one still to check is left');
    final yes = find.byKey(const ValueKey('finding-confirmed'));
    await tester.ensureVisible(yes);
    await tester.tap(yes);
    await tester.pumpAndSettle();
    expect([for (final f in core.kept) f.verdict], [FindingVerdict.confirmed, FindingVerdict.confirmed]);
  });

  testWidgets('a saved finding is there when its requests, host and app are gone', (tester) async {
    await tester.pumpWidget(app(const HomeScreen()));
    await settle(tester);
    expect(find.text(t.findingsSaved), findsNothing);
    await tester.pumpWidget(app(const FindingsScreen()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('findings-saved')), findsNothing);
    await tester.tap(find.text('Access by number: orders'));
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('finding-save'));
    await tester.scrollUntilVisible(save, 200, scrollable: find.byType(Scrollable).last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.descendant(of: save, matching: find.text(t.findingSaved)), findsOneWidget);
    expect(find.text(t.findingSavedText), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('findings-saved')), findsOneWidget);

    // Everything is gone, also the apps to capture: the overview still leads to it.
    core.all = [];
    capture.debugSetFlows([]);
    capture.settings = AppSettings(firstRunDone: true);
    await capture.refreshFindings();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(const HomeScreen()));
    await settle(tester);
    expect(find.byKey(const ValueKey('findings-row')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('saved-findings-row')));
    await settle(tester);
    await tester.tap(find.text('Access by number: orders'));
    await settle(tester);

    // Its request opens; it is in no list to be pinned in or deleted from.
    await tester.tap(find.byKey(const ValueKey('finding-evidence')));
    await settle(tester);
    expect(find.byType(FlowDetailScreen), findsOneWidget);
    expect(find.byTooltip(t.replay), findsOneWidget);
    expect(find.byTooltip(t.pin), findsNothing);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await settle(tester);
    expect(find.text(t.copyCurl), findsOneWidget);
    expect(find.text(t.deleteRequest), findsNothing);
    await tester.tapAt(const Offset(5, 300));
    await settle(tester);
    await tester.pageBack();
    await settle(tester);

    // Deleted only once asked.
    await tester.scrollUntilVisible(save, 200, scrollable: find.byType(Scrollable).last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(save);
    await settle(tester);
    await tester.tap(find.text(t.cancel));
    await settle(tester);
    expect(core.kept, hasLength(1));
    await tester.tap(save);
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('finding-unsave-yes')));
    await settle(tester);
    expect(core.kept, isEmpty);
    expect(find.text(t.findingsSavedNone), findsOneWidget);
    await leave(tester);
  });

  testWidgets('saving a group takes its new endpoints, too', (tester) async {
    Finding at(int i) => _finding(i, unproven: true, secret: null, path: '/v1/orders/{id}/a$i', flows: [i]);
    core.all = [at(1), at(2)];
    await capture.refreshFindings();
    await tester.pumpWidget(app(const FindingsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Access by number: orders'));
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('finding-save'));
    await tester.scrollUntilVisible(save, 200, scrollable: find.byType(Scrollable).last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect([for (final f in core.kept) f.key], ['k1', 'k2']);
    // The word of it goes from over the button.
    await tester.pump(const Duration(seconds: 5));
    core.all = [at(1), at(2), at(3)];
    await capture.refreshFindings();
    await tester.pumpAndSettle();
    expect(find.descendant(of: save, matching: find.text(t.findingSave)), findsOneWidget);
    await tester.scrollUntilVisible(save, 200, scrollable: find.byType(Scrollable).last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect([for (final f in core.kept) f.key], ['k1', 'k2', 'k3']);

    // One of the saved ones deleted on its own: the others stay.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(const SavedFindingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('api.example.com · ${t.endpointsN(3)}'), findsOneWidget);
    await tester.tap(find.text('Access by number: orders'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('finding-requests')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('finding-endpoint-k2')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(save, 200, scrollable: find.byType(Scrollable).last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(save);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finding-unsave-yes')));
    await tester.pumpAndSettle();
    expect(find.text(t.endpointsN(2)), findsOneWidget);
    expect([for (final f in core.kept) f.key], ['k1', 'k3']);
  });

  testWidgets('a problem in many endpoints is one card, with a mark for all of them or for one', (tester) async {
    core.all = [
      for (var i = 1; i <= 7; i++) _finding(i, unproven: true, secret: null, text: '/v1/orders/20417/a$i', place: FindingPlace.url, path: '/v1/orders/{id}/a$i', flows: [i, i + 1]),
      _finding(8, unproven: true, secret: null, subject: 'accounts', path: '/v1/accounts/{id}'),
    ];
    await capture.refreshFindings();
    await tester.pumpWidget(app(const FindingsScreen()));
    await tester.pumpAndSettle();
    final card = find.text('Access by number: orders');
    expect(card, findsOneWidget);
    expect(tabs(tester).first, 'Open 2');
    expect(find.text('api.example.com · ${t.endpointsN(7)}'), findsOneWidget);

    await tester.tap(card);
    await tester.pumpAndSettle();
    Finder endpoint(int i) => find.byKey(ValueKey('finding-endpoint-k$i'));
    // The way back is in the header, which a pull of the page brings.
    Future<void> back() async {
      await tester.drag(find.byType(ListView).last, const Offset(0, 200));
      await tester.pumpAndSettle();
      await tester.pageBack();
    }

    Future<void> press(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    expect(endpoint(5), findsOneWidget);
    expect(endpoint(6), findsNothing);
    await press(find.byKey(const ValueKey('finding-endpoints-more')));
    expect(endpoint(7), findsOneWidget);
    // Every request once, though two of the endpoints are in it.
    expect(find.descendant(of: find.byKey(const ValueKey('finding-requests')), matching: find.text('8')), findsOneWidget);

    // One of them on its own.
    await press(endpoint(2));
    expect(find.text('/v1/orders/20417/a2'), findsOneWidget);
    final yes = find.byKey(const ValueKey('finding-confirmed')), no = find.byKey(const ValueKey('finding-falsePositive'));
    await press(yes);
    await back();
    await tester.pumpAndSettle();
    expect(endpoint(2), findsNothing);
    expect(find.text(t.endpointsN(6)), findsOneWidget);

    // The rest at once; the confirmed one keeps its mark, and a second tap takes the mark off.
    await press(no);
    FindingVerdict? verdict(int i) => capture.findings.singleWhere((f) => f.key == 'k$i').verdict;
    expect([for (var i = 1; i <= 8; i++) verdict(i)], [
      for (var i = 1; i <= 8; i++) i == 8 ? null : i == 2 ? FindingVerdict.confirmed : FindingVerdict.falsePositive,
    ]);
    expect(find.text(t.endpointsN(6)), findsOneWidget);
    await press(no);
    expect(capture.findings.where((f) => f.verdict == FindingVerdict.falsePositive), isEmpty);
    await back();
    await tester.pumpAndSettle();
    expect(tabs(tester), ['Open 2', 'Confirmed 1', 'False 0'], reason: 'the confirmed one is on its own, apart from those still to check');
    expect(card, findsOneWidget);

    // Marked on the web page while it is open: it follows.
    await tester.tap(find.text('api.example.com · ${t.endpointsN(6)}'));
    await tester.pumpAndSettle();
    core.all = [for (final f in core.all) f.verdict == null ? _marked(f, FindingVerdict.falsePositive) : f];
    await capture.refreshFindings();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
    await tester.pumpAndSettle();
    final said = find.ancestor(of: no, matching: find.byType(Semantics)).first;
    expect(tester.widget<Semantics>(said).properties.selected, isTrue);
    await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.text(t.endpointsN(6)), findsOneWidget);
  });

  testWidgets('with every one marked false the list says so, and the rules screen still opens them', (tester) async {
    core.all = [for (final f in core.all) _marked(f, FindingVerdict.falsePositive)];
    await capture.refreshFindings();
    await tester.pumpWidget(app(const FindingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text(t.findingsNoOpen), findsOneWidget);
    await tester.pumpWidget(app(const FindingsScreen(key: ValueKey('false'), onlyFalse: true)));
    await tester.pumpAndSettle();
    expect(find.text('Access by number: orders'), findsOneWidget);
    expect(find.text(t.findingsNoOpen), findsNothing);
  });

  testWidgets("a rule of the user's with no words of its own leaves no empty parts", (tester) async {
    Finding own(String why) => Finding(
      key: 'own', group: 'own', method: 'GET', host: 'api.example.com', path: '/', flows: Int64List.fromList([1]), lastMs: 1,
      found: FlowFinding(rule: FindingRule.custom, level: RiskLevel.low, unproven: true, subject: 'r1', place: FindingPlace.url, text: 'x',
          custom: CustomFinding(title: 'Mine', why: why, fix: '')),
    );
    await tester.pumpWidget(app(FindingScreen(finding: own(''))));
    await tester.pumpAndSettle();
    expect(find.text('Mine'), findsOneWidget);
    expect(find.text(t.findingWhy), findsNothing);
    expect(find.text(t.findingFix), findsNothing);
    await tester.pumpWidget(app(FindingScreen(key: const ValueKey('why'), finding: own('Because'))));
    await tester.pumpAndSettle();
    expect(find.text(t.findingWhy), findsOneWidget);
    expect(find.text(t.findingFix), findsNothing);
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
      core.all.add(_finding(99, subject: 'orders', rule: FindingRule.objectId, path: '/v1/orders/{id}/a-rather-long-name/of-something', verdict: core.all.firstWhere((f) => f.found.rule == FindingRule.objectId).verdict));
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
