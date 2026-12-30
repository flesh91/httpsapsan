import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show Int64List;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/intercept.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/screens/intercept.dart';
import 'package:netsieve/src/rust/api.dart' show FlowBatch;
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';

/// Intercept on the phone, stage 1: the switch, the shield, the heartbeat, the rules and their
/// editor. The core is a fake that keeps what it was given.

class _Core implements RustLibApi {
  final set = <InterceptSettings>[];
  int heartbeats = 0;
  int releases = 0;

  @override
  Future<void> crateApiInterceptSetSettings({required InterceptSettings settings}) async => set.add(settings);

  /// What the web page set after the phone, if it did.
  bool? web;

  @override
  void crateApiInterceptHeartbeat() => heartbeats++;

  @override
  Future<int> crateApiInterceptReleaseAll() async {
    releases++;
    return 2;
  }

  @override
  Future<InterceptState> crateApiInterceptList() async => InterceptState(
        enabled: web ?? (set.isNotEmpty && set.last.enabled),
        generation: 1,
        serverNowMs: 0,
        held: const [],
        observed: true,
        phoneObserving: true,
        webObserving: false,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

final _core = _Core();

Widget _app(Widget home) => MaterialApp(theme: appTheme(Brightness.light), home: home);

const _rule = InterceptRule(
  id: 1,
  enabled: true,
  action: RuleAction.hold,
  apps: ['com.bank.app'],
  hosts: ['api.bank.com'],
  path: PathMatch(kind: PathMatchKind.prefix, pattern: '/v1/transfer'),
  methods: ['POST'],
  httpsOnly: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _core);

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async => call.method == 'listApps' ? <Object>[] : null,
    );
    setLanguage('en');
    _core.set.clear();
    _core.web = null;
    _core.heartbeats = 0;
    _core.releases = 0;
    capture.debugSaveSettings = () async {};
    capture.debugStopCore = () async {};
    capture.settings = AppSettings(onlyApps: ['com.bank.app'], firstRunDone: true);
    capture.running = false;
    capture.busy = false;
    capture.interceptOn = false;
    capture.heldCount = 0;
    capture.interceptState = null;
    capture.pip = false;
    capture.pipStashed = false;
    capture.debugSetFlows([]);
  });

  /// Turns intercept off at the end of a test: the heartbeat's timer must not outlive it.
  Future<void> off(WidgetTester tester) async {
    await capture.setInterceptEnabled(false);
    await tester.pump();
    expect(capture.heartbeatRunning, isFalse);
  }

  test('the rules, the time and the action are kept; the switch is not', () {
    final s = AppSettings(interceptRules: [_rule], interceptTimeoutS: 30, interceptAutoAction: AutoAction.synthetic);
    final json = s.toJson();
    expect(json.keys.where((k) => k.toLowerCase().contains('enabled') || k == 'interceptOn'), isEmpty);
    final back = AppSettings.fromJson(json);
    // The generated == compares lists by identity: compare what is kept.
    expect(back.interceptRules.map(ruleToJson).toList(), [ruleToJson(_rule)]);
    expect(back.interceptTimeoutS, 30);
    expect(back.interceptAutoAction, AutoAction.synthetic);
    // Out of range, not a rule, an unknown action: put in range, dropped, the default.
    final odd = AppSettings.fromJson({
      'interceptTimeoutS': 500,
      'interceptAutoAction': 'explode',
      'interceptRules': [
        {'id': 'x'},
        {'id': 3, 'action': 'skip', 'hosts': [' a.com ', ''], 'methods': ['get'], 'path': {'kind': 'glob', 'pattern': ' '}},
      ],
    });
    expect(odd.interceptTimeoutS, interceptMaxTimeoutS);
    expect(odd.interceptAutoAction, AutoAction.forward);
    expect(odd.interceptRules.single.id, 3);
    expect(odd.interceptRules.single.action, RuleAction.skip);
    expect(odd.interceptRules.single.hosts, ['a.com']);
    expect(odd.interceptRules.single.methods, ['GET']);
    expect(odd.interceptRules.single.path, isNull);
    // Defaults: 8 s, let through.
    expect(AppSettings().interceptTimeoutS, 8);
    expect(AppSettings().interceptAutoAction, AutoAction.forward);
  });

  testWidgets('the switch works before Start and tells when it takes effect', (tester) async {
    capture.settings.interceptRules = [_rule];
    await tester.pumpWidget(_app(const InterceptScreen()));
    await tester.pump();
    expect(find.text(t.interceptOffText), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('intercept-switch')));
    await tester.pump();
    expect(capture.interceptOn, isTrue);
    expect(_core.set.last.enabled, isTrue);
    expect(find.text(t.interceptArmedText), findsOneWidget);
    // The core hears from the phone already: the first request is held, not let through.
    expect(capture.heartbeatRunning, isTrue);
    await off(tester);
    expect(find.text(t.interceptOffText), findsOneWidget);
  });

  test('turned on before Start it is on for the session, a restart included, and Stop turns it off', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async => switch (call.method) {
        'listApps' => <Object>[],
        'prepareVpn' => true,
        'startVpn' => 5,
        'dnsServer' => '1.1.1.1',
        _ => null,
      },
    );
    await capture.setInterceptEnabled(true);
    await capture.start();
    expect(capture.lastError, isNull);
    expect(capture.running, isTrue);
    expect(capture.interceptOn, isTrue);
    expect(_core.set.last.enabled, isTrue);

    // An app added on the way restarts the capture, not the session.
    capture.settings.onlyApps = ['com.bank.app', 'com.shop.app'];
    await capture.restartIfRunning();
    expect(capture.running, isTrue);
    expect(capture.interceptOn, isTrue);
    expect(_core.set.last.enabled, isTrue);

    await capture.stop();
    expect(capture.interceptOn, isFalse);
    expect(_core.set.last.enabled, isFalse);
    expect(capture.heartbeatRunning, isFalse);
  });

  testWidgets('the switch on the capture card gives the core the rules, the shield shows, the phone beats', (tester) async {
    capture.running = true;
    capture.settings.interceptRules = [_rule];
    capture.settings.desktopMode = true;
    await tester.pumpWidget(_app(Scaffold(
      appBar: AppBar(actions: [ListenableBuilder(listenable: capture, builder: (_, _) => InterceptShield())]),
      body: ListenableBuilder(listenable: capture, builder: (_, _) => InterceptCardRow()),
    )));
    expect(find.byKey(const ValueKey('intercept-shield')), findsNothing);
    // The name alone: what it does is told on its own screen.
    expect(find.descendant(of: find.byType(InterceptCardRow), matching: find.byType(Text)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('intercept-card-switch')));
    await tester.pump();
    expect(capture.interceptOn, isTrue);
    final sent = _core.set.last;
    expect(sent.enabled, isTrue);
    expect(sent.rules, [_rule]);
    expect(sent.timeoutS, 8);
    expect(sent.autoAction, AutoAction.forward);
    expect(find.byKey(const ValueKey('intercept-shield')), findsOneWidget);
    expect(find.descendant(of: find.byType(InterceptCardRow), matching: find.byType(Text)), findsOneWidget);

    // Once a second while the app is in front.
    expect(capture.heartbeatRunning, isTrue);
    final first = _core.heartbeats;
    expect(first, 1);
    await tester.pump(const Duration(seconds: 3));
    expect(_core.heartbeats, first + 3);
    // Paused: no more; resumed: again.
    capture.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 3));
    expect(_core.heartbeats, first + 3);
    expect(capture.heartbeatRunning, isFalse);
    capture.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(_core.heartbeats, first + 5);
    // The floating window watches too (it shows the held request with Let through and Drop):
    // there the activity is paused, which Flutter calls inactive.
    capture.pip = true;
    capture.didChangeAppLifecycleState(AppLifecycleState.inactive);
    expect(capture.heartbeatRunning, isTrue);
    // Swiped to the screen's edge (stashed, Android 12+): still paused, but its countdown and
    // buttons are hidden, so nobody watches; brought back, it watches again.
    capture.setPipStashed(true);
    expect(capture.heartbeatRunning, isFalse);
    capture.setPipStashed(false);
    expect(capture.heartbeatRunning, isTrue);
    // Swiped away, the activity stops: nobody watches.
    capture.didChangeAppLifecycleState(AppLifecycleState.paused);
    expect(capture.heartbeatRunning, isFalse);
    capture.pip = false;
    capture.didChangeAppLifecycleState(AppLifecycleState.inactive);
    expect(capture.heartbeatRunning, isFalse);
    capture.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(capture.heartbeatRunning, isTrue);

    // Held requests: the number on the shield and on the card.
    capture.heldCount = 3;
    capture.filterChanged();
    await tester.pump();
    expect(find.descendant(of: find.byKey(const ValueKey('intercept-shield')), matching: find.text('3')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('intercept-shield')), matching: find.text('3')), findsOneWidget);
    capture.heldCount = 0;

    await off(tester);
    expect(_core.set.last.enabled, isFalse);
    expect(find.byKey(const ValueKey('intercept-shield')), findsNothing);
  });

  testWidgets('switched from the web page, the phone follows: the switch, the heartbeat, the notifications', (tester) async {
    final holds = <Object?>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (call) async {
      if (call.method == 'setHoldNotifications') holds.add(call.arguments);
      return null;
    });
    var generation = 500;
    Future<void> batch() async {
      capture.debugOnBatch(FlowBatch(cleared: false, flows: const [], removed: Int64List(0), heldCount: 0, heldGeneration: ++generation, savedRevision: 0, stepsRevision: 0));
      await tester.pump();
      await tester.pump();
    }

    capture.running = true;
    await tester.pumpWidget(_app(const InterceptScreen()));
    bool shown() => tester.widget<SwitchListTile>(find.byKey(const ValueKey('intercept-switch'))).value;
    expect(shown(), isFalse);
    _core.web = true;
    await batch();
    expect(shown(), isTrue);
    expect(capture.heartbeatRunning, isTrue);
    expect(holds, isNotEmpty);
    // A rule saved now keeps what the page set.
    await capture.saveInterceptRule(_rule);
    expect(_core.set.last.enabled, isTrue);
    _core.web = false;
    await batch();
    expect(shown(), isFalse);
    expect(capture.heartbeatRunning, isFalse);
    // The phone's own tap is not undone by a state read before it.
    _core.web = null;
    await capture.setInterceptEnabled(true);
    await tester.pump();
    expect(shown(), isTrue);
    await off(tester);
  });

  testWidgets('Stop turns intercept off in the core and stops the heartbeat', (tester) async {
    capture.running = true;
    await capture.setInterceptEnabled(true);
    expect(capture.heartbeatRunning, isTrue);
    await capture.stop();
    await tester.pump();
    expect(capture.interceptOn, isFalse);
    expect(capture.heartbeatRunning, isFalse);
    expect(_core.set.last.enabled, isFalse);
  });

  testWidgets('with the floating window and desktop mode off the notices say nobody decides, and lead to desktop mode', (tester) async {
    capture.running = true;
    await capture.setInterceptEnabled(true);
    Widget notices() => _app(Scaffold(body: ListenableBuilder(listenable: capture, builder: (_, _) => CaptureNotices())));
    await tester.pumpWidget(notices());
    // The floating window decides once the app is left: no notice.
    expect(find.byKey(const ValueKey('intercept-banner')), findsNothing);
    await capture.updateSettings((s) => s.floating = false);
    await tester.pump();
    expect(find.byKey(const ValueKey('intercept-banner')), findsOneWidget);
    expect(find.text(t.interceptNoDecider), findsOneWidget);
    await capture.updateSettings((s) => s.desktopMode = true);
    await tester.pump();
    expect(find.byKey(const ValueKey('intercept-banner')), findsNothing);
    await off(tester);
  });

  testWidgets('the screen counts held requests and lets them all through', (tester) async {
    capture.running = true;
    capture.interceptOn = true;
    capture.heldCount = 2;
    capture.settings.floating = false;
    await tester.pumpWidget(_app(const InterceptScreen()));
    await tester.pump();
    // Desktop mode and the floating window off: the screen says so too.
    expect(find.byKey(const ValueKey('intercept-no-decider')), findsOneWidget);
    expect(find.text(t.interceptHeldNow(2)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('intercept-release-all')));
    await tester.pump();
    expect(_core.releases, 1);
    expect(find.text(t.interceptReleased(2)), findsOneWidget);
    capture.interceptOn = false;
  });

  testWidgets('a new rule from the editor: app, hosts, method, path and HTTPS only', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const InterceptScreen()));
    await tester.pump();
    expect(find.text(t.interceptNoRules), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('intercept-add-rule')));
    await tester.tap(find.byKey(const ValueKey('intercept-add-rule')));
    await tester.pumpAndSettle();
    expect(find.text(t.interceptNewRule), findsOneWidget);
    expect(find.byKey(const ValueKey('intercept-rule-delete')), findsNothing);
    // The app picked for capture is offered; "Any app" until it is chosen.
    await tester.tap(find.byKey(const ValueKey('intercept-app-com.bank.app')));
    await tester.enterText(find.byKey(const ValueKey('intercept-hosts')), 'api.bank.com, *.bank.com');
    await tester.enterText(find.byKey(const ValueKey('intercept-path')), 'v1/transfer');
    // A mask, then back to a start: the last choice counts.
    await tester.tap(find.byKey(const ValueKey('intercept-path-glob')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('intercept-path-prefix')));
    await tester.ensureVisible(find.byKey(const ValueKey('intercept-method-POST')));
    await tester.tap(find.byKey(const ValueKey('intercept-method-POST')));
    await tester.pump();
    expect(find.text(t.interceptAnyMethod), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('intercept-https-only')));
    await tester.tap(find.byKey(const ValueKey('intercept-https-only')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('intercept-rule-save')));
    await tester.pumpAndSettle();

    final r = capture.settings.interceptRules.single;
    expect(r.id, 1);
    expect(r.enabled, isTrue);
    expect(r.action, RuleAction.hold);
    expect(r.apps, ['com.bank.app']);
    expect(r.hosts, ['api.bank.com', '*.bank.com']);
    expect(r.path, const PathMatch(kind: PathMatchKind.prefix, pattern: '/v1/transfer'));
    expect(r.methods, ['POST']);
    expect(r.httpsOnly, isTrue);
    // The core has it, still off (not capturing).
    expect(_core.set.last.rules, [r]);
    expect(_core.set.last.enabled, isFalse);
    // Back on the list.
    expect(find.text(t.interceptNewRule), findsNothing);
    expect(find.text(ruleSummary(r)), findsOneWidget);
  });

  testWidgets('a rule edited keeps its id; its switch and Delete with Undo reach the core', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    capture.settings.interceptRules = [_rule];
    await tester.pumpWidget(_app(const InterceptScreen()));
    await tester.pump();
    // The rule's own switch.
    await tester.tap(find.byKey(const ValueKey('intercept-rule-switch-1')));
    await tester.pump();
    expect(capture.settings.interceptRules.single.enabled, isFalse);
    expect(_core.set.last.rules.single.enabled, isFalse);
    // Edit: Don't intercept, any app.
    await tester.tap(find.text(ruleSummary(_rule)));
    await tester.pumpAndSettle();
    expect(find.text(t.interceptEditRule), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('intercept-action-skip')));
    await tester.tap(find.byKey(const ValueKey('intercept-any-app')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('intercept-rule-save')));
    await tester.pumpAndSettle();
    final r = capture.settings.interceptRules.single;
    expect(r.id, 1);
    expect(r.enabled, isFalse);
    expect(r.action, RuleAction.skip);
    expect(r.apps, isEmpty);
    expect(r.hosts, ['api.bank.com']);
    expect(r.methods, ['POST']);
    // Delete, then Undo.
    await tester.tap(find.text(ruleSummary(r)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('intercept-rule-delete')));
    await tester.pumpAndSettle();
    expect(capture.settings.interceptRules, isEmpty);
    expect(_core.set.last.rules, isEmpty);
    expect(find.text(t.interceptRuleDeleted), findsOneWidget);
    await tester.tap(find.text(t.undo));
    await tester.pumpAndSettle();
    expect(capture.settings.interceptRules, [r]);
    expect(_core.set.last.rules, [r]);
  });

  testWidgets('with the whole phone captured a package can be named', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    capture.settings = AppSettings(captureWholePhone: true, firstRunDone: true);
    await tester.pumpWidget(_app(const InterceptRuleScreen()));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('intercept-package')), 'org.example.pay');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.byKey(const ValueKey('intercept-app-org.example.pay')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('intercept-rule-save')));
    await tester.pump();
    expect(capture.settings.interceptRules.single.apps, ['org.example.pay']);
    expect(capture.settings.interceptRules.single.hosts, isEmpty);
    expect(capture.settings.interceptRules.single.path, isNull);
    expect(capture.settings.interceptRules.single.methods, isEmpty);
  });

  testWidgets('a package typed but not added goes into the rule; "back" asks about it first', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    capture.settings = AppSettings(captureWholePhone: true, firstRunDone: true);
    await tester.pumpWidget(_app(Builder(
      builder: (c) => TextButton(
        onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const InterceptRuleScreen())),
        child: const Text('open'),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(InterceptRuleScreen), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('intercept-package')), 'org.example.pay');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(t.leaveEditTitle), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('leave-stay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('intercept-rule-save')));
    await tester.pumpAndSettle();
    expect(capture.settings.interceptRules.single.apps, ['org.example.pay']);
    expect(find.byType(InterceptRuleScreen), findsNothing);
  });

  testWidgets('the time to decide and the action when it runs out are kept and given to the core', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const InterceptScreen()));
    await tester.pump();
    expect(find.text(t.interceptSeconds(8)), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('intercept-auto-synthetic')));
    await tester.tap(find.byKey(const ValueKey('intercept-auto-synthetic')));
    await tester.pump();
    expect(capture.settings.interceptAutoAction, AutoAction.synthetic);
    expect(_core.set.last.autoAction, AutoAction.synthetic);
    // The slider dragged to its end: 120 s, the most.
    await tester.ensureVisible(find.byKey(const ValueKey('intercept-timer')));
    await tester.drag(find.byKey(const ValueKey('intercept-timer')), const Offset(2000, 0));
    await tester.pump();
    expect(capture.settings.interceptTimeoutS, interceptMaxTimeoutS);
    expect(_core.set.last.timeoutS, interceptMaxTimeoutS);
    expect(find.text(t.interceptSeconds(120)), findsOneWidget);
  });

  test('hosts and paths are put the way the core compares them', () {
    expect(normalizeHostPattern('https://API.Bank.com./v1/pay?x=1'), 'api.bank.com');
    expect(normalizeHostPattern('api.bank.com/v1'), 'api.bank.com');
    expect(normalizeHostPattern('user@api.bank.com:8443'), 'api.bank.com:8443');
    expect(normalizeHostPattern('*.bank.com'), '*.bank.com');
    expect(normalizeHostPattern('[::1]:8080'), '[::1]:8080');
    expect(normalizeHostPattern('http://[::1]/'), '[::1]');
    expect(normalizeHostPattern('fe80::1'), 'fe80::1');
    for (final bad in ['api.bank.com:', 'a.com:http', 'a.com:70000', 'https://', 'bank..com', 'банк.укр', '[::1', '[::1]x']) {
      expect(normalizeHostPattern(bad), isNull, reason: bad);
    }
    final p = parseHosts('https://bank.example.com, api.bank.com:, bank.example.com');
    expect(p.hosts, ['bank.example.com']);
    expect(p.bad, ['api.bank.com:']);

    expect(normalizePathPattern('v1/*/pay', PathMatchKind.glob), '/v1/*/pay');
    expect(normalizePathPattern('*/pay', PathMatchKind.glob), '*/pay');
    expect(normalizePathPattern('v1/pay', PathMatchKind.prefix), '/v1/pay');
    expect(normalizePathPattern('  ', PathMatchKind.prefix), '');
    expect(normalizePathPattern('*/pay', PathMatchKind.prefix), isNull);
    expect(normalizePathPattern('/v1/*', PathMatchKind.prefix), isNull);
  });

  testWidgets('a rule that can never match is not saved: the fields say why', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const InterceptRuleScreen()));
    await tester.pump();
    final save = find.byKey(const ValueKey('intercept-rule-save'));
    await tester.enterText(find.byKey(const ValueKey('intercept-hosts')), 'https://bank.example.com, api.bank.com:');
    await tester.pump();
    expect(find.text(t.interceptHostInvalid('api.bank.com:')), findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(find.byKey(const ValueKey('intercept-hosts')), 'https://bank.example.com');
    await tester.enterText(find.byKey(const ValueKey('intercept-path')), '*/pay');
    await tester.pump();
    expect(find.text(t.interceptPathPrefixStar), findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    // As a mask it is fine.
    await tester.tap(find.byKey(const ValueKey('intercept-path-glob')));
    await tester.pump();
    expect(find.text(t.interceptPathPrefixStar), findsNothing);
    await tester.tap(save);
    await tester.pumpAndSettle();
    final r = capture.settings.interceptRules.last;
    expect(r.hosts, ['bank.example.com']);
    expect(r.path, const PathMatch(kind: PathMatchKind.glob, pattern: '*/pay'));
  });

  test('why a change of a held request was not taken is said in the app\'s language', () {
    addTearDown(() => setLanguage('en'));
    setLanguage('uk');
    for (final e in [
      'The URL has spaces or control characters',
      'Only the path and query can change: the scheme, host and port stay',
      'Invalid URL',
      'Invalid method: "G T"',
      'Invalid header name: "a b"',
      'The value of header X-Id has a line break or NUL',
      'Invalid value of header X-Id',
    ]) {
      final said = t.heldInvalid(e);
      expect(said, isNot(contains(RegExp('Invalid|The |Only'))), reason: e);
      expect(said.contains('X-Id'), e.contains('X-Id'));
      expect(said.contains('a b'), e.contains('a b'));
    }
    expect(t.heldInvalid('something new'), contains('something new'));
  });

  test('a rule in one line', () {
    setLanguage('en');
    expect(ruleSummary(_rule), 'POST · api.bank.com · /v1/transfer…');
    expect(
      ruleSummary(const InterceptRule(id: 2, enabled: true, action: RuleAction.hold, apps: [], hosts: [], methods: [], httpsOnly: false)),
      t.interceptAnyHost,
    );
    expect(splitList(' a.com,*.b.com  c.com,, '), ['a.com', '*.b.com', 'c.com']);
    expect(nextRuleId(const [_rule]), 2);
    expect(activeHoldRules([_rule, copyRule(_rule, enabled: false)]), 1);
  });
}
