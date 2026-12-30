import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show AnyhowException, Int64List, PlatformInt64;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/flow_actions.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/mock.dart';
import 'package:netsieve/screens/flow_detail.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/screens/intercept.dart';
import 'package:netsieve/screens/mocks.dart';
import 'package:netsieve/src/rust/api.dart' show FlowBatch;
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';

/// Mocks and rewrites on the phone: the rules screen (the switch, the list, reorder, export and
/// import), the rule editor for each action, a body file, a mock made from a captured response,
/// the tags and the trace of a changed request, the header mark. The core is a fake that keeps
/// the rules it is given, as the real one does (ids for new rules, files of deleted rules gone).

const _app = AppInfo(uid: 10123, package: 'com.bank.app', label: 'Bank');

class _Core implements RustLibApi {
  MockSettings settings = MockSettings(enabled: true, rules: const []);
  final sets = <MockSettings>[];
  final validated = <MockRule>[];
  String? validation;
  Object? setError;
  final flows = <int, FlowDetail>{};
  MockRule? draft;
  Object? draftError;
  List<String> bypass = const [];
  final adopted = <(String, String, String?)>[];
  final imports = <(String, bool)>[];
  MockImportResult importResult = MockImportResult(added: 2, missingFiles: Uint32List(0));
  String export = '{"version":1,"rules":[]}';
  final resets = <int?>[];

  @override
  Future<MockSettings> crateApiMockGetSettings() async => settings;

  @override
  Future<MockSettings> crateApiMockSetSettings({required MockSettings settings}) async {
    if (setError != null) throw setError!;
    sets.add(settings);
    revision += BigInt.one;
    var next = settings.rules.fold(0, (m, r) => r.id > m ? r.id : m) + 1;
    final kept = [for (final r in settings.rules) r.id == 0 ? copyMockRule(r, id: next++) : r];
    return this.settings = MockSettings(enabled: settings.enabled, rules: kept);
  }

  @override
  Future<String?> crateApiMockValidateRule({required MockRule rule}) async {
    validated.add(rule);
    return validation;
  }

  @override
  bool crateApiMockActive() => mocksActiveIn(settings);

  /// Goes up with every change, as the core's does.
  BigInt revision = BigInt.one;

  @override
  BigInt crateApiMockRevision() => revision;

  @override
  Future<MockRule> crateApiMockRuleFromFlow({required PlatformInt64 flowId}) async {
    if (draftError != null) throw draftError!;
    return draft!;
  }

  @override
  Future<List<String>> crateApiMockBypassConflicts({required List<String> hosts}) async =>
      [for (final b in bypass) if (hosts.isNotEmpty) b];

  @override
  Future<MockFileRef> crateApiMockAdoptFile({required String path, required String name, String? mime}) async {
    adopted.add((path, name, mime));
    return MockFileRef(id: 'f1234567', name: name, mime: mime, size: 3 * 1024 * 1024);
  }

  @override
  Future<MockImportResult> crateApiMockImport({required String json, required bool replace}) async {
    imports.add((json, replace));
    return importResult;
  }

  @override
  Future<String> crateApiMockExport() async => export;

  @override
  Future<void> crateApiMockResetHits({int? id}) async => resets.add(id);

  @override
  Future<FlowDetail?> crateApiGetFlow({required PlatformInt64 id}) async => flows[id.toInt()];

  @override
  Future<BodyView?> crateApiGetBody({required PlatformInt64 id, required bool response, required bool decode}) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

final _core = _Core();

Widget _wrap(Widget home) => MaterialApp(theme: appTheme(Brightness.light), home: home);

MockRule _rule(
  int id, {
  MockAction action = MockAction.mock,
  String name = '',
  List<String> hosts = const ['api.bank.com'],
  bool enabled = true,
  int? status = 200,
  MockBody? body,
  int hits = 0,
  List<MockOp> headerOps = const [],
  int? shadowedBy,
}) =>
    MockRule(
      id: id,
      enabled: enabled,
      name: name,
      apps: const [],
      hosts: hosts,
      path: const PathMatch(kind: PathMatchKind.glob, pattern: '/v1/balance'),
      methods: const ['GET'],
      httpsOnly: false,
      action: action,
      status: status,
      headers: const [Header(name: 'content-type', value: 'application/json')],
      headerOps: headerOps,
      queryOps: const [],
      body: body ?? MockBody(kind: MockBodyKind.inline, inline: Uint8List.fromList(utf8.encode('{"balance":1}')), replacements: const []),
      delayMs: 0,
      hits: hits,
      lastHitMs: hits > 0 ? DateTime(2026, 12, 22, 10, 15, 30).millisecondsSinceEpoch : null,
      shadowedBy: shadowedBy,
    );

MockBody _fileBody({String mime = 'application/json'}) => MockBody(
      kind: MockBodyKind.file,
      inline: Uint8List(0),
      file: MockFileRef(id: 'abcdefgh12', name: 'big.json', mime: mime, size: 3 * 1024 * 1024),
      replacements: const [],
    );

/// The rules as the core and the capture have them.
void _rules(List<MockRule> rules, {bool enabled = true}) {
  _core.settings = MockSettings(enabled: enabled, rules: rules);
  _core.revision += BigInt.one;
  capture.mocks = _core.settings;
  capture.mocksActive = mocksActiveIn(_core.settings);
}

FlowSummary _summary(int id, {MockMark? mock}) => FlowSummary(
      id: id,
      startedMs: DateTime.now().millisecondsSinceEpoch - 2000,
      protocol: 'HTTP/2',
      scheme: 'https',
      method: 'GET',
      host: 'api.bank.com',
      port: 443,
      path: '/v1/balance?x=1',
      status: 200,
      contentType: 'application/json',
      requestSize: 0,
      responseSize: 14,
      durationMs: 12,
      state: 'done',
      app: _app,
      pinned: false,
      mock: mock,
    );

FlowDetail _detail(int id, {MockMark? mock, MockTrace? trace}) => FlowDetail(
      summary: _summary(id, mock: mock),
      url: 'https://api.bank.com/v1/balance?x=1',
      httpVersion: 'HTTP/2',
      clientAddr: '10.0.0.2:51234',
      serverAddr: '93.184.216.34:443',
      requestHeaders: const [Header(name: 'accept', value: '*/*')],
      responseHeaders: const [Header(name: 'content-type', value: 'application/json')],
      requestBodyTruncated: false,
      responseBodyTruncated: false,
      wsMessages: const [],
      mockTrace: trace,
    );

/// A tall window: the long editor is built whole (a list builds only what is near the screen).
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _core);

  final hostCalls = <MethodCall>[];
  Object? Function(MethodCall call) hostAnswer = (_) => null;

  setUp(() {
    hostCalls.clear();
    hostAnswer = (_) => null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async {
        hostCalls.add(call);
        if (call.method == 'listApps') return <Object>[];
        final a = hostAnswer(call);
        if (a is PlatformException) throw a;
        return a;
      },
    );
    setLanguage('en');
    _core
      ..sets.clear()
      ..validated.clear()
      ..validation = null
      ..setError = null
      ..flows.clear()
      ..draft = null
      ..draftError = null
      ..bypass = const []
      ..adopted.clear()
      ..imports.clear()
      ..resets.clear()
      ..importResult = MockImportResult(added: 2, missingFiles: Uint32List(0));
    _rules(const []);
    capture.debugSaveSettings = () async {};
    capture.settings = AppSettings(onlyApps: ['com.bank.app'], firstRunDone: true);
    capture.running = true;
    capture.interceptOn = false;
    capture.heldCount = 0;
    capture.interceptState = null;
    capture.debugSetFlows([]);
  });

  group('helpers', () {
    test('a rule is summed up by what it matches and what it does', () {
      final r = _rule(1, hits: 3);
      expect(mockRuleSummary(r), 'GET · api.bank.com · /v1/balance');
      expect(mockRuleEffect(r), contains('200'));
      expect(mockRuleEffect(copyMockRule(r, body: _fileBody())), contains('big.json'));
      expect(mocksActiveIn(MockSettings(enabled: true, rules: [r])), isTrue);
      expect(mocksActiveIn(MockSettings(enabled: false, rules: [r])), isFalse);
      expect(mocksActiveIn(MockSettings(enabled: true, rules: [copyMockRule(r, enabled: false)])), isFalse);
    });

    test('a request rewrite counts its parameters; a file of another type than the header is told', () {
      expect(mockTypeMismatch('text/plain', 'text/html; charset=utf-8'), 'text/html; charset=utf-8');
      expect(mockTypeMismatch('Text/HTML', 'text/html; charset=utf-8'), isNull);
      expect(mockTypeMismatch(null, 'text/html'), isNull);
      expect(mockTypeMismatch('text/plain', null), isNull);
      expect(t.mockParamsCount(1), isNotEmpty);
    });

    test('the tag says Mock when a mock answered, Rewritten for a rewrite only', () {
      expect(mockTag(null), isNull);
      expect(mockTag(const MockMark()), isNull);
      expect(mockTag(const MockMark(mockRule: 2, requestRule: 1)), t.mockTag);
      expect(mockTag(const MockMark(responseRule: 3)), t.rewrittenTag);
    });

    test('the core\'s errors lose the rule number and the known ones are translated', () {
      expect(mockErrorText(AnyhowException('Rule 4: invalid regular expression: unclosed group')),
          t.mockErrRegex('unclosed group'));
      expect(mockErrorText(AnyhowException('The flow has no response\n\nStack backtrace: ...')), t.mockErrNoResponse);
      expect(mockErrorText('Rule 2: the delay is longer than 60 s'), 'the delay is longer than 60 s');
      expect(mockErrorText(AnyhowException('Rule 3: the new path must start with / and have no query, spaces, quotes, < > [ ] { } | \\ ^ ` or control characters; escape them as %XX')),
          t.mockNewPathInvalid);
      expect(mockErrorText(AnyhowException('Inline bodies of all rules take 24.5 MB together, more than 24 MB; save big bodies as files')),
          t.mockErrInlineTotal(24));
      expect(mockErrorText(AnyhowException('Rule 1: a find or replace text is longer than 64 KB')), t.mockErrReplaceLong);
      expect(mockSkipReason('bad_url'), t.mockSkipBadUrl);
      setLanguage('uk');
      expect(mockErrorText(AnyhowException('Rule 1: a find text is empty')), 'Введіть текст для пошуку.');
    });

    test('header names: a token, not one HttpSapsan sets', () {
      expect(mockHeaderNameError('x-test', MockAction.mock), isNull);
      expect(mockHeaderNameError('x test', MockAction.mock), isNotNull);
      expect(mockHeaderNameError('Content-Length', MockAction.rewriteResponse), isNotNull);
      expect(mockHeaderNameError('host', MockAction.rewriteResponse), isNull);
      expect(mockHeaderNameError('Host', MockAction.rewriteRequest), isNotNull);
      expect(validMethod('PURGE'), isTrue);
      expect(validMethod('CONNECT'), isFalse);
      expect(validMethod('GE T'), isFalse);
      expect(validNewPath('/v2/items'), isTrue);
      expect(validNewPath('v2'), isFalse);
      expect(validNewPath('/a?b=1'), isFalse);
      expect(validNewPath('/шлях'), isFalse);
      // What the core would refuse (the URL would not parse) is refused here too.
      for (final bad in ['/a"b', '/a<b>', '/a{b}', '/a|b', r'/a\b', '/a^b', '/a`b', '/a[0]', '/a b']) {
        expect(validNewPath(bad), isFalse, reason: bad);
      }
      expect(validNewPath("/v2/a%20b;x=1@c,d!e*f'g(h)"), isTrue);
    });
  });

  group('the rules screen', () {
    testWidgets('the switch turns all rules off and on; the list shows each rule with its counter', (tester) async {
      _rules([_rule(1, name: 'Balance', hits: 3), _rule(2, action: MockAction.rewriteResponse, status: 503, enabled: false)]);
      await tester.pumpWidget(_wrap(const MocksScreen()));
      await tester.pump();
      expect(find.text(t.mocksOnText(1)), findsOneWidget);
      expect(find.text('Balance'), findsOneWidget);
      expect(find.textContaining(t.mockApplied(3)), findsOneWidget);
      expect(find.text(t.mockNeverApplied), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('mocks-switch')));
      await tester.pump();
      expect(_core.sets.last.enabled, isFalse);
      expect(_core.sets.last.rules, hasLength(2));
      expect(capture.mocksActive, isFalse);
      expect(find.text(t.mocksOffText), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('mock-rule-switch-2')));
      await tester.pump();
      expect(_core.sets.last.rules.firstWhere((r) => r.id == 2).enabled, isTrue);
      await _unmount(tester);
    });

    testWidgets('a rule for some apps names them', (tester) async {
      final r = newMockRule();
      _rules([
        MockRule(
          id: 1, enabled: true, name: 'Mine', apps: const ['org.example.pay'], hosts: r.hosts, methods: r.methods, httpsOnly: false,
          action: r.action, status: 200, headers: r.headers, headerOps: r.headerOps, queryOps: r.queryOps, body: r.body, delayMs: 0, hits: 0),
      ]);
      await tester.pumpWidget(_wrap(const MocksScreen()));
      await tester.pump();
      expect(find.text('${t.mockActionMock} · org.example.pay · ${t.interceptAnyHost}'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a rule that never applies names the one that takes its requests', (tester) async {
      final note = find.byIcon(Icons.warning_amber_rounded);
      Future<void> show(List<MockRule> rules, {bool on = true}) async {
        await _unmount(tester);
        _rules(rules);
        _core.settings = capture.mocks = MockSettings(enabled: on, rules: rules);
        await tester.pumpWidget(_wrap(const MocksScreen()));
        await tester.pump();
      }

      await show([_rule(1, name: 'One tile'), _rule(2, name: 'Three tiles', shadowedBy: 1), _rule(3, name: 'Other')]);
      expect(note, findsOneWidget);
      final tile = find.byKey(const ValueKey('mock-rule-2'));
      expect(find.descendant(of: tile, matching: find.text(t.mockShadowed('One tile'))), findsOneWidget);
      // A mock answers what a rewrite of the response would change; a rule without a name by what it matches.
      await show([_rule(1), _rule(2, action: MockAction.rewriteResponse, shadowedBy: 1)]);
      expect(find.text(t.mockShadowedByMock(mockRuleSummary(_rule(1)))), findsOneWidget);
      // Nothing to say when the rule or all of them are off, or the other one is gone.
      await show([_rule(1), _rule(2, enabled: false, shadowedBy: 1)]);
      expect(note, findsNothing);
      await show([_rule(1), _rule(2, shadowedBy: 1)], on: false);
      expect(note, findsNothing);
      await show([_rule(1), _rule(2, shadowedBy: 9)]);
      expect(note, findsNothing);
      await _unmount(tester);
    });

    testWidgets('dragging a rule changes the order the core keeps', (tester) async {
      _rules([_rule(1, name: 'One'), _rule(2, name: 'Two'), _rule(3, name: 'Three')]);
      await tester.pumpWidget(_wrap(const MocksScreen()));
      await tester.pump();
      await capture.moveMockRule(2, 0);
      await tester.pump();
      expect([for (final r in _core.sets.last.rules) r.id], [3, 1, 2]);
      await capture.moveMockRule(0, 2);
      expect([for (final r in _core.sets.last.rules) r.id], [1, 2, 3]);
      await _unmount(tester);
    });

    testWidgets('export saves the core\'s JSON; import asks whether to add or replace and warns of missing files',
        (tester) async {
      _rules([_rule(1)]);
      hostAnswer = (call) => switch (call.method) {
            'saveFile' => '/sdcard/Download/httpsapsan-mocks.json',
            'pickFile' => {'name': 'rules.json', 'mime': 'application/json', 'bytes': Uint8List.fromList(utf8.encode('{"rules":[]}'))},
            _ => null,
          };
      await tester.pumpWidget(_wrap(const MocksScreen()));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('mocks-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.mockExport));
      await tester.pumpAndSettle();
      final save = hostCalls.firstWhere((c) => c.method == 'saveFile');
      expect(utf8.decode((save.arguments as Map)['bytes'] as Uint8List), _core.export);
      expect(find.text(t.savedTo('/sdcard/Download/httpsapsan-mocks.json')), findsOneWidget);

      _core.importResult = MockImportResult(added: 2, missingFiles: Uint32List.fromList([5]));
      await tester.tap(find.byKey(const ValueKey('mocks-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.mockImport));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mocks-import-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mocks-import-replace')));
      await tester.pumpAndSettle();
      expect(_core.imports.single, ('{"rules":[]}', true));
      expect(find.byKey(const ValueKey('mocks-import-missing')), findsOneWidget);
      expect(find.text(t.mockImportMissing(1)), findsOneWidget);
      await tester.tap(find.text(t.mockGotIt));
      await tester.pumpAndSettle();
      await _unmount(tester);
    });

    testWidgets('the intercept screen leads to the mocks', (tester) async {
      await tester.pumpWidget(_wrap(const InterceptScreen()));
      await tester.pump();
      await tester.scrollUntilVisible(find.byKey(const ValueKey('intercept-open-mocks')), 200);
      await tester.tap(find.byKey(const ValueKey('intercept-open-mocks')));
      await tester.pumpAndSettle();
      expect(find.byType(MocksScreen), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('the rule editor', () {
    Future<void> openNew(WidgetTester tester) async {
      _tall(tester);
      await tester.pumpWidget(_wrap(MockRuleScreen(key: UniqueKey())));
      await tester.pump();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('mock-rule-save')));
      await tester.pump();
      await tester.pump();
    }

    FilledButton saveButton(WidgetTester tester) => tester.widget<FilledButton>(find.byKey(const ValueKey('mock-rule-save')));

    testWidgets('a new Mock: host, path, status, a header and a text body; it is added with id 0', (tester) async {
      await openNew(tester);
      await tester.enterText(find.byKey(const ValueKey('mock-name')), 'Empty cart');
      await tester.enterText(find.byKey(const ValueKey('mock-hosts')), 'https://shop.example.com/cart');
      await tester.tap(find.byKey(const ValueKey('mock-path-glob')));
      await tester.enterText(find.byKey(const ValueKey('mock-path')), '/v1/cart/*');
      await tester.enterText(find.byKey(const ValueKey('mock-query-name')), 'id');
      await tester.enterText(find.byKey(const ValueKey('mock-status')), '404');
      await tester.ensureVisible(find.byKey(const ValueKey('mock-header-add')));
      await tester.tap(find.byKey(const ValueKey('mock-header-add')));
      await tester.pump();
      await tester.enterText(find.byKey(const ValueKey('mock-header-name-0')), 'Content-Type');
      await tester.enterText(find.byKey(const ValueKey('mock-header-value-0')), 'application/json');
      await tester.ensureVisible(find.byKey(const ValueKey('mock-body-inline')));
      await tester.tap(find.byKey(const ValueKey('mock-body-inline')));
      await tester.pump();
      await tester.enterText(find.byKey(const ValueKey('mock-body-inline')).last, '{"items":[]}');
      await tester.pump();
      await save(tester);
      expect(_core.sets.last.rules.single.id, 0);
      expect(_core.settings.rules.single.id, isNot(0), reason: 'the core gave it an id');
      final sent = _core.validated.single;
      expect(sent.id, 0);
      expect(sent.name, 'Empty cart');
      expect(sent.action, MockAction.mock);
      expect(sent.hosts, ['shop.example.com']);
      expect(sent.path, const PathMatch(kind: PathMatchKind.glob, pattern: '/v1/cart/*'));
      expect(sent.query, const QueryMatch(name: 'id'));
      expect(sent.status, 404);
      expect(sent.headers, const [Header(name: 'Content-Type', value: 'application/json')]);
      expect(sent.body.kind, MockBodyKind.inline);
      expect(utf8.decode(sent.body.inline), '{"items":[]}');
    });

    testWidgets('a status out of range, a header HttpSapsan sets and a bad host keep Save off', (tester) async {
      await openNew(tester);
      await tester.enterText(find.byKey(const ValueKey('mock-status')), '700');
      await tester.pump();
      expect(find.text(t.mockStatusRange), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
      await tester.enterText(find.byKey(const ValueKey('mock-status')), '201');
      await tester.pump();
      expect(saveButton(tester).onPressed, isNotNull);

      await tester.ensureVisible(find.byKey(const ValueKey('mock-header-add')));
      await tester.tap(find.byKey(const ValueKey('mock-header-add')));
      await tester.pump();
      await tester.enterText(find.byKey(const ValueKey('mock-header-name-0')), 'Content-Length');
      await tester.pump();
      expect(find.text(t.mockHeaderLocked('content-length')), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('mock-header-remove-0')));
      await tester.pump();
      expect(saveButton(tester).onPressed, isNotNull);

      await tester.enterText(find.byKey(const ValueKey('mock-hosts')), 'api.bank.com:99999');
      await tester.pump();
      expect(saveButton(tester).onPressed, isNull);
    });

    testWidgets('the core\'s own check is shown in the editor, translated, and nothing is saved', (tester) async {
      await openNew(tester);
      await tester.tap(find.byKey(const ValueKey('mock-action-rewriteResponse')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('mock-body-findReplace')));
      await tester.tap(find.byKey(const ValueKey('mock-body-findReplace')));
      await tester.pump();
      expect(saveButton(tester).onPressed, isNull, reason: 'no pair yet');
      await tester.tap(find.byKey(const ValueKey('mock-pair-add')));
      await tester.pump();
      await tester.enterText(find.byKey(const ValueKey('mock-pair-find-0')), '"price":(\\d+');
      await tester.enterText(find.byKey(const ValueKey('mock-pair-replace-0')), '"price":0');
      await tester.tap(find.byKey(const ValueKey('mock-pair-regex-0')));
      await tester.pump();
      _core.validation = 'Rule 3: invalid regular expression: unclosed group';
      await save(tester);
      expect(_core.sets, isEmpty);
      expect(find.byKey(const ValueKey('mock-rule-error')), findsOneWidget);
      expect(find.text(t.mockErrRegex('unclosed group')), findsOneWidget);
      final sent = _core.validated.single;
      expect(sent.action, MockAction.rewriteResponse);
      expect(sent.status, isNull, reason: 'empty: the server\'s status stays');
      expect(sent.body.kind, MockBodyKind.findReplace);
      expect(sent.body.replacements.single.regex, isTrue);
      expect(sent.body.replacements.single.find, '"price":(\\d+');
    });

    testWidgets('an error of saving is on the screen however far the list is scrolled', (tester) async {
      _rules([_rule(4, name: 'Balance')]);
      await tester.pumpWidget(_wrap(MockRuleScreen(rule: _core.settings.rules.single)));
      await tester.pump();
      await tester.drag(find.byType(ListView), const Offset(0, -5000));
      await tester.pumpAndSettle();
      _core.validation = 'odd';
      await tester.tap(find.byKey(const ValueKey('mock-rule-save')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('mock-rule-error')).hitTestable(), findsOneWidget);
      expect(find.byKey(const ValueKey('mock-rule-save')).hitTestable(), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('back asks about a change; a package that was not added is saved, a nameless header is marked', (tester) async {
      _tall(tester);
      capture.settings = AppSettings(captureWholePhone: true, firstRunDone: true);
      _rules([_rule(4, name: 'Balance')]);
      await tester.pumpWidget(_wrap(Builder(
        builder: (c) => TextButton(
          onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => MockRuleScreen(rule: _core.settings.rules.single))),
          child: const Text('open'),
        ),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(MockRuleScreen), findsNothing);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('mock-package')), 'org.example.pay');
      await tester.enterText(find.byKey(const ValueKey('mock-header-name-0')), '');
      await tester.pump();
      expect(find.text(t.rowNoName), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('leave-confirm')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('leave-stay')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mock-rule-save')));
      await tester.pumpAndSettle();
      expect(_core.sets.last.rules.single.apps, ['org.example.pay']);
      expect(find.byType(MockRuleScreen), findsNothing);
      await _unmount(tester);
    });

    testWidgets('a rule for the package just typed does not say that it takes every request', (tester) async {
      capture.settings = AppSettings(captureWholePhone: true, firstRunDone: true);
      await openNew(tester);
      expect(find.text(t.mockMatchesAll), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('mock-package')), 'org.example.pay');
      await tester.pump();
      expect(find.text(t.mockMatchesAll), findsNothing);
      await _unmount(tester);
    });

    testWidgets('a rewrite of the request: method, path, query and header changes, a delay', (tester) async {
      await openNew(tester);
      await tester.tap(find.byKey(const ValueKey('mock-action-rewriteRequest')));
      await tester.pump();
      expect(find.byKey(const ValueKey('mock-status')), findsNothing);
      await tester.ensureVisible(find.byKey(const ValueKey('mock-method')));
      await tester.tap(find.byKey(const ValueKey('mock-method')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PUT').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('mock-new-path')), 'v2/items');
      await tester.pump();
      expect(find.text(t.mockNewPathInvalid), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
      await tester.enterText(find.byKey(const ValueKey('mock-new-path')), '/v2/items');
      await tester.ensureVisible(find.byKey(const ValueKey('mock-qop-add')));
      await tester.tap(find.byKey(const ValueKey('mock-qop-add')));
      await tester.pump();
      await tester.enterText(find.byKey(const ValueKey('mock-qop-name-0')), 'debug');
      await tester.enterText(find.byKey(const ValueKey('mock-qop-value-0')), '1');
      await tester.ensureVisible(find.byKey(const ValueKey('mock-op-add')));
      await tester.tap(find.byKey(const ValueKey('mock-op-add')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('mock-op-kind-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.mockOpRemove).last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mock-op-value-0')), findsNothing, reason: 'Remove has no value');
      await tester.enterText(find.byKey(const ValueKey('mock-op-name-0')), 'Authorization');
      await tester.ensureVisible(find.byKey(const ValueKey('mock-delay')));
      final slider = tester.widget<Slider>(find.byKey(const ValueKey('mock-delay')));
      slider.onChanged!(2000);
      await tester.pump();
      await save(tester);
      final sent = _core.validated.single;
      expect(sent.action, MockAction.rewriteRequest);
      expect(sent.method, 'PUT');
      expect(sent.newPath, '/v2/items');
      expect(sent.queryOps, const [MockOp(kind: MockOpKind.set_, name: 'debug', value: '1')]);
      expect(sent.headerOps, const [MockOp(kind: MockOpKind.remove, name: 'Authorization', value: '')]);
      expect(sent.delayMs, 2000);
      expect(sent.status, isNull);
      expect(sent.headers, isEmpty);
    });

    testWidgets('a body file is copied by the host and taken by the core; a file too large is said', (tester) async {
      hostAnswer = (call) => call.method == 'copyPickedFile'
          ? {'name': 'big.json', 'mime': 'application/json', 'path': '/data/files/mocks/f1234567', 'size': 3145728, 'id': 'f1234567'}
          : null;
      await openNew(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('mock-body-file')));
      await tester.tap(find.byKey(const ValueKey('mock-body-file')));
      await tester.pump();
      expect(saveButton(tester).onPressed, isNull, reason: 'no file yet');
      await tester.ensureVisible(find.byKey(const ValueKey('mock-body-pick')));
      await tester.tap(find.byKey(const ValueKey('mock-body-pick')));
      await tester.pump();
      await tester.pump();
      expect(_core.adopted.single, ('/data/files/mocks/f1234567', 'big.json', 'application/json'));
      expect(find.text('big.json'), findsOneWidget);
      expect(find.textContaining('3.0 MB'), findsOneWidget);
      await save(tester);
      final sent = _core.validated.single;
      expect(sent.body.kind, MockBodyKind.file);
      expect(sent.body.file!.id, 'f1234567');

      // Another rule, a file over 100 MB.
      hostAnswer = (call) => PlatformException(code: 'too_large');
      await tester.pumpWidget(const SizedBox());
      await openNew(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('mock-body-file')));
      await tester.tap(find.byKey(const ValueKey('mock-body-file')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('mock-body-pick')));
      await tester.tap(find.byKey(const ValueKey('mock-body-pick')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('mock-rule-error')), findsOneWidget);
      expect(find.text(t.mockFileTooLarge), findsOneWidget);
    });

    testWidgets('hosts that are bypassed and apps that are not captured are warned of', (tester) async {
      _core.bypass = const ['*.bank.com'];
      _rules(const [], enabled: false);
      await openNew(tester);
      expect(find.text(t.mockWarnSwitchOff), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('mock-hosts')), 'api.bank.com');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.text(t.mockWarnBypass('*.bank.com')), findsOneWidget);
      expect(find.text(t.mockWarnNotCaptured), findsNothing);
      // A rule for an app that is not captured (com.bank.app is).
      await tester.pumpWidget(_wrap(MockRuleScreen(key: UniqueKey(), rule: MockRule(
        id: 3, enabled: true, name: '', apps: const ['org.other.app'], hosts: const [], methods: const [], httpsOnly: false,
        action: MockAction.mock, headers: const [], headerOps: const [], queryOps: const [],
        body: MockBody(kind: MockBodyKind.keep, inline: Uint8List(0), replacements: const []), delayMs: 0, hits: 0,
      ))));
      await tester.pump();
      expect(find.text(t.mockWarnNotCaptured), findsOneWidget);
    });

    testWidgets('deleting a rule with an inline body can be undone; one with a file asks first', (tester) async {
      _tall(tester);
      _rules([_rule(1, name: 'Inline'), _rule(2, name: 'File', body: _fileBody())]);
      await tester.pumpWidget(_wrap(const MocksScreen()));
      await tester.pump();
      await tester.tap(find.text('Inline'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mock-rule-delete')));
      await tester.pumpAndSettle();
      expect([for (final r in _core.settings.rules) r.id], [2]);
      expect(find.text(t.mockRuleDeleted), findsOneWidget);
      await tester.tap(find.text(t.undo));
      await tester.pumpAndSettle();
      expect([for (final r in _core.settings.rules) r.id], [1, 2]);

      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mock-rule-delete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mock-delete-confirm')), findsOneWidget);
      expect(find.text(t.mockDeleteFileText('big.json')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mock-delete-yes')));
      await tester.pumpAndSettle();
      expect([for (final r in _core.settings.rules) r.id], [1]);
      expect(find.widgetWithText(SnackBarAction, t.undo), findsNothing, reason: 'the file is gone');
      await _unmount(tester);
    });

    testWidgets('a file of another type offers to put its type in the Content-Type header', (tester) async {
      _tall(tester);
      _rules([_rule(1, body: _fileBody(mime: 'text/html; charset=utf-8'))]);
      await tester.pumpWidget(_wrap(MockRuleScreen(rule: _core.settings.rules.first)));
      await tester.pump();
      final button = find.byKey(const ValueKey('mock-file-type'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      expect(button, findsNothing);
      await save(tester);
      expect(_core.validated.single.headers, const [Header(name: 'content-type', value: 'text/html; charset=utf-8')]);
    });

    testWidgets('an edited rule keeps its id and place', (tester) async {
      _tall(tester);
      _rules([_rule(1, name: 'One'), _rule(2, name: 'Two')]);
      await tester.pumpWidget(_wrap(MockRuleScreen(rule: _core.settings.rules.first)));
      await tester.pump();
      expect(find.text(t.mockEditRule), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('mock-name')), 'First');
      await save(tester);
      expect([for (final r in _core.sets.last.rules) (r.id, r.name)], [(1, 'First'), (2, 'Two')]);
    });
  });

  group('the request screen', () {
    testWidgets('"Create mock from this response" opens the editor on the core\'s draft', (tester) async {
      _tall(tester);
      _core.flows[7] = _detail(7);
      _core.draft = copyMockRule(_rule(5, name: 'GET api.bank.com/v1/balance', status: 201), id: 5);
      await tester.pumpWidget(_wrap(const FlowDetailScreen(id: 7)));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('flow-create-mock')));
      await tester.pumpAndSettle();
      expect(find.byType(MockRuleScreen), findsOneWidget);
      expect(find.text(t.mockNewRule), findsOneWidget);
      expect(find.byKey(const ValueKey('mock-rule-delete')), findsNothing);
      expect(find.widgetWithText(TextField, 'api.bank.com'), findsOneWidget);
      expect(find.widgetWithText(TextField, '201'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mock-rule-save')));
      await tester.pumpAndSettle();
      expect(_core.validated.single.id, 0, reason: 'added as a new rule');
      expect(_core.sets.last.rules.single.status, 201);
      await _unmount(tester);
    });

    testWidgets('a long press on a request offers a mock, which opens the editor filled in', (tester) async {
      _tall(tester);
      _core.draft = copyMockRule(_rule(5, name: 'GET api.bank.com/v1/balance'), id: 5);
      final flow = _detail(7).summary;
      await tester.pumpWidget(_wrap(Scaffold(
        body: Builder(builder: (c) => FlowRow(flow: flow, onTap: () {}, onLongPress: () => showFlowActions(c, flow))),
      )));
      await tester.longPress(find.byType(FlowRow));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('flow-action-mock')));
      await tester.pumpAndSettle();
      expect(find.byType(MockRuleScreen), findsOneWidget);
      expect(find.widgetWithText(TextField, 'api.bank.com'), findsOneWidget);
      expect(_core.sets, isEmpty, reason: 'nothing is saved until Save');
      await _unmount(tester);
    });

    testWidgets('a response that cannot be copied says why', (tester) async {
      _core.flows[7] = _detail(7);
      _core.draftError = AnyhowException('The response body was cut at the body limit, so it cannot be copied whole');
      await tester.pumpWidget(_wrap(const FlowDetailScreen(id: 7)));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('flow-create-mock')));
      await tester.pumpAndSettle();
      expect(find.text(t.mockErrTruncated), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a mocked flow has the tag, which rule answered (leading to it) and what was skipped', (tester) async {
      _tall(tester);
      _rules([_rule(4, name: 'Balance')]);
      const mark = MockMark(mockRule: 4, requestRule: 2);
      _core.flows[8] = _detail(8,
          mock: mark,
          trace: MockTrace(
            mark: mark,
            originalRequest: HeldRequest(method: 'POST', url: 'https://api.bank.com/v1/old', headers: const [], body: Uint8List(0)),
            requestBodyChanged: false,
            originalResponseHeaders: const [],
            responseBodyChanged: false,
            delayMs: 1500,
            skipped: const [MockSkip(ruleId: 9, reason: 'body_too_large')],
          ));
      await tester.pumpWidget(_wrap(const FlowDetailScreen(id: 8)));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.widgetWithText(Tab, t.response));
      await tester.pumpAndSettle();
      expect(find.text(t.mockTag), findsOneWidget);
      expect(find.text(t.mockTraceAnswered('#4 Balance')), findsOneWidget);
      expect(find.text(t.mockTraceSkipped('#9', t.mockSkipTooLarge)), findsOneWidget);
      expect(find.text(t.mockTraceDelay('1.5 s')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mock-trace-rule-4')));
      await tester.pumpAndSettle();
      expect(find.byType(MockRuleScreen), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Balance'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      // The request tab: the rewrite and the request as the app sent it.
      await tester.tap(find.text(t.request));
      await tester.pumpAndSettle();
      expect(find.text(t.mockTraceRequestRewritten('#2')), findsOneWidget);
      expect(find.text(t.mockTraceOriginalRequest), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mock-trace-rule-2')));
      await tester.pumpAndSettle();
      expect(find.text(t.mockRuleGone(2)), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the list row of a rewritten flow says so', (tester) async {
      await tester.pumpWidget(_wrap(Scaffold(
        body: Column(children: [
          FlowRow(flow: _summary(1, mock: const MockMark(responseRule: 3)), onTap: () {}),
          FlowRow(flow: _summary(2, mock: const MockMark(mockRule: 3)), onTap: () {}),
          FlowRow(flow: _summary(3), onTap: () {}),
        ]),
      )));
      expect(find.text(t.rewrittenTag), findsOneWidget);
      expect(find.text(t.mockTag), findsOneWidget);
    });
  });

  group('the header mark', () {
    testWidgets('shows only while mocks are active and opens them', (tester) async {
      await tester.pumpWidget(_wrap(Scaffold(
        appBar: AppBar(actions: [ListenableBuilder(listenable: capture, builder: (_, _) => MocksIndicator())]),
      )));
      expect(find.byKey(const ValueKey('mocks-indicator')), findsNothing);
      _rules([_rule(1)]);
      capture.filterChanged();
      await tester.pump();
      expect(find.byKey(const ValueKey('mocks-indicator')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mocks-indicator')));
      await tester.pumpAndSettle();
      expect(find.byType(MocksScreen), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a change on the web page is noticed with the next batch', (tester) async {
      _rules(const []);
      expect(capture.mocksActive, isFalse);
      _core.settings = MockSettings(enabled: true, rules: [_rule(1)]);
      capture.debugOnBatch(FlowBatch(cleared: false, flows: const [], removed: Int64List(0), heldCount: 0, heldGeneration: 0, savedRevision: 0, stepsRevision: 0));
      expect(capture.mocksActive, isTrue);
      await tester.pump();
      expect(capture.mocks.rules, hasLength(1));
    });

    test('without traffic the mark follows the core when the app comes to the front', () {
      _rules(const []);
      _core.settings = MockSettings(enabled: true, rules: [_rule(1)]);
      capture.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(capture.mocksActive, isTrue);
      _core.settings = MockSettings(enabled: false, rules: [_rule(1)]);
      capture.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(capture.mocksActive, isTrue, reason: 'not in front: no check');
      capture.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(capture.mocksActive, isFalse);
    });
  });

  group('changes on the web page', () {
    test('a rule changed there in any field is read again', () async {
      _rules([_rule(1, action: MockAction.rewriteResponse, headerOps: const [MockOp(kind: MockOpKind.set_, name: 'x-a', value: '1')])]);
      await capture.refreshMocks();
      expect(capture.mocks.rules.single.headerOps.single.value, '1');
      // Only the value of a header change: the same count, name and everything else.
      _core.settings = MockSettings(enabled: true, rules: [
        _rule(1, action: MockAction.rewriteResponse, headerOps: const [MockOp(kind: MockOpKind.set_, name: 'x-a', value: '2')]),
      ]);
      _core.revision += BigInt.one;
      await capture.refreshMocks();
      expect(capture.mocks.rules.single.headerOps.single.value, '2');
    });

    testWidgets('the editor opens on the core\'s copy, and saving keeps the switch as the core has it', (tester) async {
      _tall(tester);
      _rules([_rule(1, name: 'Old')]);
      // Changed and switched off on the web page after the list was drawn.
      _core.settings = MockSettings(enabled: true, rules: [copyMockRule(_rule(1, name: 'From web'), enabled: false)]);
      _core.revision += BigInt.one;
      await tester.pumpWidget(_wrap(Builder(builder: (context) => TextButton(onPressed: () => openMockRule(context, 1), child: const Text('open')))));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'From web'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('mock-name')), 'Edited');
      // Switched on and off again there while the editor is open.
      _core.settings = MockSettings(enabled: true, rules: [copyMockRule(_rule(1, name: 'From web'), enabled: false)]);
      await tester.tap(find.byKey(const ValueKey('mock-rule-save')));
      await tester.pumpAndSettle();
      final saved = _core.sets.last.rules.single;
      expect((saved.name, saved.enabled), ('Edited', false));
      await _unmount(tester);
    });

    testWidgets('a request that failed shows on its response tab which rule was skipped and why', (tester) async {
      _tall(tester);
      final d = _detail(9, trace: const MockTrace(
        mark: MockMark(),
        requestBodyChanged: false,
        originalResponseHeaders: [],
        responseBodyChanged: false,
        delayMs: 0,
        skipped: [MockSkip(ruleId: 3, reason: 'client_body')],
      ));
      final s = d.summary;
      _core.flows[9] = FlowDetail(
        summary: FlowSummary(
          id: s.id, startedMs: s.startedMs, protocol: s.protocol, scheme: s.scheme, method: 'POST', host: s.host, port: s.port,
          path: s.path, requestSize: s.requestSize, responseSize: s.responseSize, state: 'error', error: 'Client body: reset', app: s.app, pinned: false,
        ),
        url: d.url,
        httpVersion: d.httpVersion,
        clientAddr: d.clientAddr,
        serverAddr: d.serverAddr,
        requestHeaders: d.requestHeaders,
        responseHeaders: const [],
        requestBodyTruncated: false,
        responseBodyTruncated: false,
        wsMessages: const [],
        mockTrace: d.mockTrace,
      );
      await tester.pumpWidget(_wrap(const FlowDetailScreen(id: 9)));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text(t.response));
      await tester.pumpAndSettle();
      expect(find.text(t.mockTraceSkipped('#3', t.mockSkipClientBody)), findsOneWidget);
      await _unmount(tester);
    });
  });
}
