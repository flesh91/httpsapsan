import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show Int64List;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/collections.dart';
import 'package:netsieve/host.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/root.dart';
import 'package:netsieve/screens/apps.dart';
import 'package:netsieve/screens/certificate.dart';
import 'package:netsieve/screens/collections.dart';
import 'package:netsieve/screens/compose.dart';
import 'package:netsieve/screens/flow_detail.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/screens/intercept.dart';
import 'package:netsieve/screens/mocks.dart';
import 'package:netsieve/mock.dart';
import 'package:netsieve/screens/settings.dart';
import 'package:netsieve/screens/steps.dart';
import 'package:netsieve/screens/steps_report.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/steps.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/held.dart';
import 'package:netsieve/widgets/hiding_scaffold.dart';

/// The translated interface on a small phone with large text: the key screens in every language
/// besides English and Ukrainian (home_test.dart and flow_header_test.dart cover those two), on
/// 360 dp with text at 200%, without the core and the Android host.

/// The languages checked here: all the translations (German, Portuguese, French and Russian run
/// the longest).
/// `--dart-define=L10N_LANGS=en,uk` runs other ones instead.
final _langs = const String.fromEnvironment('L10N_LANGS').isEmpty
    ? const ['de', 'pt-BR', 'fr', 'ru', 'es', 'pl', 'tr', 'id']
    : const String.fromEnvironment('L10N_LANGS').split(',');

const _size = Size(360, 760);

const _app = AppInfo(uid: 10123, package: 'com.example.shop', label: 'Shop');
const _longApp = AppInfo(
    uid: 10300, package: 'org.example.a.very.long.package.name.that.goes.on', label: 'An app with a very long name indeed');

FlowSummary _flow(
  int id, {
  String method = 'GET',
  String host = 'api.example.com',
  String path = '/v1/items',
  int? status = 200,
  String protocol = 'HTTP/2',
  String state = 'done',
  String? error,
  int ageMs = 5000,
  AppInfo app = _app,
}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return FlowSummary(
    id: id,
    startedMs: now - ageMs,
    protocol: protocol,
    scheme: 'https',
    method: method,
    host: host,
    port: 443,
    path: path,
    status: status,
    contentType: 'application/json',
    requestSize: 1000,
    responseSize: 4096,
    durationMs: 120,
    state: state,
    error: error,
    app: app,
    pinned: id.isEven,
  );
}

/// Requests of every kind the lists show: statuses, an error, a refused certificate, tunnels.
List<FlowSummary> _flows() => [
      _flow(1, path: '/v1/items'),
      _flow(2, method: 'POST', path: '/v1/cart', status: 201),
      _flow(3, method: '', host: 'pinned.example.net', path: '', status: null, protocol: 'TLS tunnel', ageMs: 120 * 1000),
      _flow(4, host: 'cdn.example.org', status: 404, app: _longApp),
      _flow(5, host: 'api.example.com', status: null, state: 'error', error: 'stream reset'),
      _flow(6, method: '', host: 'secure.example.com', path: '', status: null, protocol: 'TLS tunnel', state: 'error',
          error: 'The app rejected the HttpSapsan certificate although it is in the system store (unknown ca)'),
      _flow(7, method: '', host: '10.0.0.5', path: '', status: null, protocol: 'TCP'),
      for (var i = 10; i < 1500; i++) _flow(i, path: '/v1/items/$i', status: i % 7 == 0 ? 500 : 200),
    ];

/// The core, for the screens that ask it directly (Settings, Certificate): next to nothing.
class _Core implements RustLibApi {
  @override
  Future<List<String>> crateApiAutoBypassedHosts() async => const ['a-very-long-host-name.of-some-service.example.com'];
  @override
  Future<bool> crateApiNoteCaTrust({required String state}) async => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

Widget _app2(Widget home, {Brightness brightness = Brightness.light}) => MaterialApp(
      theme: appTheme(brightness),
      locale: t.locale,
      home: home,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
    );

void _phone(WidgetTester tester) {
  tester.view.physicalSize = _size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Prints where a layout error comes from: the test only sees its message.
  final report = FlutterError.onError;
  FlutterError.onError = (details) {
    if (const bool.fromEnvironment('L10N_VERBOSE')) debugPrint(details.toString());
    report?.call(details);
  };
  addTearDown(() => FlutterError.onError = report);
}

/// Scrolls every vertical list on screen to its end, a step at a time, so each item is built.
Future<void> _scrollAll(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    final lists = tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .where((s) => s.position.axis == Axis.vertical && s.position.pixels < s.position.maxScrollExtent)
        .toList();
    if (lists.isEmpty) break;
    for (final s in lists) {
      s.position.jumpTo((s.position.pixels + 300).clamp(0, s.position.maxScrollExtent));
    }
    await tester.pump();
    expect(tester.takeException(), isNull);
  }
}

/// Pulls the page down by hand: its header, left at the end of the page, comes back.
Future<void> _pull(WidgetTester tester) async {
  await tester.dragFrom(const Offset(180, 380), const Offset(0, 160));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> _slide(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 300));
}

FlowDetail _detail({String? error, String state = 'done', int? status = 200}) => FlowDetail(
      summary: FlowSummary(
        id: 1,
        startedMs: DateTime(2026, 12, 21, 10, 15, 30).millisecondsSinceEpoch,
        protocol: 'HTTP/2',
        scheme: 'https',
        method: 'POST',
        host: 'api.example.com',
        port: 443,
        path: '/v1/items?page=2',
        status: status,
        contentType: 'application/json; charset=utf-8',
        requestSize: 1234,
        responseSize: 1234567,
        durationMs: 321,
        state: state,
        error: error,
        app: _longApp,
        pinned: false,
      ),
      url: 'https://api.example.com/v1/items?page=2',
      httpVersion: 'HTTP/2',
      clientAddr: '10.0.0.2:51234',
      serverAddr: '93.184.216.34:443',
      tlsSni: 'api.example.com',
      tlsAlpn: 'h2',
      requestHeaders: const [],
      responseHeaders: const [],
      requestBodyTruncated: false,
      responseBodyTruncated: false,
      responseReason: 'OK',
      wsMessages: const [],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _Core());

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async => call.method == 'listApps' ? <Object>[] : null,
    );
    capture.settings.firstRunDone = true;
    capture.settings.onlyApps = [];
    capture.settings.captureWholePhone = false;
    capture.settings.decryptTls = true;
    capture.debugSaveSettings = () async {};
    capture.ca = CaInfo(pem: '', der: Uint8List(0), commonName: 'HttpSapsan CA', subjectHash: 'abcd1234');
    capture.root = RootState.granted;
    capture.running = false;
    capture.debugSetFlows([]);
    debugResetHomeTab();
  });

  tearDown(() => setLanguage('en'));

  test('every language of the picker has its texts and a name', () {
    expect(appLanguages, ['en', 'uk', 'es', 'pt-BR', 'de', 'fr', 'tr', 'id', 'pl', 'ru']);
    for (final l in appLanguages) {
      final tl = T.of(l);
      expect(tl.lang, l);
      expect(languageNames[l], isNotNull);
      expect(tl.start, isNotEmpty);
    }
    // Plurals by the language's rules.
    expect(T.of('ru').requestsN(1), contains('1 '));
    expect(T.of('ru').requestsN(3), isNot(T.of('ru').requestsN(5)));
    expect(T.of('pl').requestsN(2), isNot(T.of('pl').requestsN(5)));
    expect(T.of('de').requestsN(1), isNot(T.of('de').requestsN(2)));
  });

  for (final lang in _langs) {
    for (final whole in [false, true]) {
      testWidgets('360 dp, text at 200%, $lang${whole ? ', whole phone' : ''}: the sections do not overflow', (tester) async {
        setLanguage(lang);
        expect(t.lang, lang);
        if (whole) {
          capture.settings.captureWholePhone = true;
        } else {
          capture.settings.onlyApps = ['com.example.shop', 'org.example.a.very.long.package.name.that.goes.on'];
        }
        capture.running = true;
        capture.runningSince = DateTime.now();
        capture.debugSetFlows(_flows());
        Host.listApps(refresh: true);
        _phone(tester);
        await tester.pumpWidget(_app2(const HomeScreen()));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _scrollAll(tester);
        for (final tab in ['traffic', 'hosts', 'analytics']) {
          await tester.tap(find.byKey(ValueKey('nav-$tab')));
          await _slide(tester);
          expect(tester.takeException(), isNull, reason: tab);
          await _scrollAll(tester);
        }
        capture.running = false;
        await _unmount(tester);
      });
    }

    for (final scope in ['none', 'apps', 'whole']) {
      testWidgets('360 dp, text at 200%, $lang, before Start, scope $scope: the overview does not overflow', (tester) async {
        setLanguage(lang);
        if (scope == 'apps') {
          capture.settings.onlyApps = ['com.example.shop', 'org.example.a.very.long.package.name.that.goes.on', 'c.three', 'd.four'];
        }
        capture.settings.captureWholePhone = scope == 'whole';
        Host.listApps(refresh: true);
        _phone(tester);
        await tester.pumpWidget(_app2(const HomeScreen()));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _scrollAll(tester);
        await _unmount(tester);
      });
    }

    testWidgets('360 dp, text at 200%, $lang: the filter sheets, the delete question and the more menu do not overflow',
        (tester) async {
      setLanguage(lang);
      capture.settings.onlyApps = ['com.example.shop'];
      capture.debugSetFlows(_flows());
      capture.hostFilter.status.add('2xx');
      addTearDown(capture.hostFilter.status.clear);
      Host.listApps(refresh: true);
      _phone(tester);
      await tester.pumpWidget(_app2(const HomeScreen()));
      await tester.pump();
      Future<void> settle() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull);
      }

      // Traffic: its filter sheet.
      await tester.tap(find.byKey(const ValueKey('nav-traffic')));
      await _slide(tester);
      await tester.tap(find.byTooltip(t.filters).first);
      await settle();
      await _scrollAll(tester);
      await tester.tapAt(const Offset(180, 20));
      await settle();
      // Hosts: the filter sheet and the delete question.
      await tester.tap(find.byKey(const ValueKey('nav-hosts')));
      await _slide(tester);
      await tester.tap(find.byKey(const ValueKey('hosts-filter')));
      await settle();
      await _scrollAll(tester);
      await tester.tap(find.text(t.apply));
      await settle();
      await _pull(tester);
      await tester.tap(find.byKey(const ValueKey('hosts-delete')));
      await settle();
      expect(find.text(t.deleteShownHostsTitle), findsOneWidget);
      await tester.tap(find.text(t.cancel));
      await settle();
      // Analytics: its filter sheet; then the more menu.
      await tester.tap(find.byKey(const ValueKey('nav-analytics')));
      await _slide(tester);
      await tester.tap(find.byKey(const ValueKey('analytics-filter')));
      await settle();
      await _scrollAll(tester);
      await tester.tapAt(const Offset(180, 20));
      await settle();
      await _pull(tester);
      await tester.tap(find.byType(MoreMenu).last);
      await settle();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      // A new request, and the dialog that takes a curl command, with its longest error.
      await tester.tap(find.text(t.newRequest));
      await settle();
      await tester.tap(find.byKey(const ValueKey('compose-import-curl')));
      await settle();
      await tester.enterText(find.byKey(const ValueKey('curl-text')), "curl 'https://api.example.com");
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('curl-import')));
      await tester.tap(find.byKey(const ValueKey('curl-import')));
      await settle();
      expect(find.text(t.curlUnclosedQuote), findsOneWidget);
      await tester.ensureVisible(find.text(t.cancel));
      await tester.tap(find.text(t.cancel));
      await settle();
      await _scrollAll(tester);
      await _unmount(tester);
    });

    testWidgets('360 dp, text at 200%, $lang: the app picker and the scope screen do not overflow', (tester) async {
      setLanguage(lang);
      capture.settings.captureWholePhone = true;
      Host.listApps(refresh: true);
      _phone(tester);
      await tester.pumpWidget(_app2(const AppsScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(_app2(const ScopeAppsScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _unmount(tester);
    });

    testWidgets('360 dp, text at 200%, $lang: intercept and its rule editor do not overflow', (tester) async {
      setLanguage(lang);
      capture.settings.onlyApps = ['com.example.shop', 'org.example.a.very.long.package.name.that.goes.on'];
      capture.settings.interceptRules = [
        const InterceptRule(
          id: 1,
          enabled: true,
          action: RuleAction.hold,
          apps: ['org.example.a.very.long.package.name.that.goes.on'],
          hosts: ['api.example.com', '*.payments.example.com'],
          path: PathMatch(kind: PathMatchKind.glob, pattern: '/v1/accounts/*/transfers'),
          methods: ['POST', 'PATCH'],
          httpsOnly: true,
        ),
      ];
      capture.running = true;
      capture.interceptOn = true;
      capture.heldCount = 2;
      addTearDown(() {
        capture.running = false;
        capture.interceptOn = false;
        capture.heldCount = 0;
        capture.settings.interceptRules = [];
      });
      _phone(tester);
      await tester.pumpWidget(_app2(const InterceptScreen()));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await _scrollAll(tester);
      for (final rule in [null, capture.settings.interceptRules.single]) {
        await tester.pumpWidget(_app2(InterceptRuleScreen(rule: rule)));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _scrollAll(tester);
      }
      // The overview's capture card with its intercept line.
      capture.runningSince = DateTime.now();
      await tester.pumpWidget(_app2(const HomeScreen()));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await _unmount(tester);
    });

    testWidgets('360 dp, text at 200%, $lang: mocks, the rule editor for each action and the trace do not overflow', (tester) async {
      setLanguage(lang);
      capture.settings.onlyApps = ['com.example.shop'];
      MockRule rule(int id, MockAction action, MockBody body, {String name = ''}) => MockRule(
            id: id,
            enabled: id != 3,
            name: name,
            apps: const ['org.example.a.very.long.package.name.that.goes.on'],
            hosts: const ['api.example.com', '*.payments.example.com'],
            path: const PathMatch(kind: PathMatchKind.glob, pattern: '/v1/accounts/*/transfers'),
            methods: const ['POST', 'PATCH'],
            httpsOnly: true,
            query: const QueryMatch(name: 'account_id', value: '*'),
            action: action,
            status: action == MockAction.rewriteRequest ? null : 503,
            headers: const [Header(name: 'content-type', value: 'application/json; charset=utf-8')],
            headerOps: const [MockOp(kind: MockOpKind.remove, name: 'strict-transport-security', value: '')],
            method: action == MockAction.rewriteRequest ? 'PUT' : null,
            newPath: action == MockAction.rewriteRequest ? '/v2/accounts/transfers' : null,
            queryOps: const [MockOp(kind: MockOpKind.add, name: 'debug', value: 'true')],
            body: body,
            delayMs: 2500,
            hits: id * 1234,
            shadowedBy: id == 2 ? 1 : null,
            lastHitMs: DateTime(2026, 12, 22, 10, 15, 30).millisecondsSinceEpoch,
          );
      final rules = [
        rule(1, MockAction.mock,
            MockBody(kind: MockBodyKind.file, inline: Uint8List(0), file: const MockFileRef(id: 'abcdefgh12', name: 'a-very-long-response-file-name.json', mime: 'application/json', size: 52428800), replacements: const []),
            name: 'A rule with a fairly long name for the list'),
        rule(2, MockAction.rewriteResponse,
            MockBody(kind: MockBodyKind.findReplace, inline: Uint8List(0), replacements: const [MockReplace(find: r'"price":\d+', replace: '"price":0', regex: true, ignoreCase: true)])),
        rule(3, MockAction.rewriteRequest, MockBody(kind: MockBodyKind.inline, inline: Uint8List.fromList(utf8.encode('{"amount": 1}')), replacements: const [])),
      ];
      capture.mocks = MockSettings(enabled: false, rules: rules);
      capture.mocksActive = true;
      addTearDown(() {
        capture.mocks = MockSettings(enabled: true, rules: const []);
        capture.mocksActive = false;
      });
      _phone(tester);
      await tester.pumpWidget(_app2(const MocksScreen()));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await _scrollAll(tester);
      // With the switch on the second rule says that the first takes its requests.
      capture.mocks = MockSettings(enabled: true, rules: rules);
      await tester.pumpWidget(_app2(MocksScreen(key: UniqueKey())));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await _scrollAll(tester);
      for (final r in [null, ...rules]) {
        await tester.pumpWidget(_app2(MockRuleScreen(key: UniqueKey(), rule: r)));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _scrollAll(tester);
      }
      const mark = MockMark(requestRule: 3, mockRule: 1, responseRule: 2);
      final trace = MockTrace(
        mark: mark,
        originalRequest: HeldRequest(method: 'POST', url: 'https://api.example.com/v1/accounts/1/transfers', headers: const [], body: Uint8List(0)),
        requestBodyChanged: true,
        originalStatus: 200,
        originalResponseHeaders: const [Header(name: 'content-type', value: 'application/json')],
        responseBodyChanged: true,
        delayMs: 2500,
        skipped: const [MockSkip(ruleId: 7, reason: 'streaming')],
      );
      await tester.pumpWidget(_app2(Scaffold(
        body: ListView(children: [MockTraceSection(trace: trace, response: false), MockTraceSection(trace: trace, response: true)]),
      )));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await _scrollAll(tester);
      await _unmount(tester);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('360 dp, text at 200%, $lang: the collections, their questions and the choice of one do not overflow', (tester) async {
      setLanguage(lang);
      addTearDown(collections.debugReset);
      _phone(tester);
      Future<void> settle() async {
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 200));
          expect(tester.takeException(), isNull);
        }
      }

      Future<void> open(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f);
        await settle();
      }

      collections.list = const [];
      await tester.pumpWidget(_app2(const CollectionsScreen()));
      await settle();
      await _scrollAll(tester);
      const long = 'A collection with a fairly long name of the payments service';
      const url = '{{base}}/v1/accounts/:account_id/transfers?with=details&page=1';
      collections.list = const [
        CollectionInfo(id: 'c', name: long, count: 1234, updatedMs: 0, nodes: [
          CollectionNode(id: 'f', name: 'a-very-long-host-name.of-some-service.example.com', folder: true, method: '', url: ''),
          CollectionNode(id: 'g', parent: 'f', name: 'Accounts', folder: true, method: '', url: ''),
          CollectionNode(id: 'r', parent: 'g', name: 'Transfers of an account with all their details', folder: false, method: 'OPTIONS', url: url),
        ]),
        CollectionInfo(id: 'e', name: 'Empty', count: 0, updatedMs: 0, nodes: []),
      ];
      await tester.pumpWidget(_app2(CollectionsScreen(key: UniqueKey())));
      await settle();
      await _scrollAll(tester);
      await open(find.byKey(const ValueKey('collection-menu-c')));
      await open(find.text(t.delete));
      expect(find.text(t.collDeleteText(1234)), findsOneWidget);
      await open(find.text(t.cancel));
      await open(find.byKey(const ValueKey('collections-new')));
      await open(find.text(t.cancel));
      await tester.pumpWidget(_app2(const CollectionScreen(id: 'e')));
      await settle();
      await tester.pumpWidget(_app2(CollectionScreen(key: UniqueKey(), id: 'c')));
      await settle();
      for (final id in ['f', 'g']) {
        await open(find.byKey(ValueKey('collection-folder-$id')));
      }
      await tester.longPress(find.byKey(const ValueKey('collection-request-r')));
      await settle();
      await open(find.byKey(const ValueKey('collection-item-delete')));
      expect(find.text(t.collDeleteRequestText), findsOneWidget);
      await open(find.text(t.cancel));
      // The editor of a request of a collection, then the choice of a collection for one that is in none.
      final request = ComposeRequest(method: 'OPTIONS', url: url, headers: const [], body: Uint8List(0), http1Only: false);
      final kept = CollectionRequest(
        method: 'OPTIONS',
        url: url,
        headers: const [CollectionHeader(name: 'X-Switched-Off', value: 'value', disabled: true)],
        queryOff: const [Header(name: 'off', value: '1')],
        body: Uint8List(0),
        http1Only: false,
        files: true,
      );
      await tester.pumpWidget(_app2(ComposeScreen.saved(key: UniqueKey(), saved: kept, place: (collection: 'c', item: 'r', name: long, autoName: false))));
      await settle();
      await tester.pumpWidget(_app2(ComposeScreen(key: UniqueKey(), initial: request)));
      await settle();
      await open(find.byKey(const ValueKey('compose-save')));
      expect(find.byKey(const ValueKey('collection-chooser')), findsOneWidget);
      await _scrollAll(tester);
      await _unmount(tester);
    });

    testWidgets('360 dp, text at 200%, $lang: held requests, their decision bars and the held composer do not overflow', (tester) async {
      setLanguage(lang);
      _phone(tester);
      final now = DateTime.now().millisecondsSinceEpoch;
      HeldItem heldN(int hid) => HeldItem(
        hid: hid,
        flowId: hid,
        method: 'DELETE',
        url: 'https://api.example.com/v1/accounts/1234567890/transfers/scheduled?include=all',
        host: 'api.payments.example.com',
        app: _longApp,
        createdMs: now,
        deadlineMs: now + 120000,
        autoAction: AutoAction.abort,
        bodySize: 0,
        protocol: 'HTTP/2',
      );
      final item = heldN(1);
      capture.interceptState = InterceptState(
        enabled: true,
        generation: 1,
        serverNowMs: now,
        held: [item, heldN(2)],
        observed: true,
        phoneObserving: true,
        webObserving: false,
      );
      addTearDown(() => capture.interceptState = null);
      void noop() {}
      await tester.pumpWidget(_app2(Scaffold(
        body: SingleChildScrollView(child: HeldSection()),
        bottomNavigationBar: HoldDecisionBar(
          deadlineMs: now + 120000,
          totalMs: 120000,
          autoAction: AutoAction.abort,
          busy: false,
          onForward: noop,
          onEdit: noop,
          onDrop: noop,
          onAbort: noop,
          onExtend: noop,
          onSkipHost: noop,
          onSkipPath: noop,
          onCopy: noop,
        ),
      )));
      await tester.pump();
      expect(tester.takeException(), isNull);
      // The menu, open.
      await tester.tap(find.byKey(const ValueKey('hold-menu')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final outcome in [HoldOutcome.clientGone, HoldOutcome.autoSynthetic]) {
        await tester.pumpWidget(_app2(Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar:
              HoldResolvedBar(outcome: outcome, status: 502, by: DecidedBy.web, onSendAnyway: noop, onCopy: noop),
        )));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(_app2(ComposeScreen.held(
        held: HeldDetail(
          hid: 1,
          flowId: 1,
          method: 'POST',
          url: item.url,
          headers: const [Header(name: 'content-type', value: 'application/json')],
          body: Uint8List.fromList('{"amount":100}'.codeUnits),
          httpVersion: 'HTTP/2',
          websocket: false,
          createdMs: now,
          deadlineMs: now + 120000,
          serverNowMs: now,
          autoAction: AutoAction.forward,
        ),
      )));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await _unmount(tester);
    });

    testWidgets('360 dp, text at 200%, $lang: the steps, their card and what is said of the pictures do not overflow', (tester) async {
      setLanguage(lang);
      _phone(tester);
      addTearDown(() => steps.debugSet(const []));
      capture.debugSetFlows([for (var i = 1; i <= 8; i++) _flow(i, app: i.isEven ? _app : _longApp, path: '/v1/a/long/path/of/a/request/$i')]);
      // Upright, and turned on its side.
      StepPicture picture(PictureState state, {bool wide = false}) =>
          StepPicture(state: state, width: wide ? 1280 : 576, height: wide ? 576 : 1280);
      steps.debugSet([
        for (final (i, state) in PictureState.values.indexed)
          StepInfo(
            id: i,
            startedMs: 1000 * i,
            flows: Int64List.fromList(i.isEven ? [1, 2, 3, 4, 5, 6] : [1]),
            background: Int64List.fromList([7, 8]),
            before: picture(state, wide: i.isOdd),
            after: picture(PictureState.values[(i + 1) % PictureState.values.length], wide: i.isOdd),
          ),
      ]);
      final ids = {for (final s in steps.list) s.id};
      for (final screen in [
        const StepsScreen(),
        Scaffold(body: ListView(children: const [FilmCardRow(), StepsCard(), FlowStep(id: 1)])),
        StepsReportScreen(ids: ids),
        PaintScreen(picture: const StepImage(1, after: false), size: const Size(576, 1280), covers: const [Rect.fromLTRB(0, 0, 1, 0.1)]),
      ]) {
        await tester.pumpWidget(_app2(screen));
        await tester.pump();
        expect(tester.takeException(), isNull);
        if (screen is! PaintScreen) await _scrollAll(tester);
        expect(tester.takeException(), isNull);
        await _unmount(tester);
      }
      // Some of them picked, and the question before they are deleted.
      await tester.pumpWidget(_app2(const StepsScreen()));
      await tester.pump();
      await tester.tap(find.byTooltip(t.choose));
      await tester.pump();
      await tester.tap(find.byTooltip(t.stepsSelectAll));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip(t.delete));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(t.stepsDeleteTitle(ids.length)), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _unmount(tester);
      for (final sdk in [33, 36]) {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (call) async => call.method == 'sdkInt' ? sdk : null);
        await tester.pumpWidget(_app2(const Scaffold(body: FilmCardRow())));
        await tester.tap(find.byKey(const ValueKey('film-card-switch')));
        // The picture on its way turns without end.
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(sdk == 33 ? t.filmWhole : t.filmOneApp), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _scrollAll(tester);
        await _unmount(tester);
      }
    });

    testWidgets('360 dp, text at 200%, $lang: Settings does not overflow', (tester) async {
      setLanguage(lang);
      _phone(tester);
      await tester.pumpWidget(_app2(const SettingsScreen()));
      await tester.pump();
      expect(tester.takeException(), isNull);
      // The language menu, open: every language under its own name.
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final l in appLanguages) {
        expect(find.text(languageNames[l]!), findsWidgets);
      }
      await tester.tap(find.text(t.languageSystem).last);
      await tester.pumpAndSettle();
      // And the theme's.
      await tester.tap(find.byType(PopupMenuButton<String>).last);
      await tester.pumpAndSettle();
      expect(find.text(t.themeName('warm')), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(t.themeName('system')).last);
      await tester.pumpAndSettle();
      await _scrollAll(tester);
      await _unmount(tester);
    });

    testWidgets('360 dp, text at 200%, $lang: the settings behind Settings do not overflow', (tester) async {
      setLanguage(lang);
      capture.root = RootState.granted;
      capture.settings.upstreamInsecure = true;
      addTearDown(() {
        capture.root = RootState.absent;
        capture.settings.upstreamInsecure = false;
      });
      _phone(tester);
      for (final screen in const [SettingsScreen(), AdvancedSettingsScreen(), UndecryptedHostsScreen()]) {
        await tester.pumpWidget(_app2(screen));
        await tester.pump();
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _scrollAll(tester);
        expect(tester.takeException(), isNull, reason: '$screen');
        await _unmount(tester);
      }
    });

    for (final granted in [true, false]) {
      testWidgets('360 dp, text at 200%, $lang, root ${granted ? 'granted' : 'missing'}: the certificate does not overflow',
          (tester) async {
        setLanguage(lang);
        capture.root = granted ? RootState.granted : RootState.present;
        _phone(tester);
        await tester.pumpWidget(_app2(const CertificateScreen()));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _scrollAll(tester);
        await _unmount(tester);
      });
    }

    testWidgets('360 dp, text at 200%, $lang: the request detail header does not overflow', (tester) async {
      setLanguage(lang);
      _phone(tester);
      for (final d in [
        _detail(),
        _detail(state: 'error', status: null, error: 'The app rejected the HttpSapsan certificate (unknown ca)'),
      ]) {
        await tester.pumpWidget(_app2(DefaultTabController(
          length: 2,
          initialIndex: 1,
          child: HidingScaffold(
            appBar: AppBar(title: const Text('api.example.com')),
            below: [FlowDetailHead(detail: d, tabs: [Tab(text: t.request), Tab(text: t.response)])],
            body: (context) => const TabBarView(children: [SizedBox.expand(), SizedBox.expand()]),
          ),
        )));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      await _unmount(tester);
    });
  }
}
