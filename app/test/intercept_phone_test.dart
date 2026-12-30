import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show PlatformInt64;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/body_file.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/intercept.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/compose.dart';
import 'package:netsieve/screens/flow_detail.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/held.dart';
import 'package:netsieve/widgets/pip_view.dart';

/// Intercept on the phone, stage 2: the held requests on top of Traffic, the decision bar of a
/// held request's screen, the composer for a held request, the quick rules and the floating
/// window. The core is a fake: it keeps the decisions it was given and answers as told.

const _app = AppInfo(uid: 10123, package: 'com.bank.app', label: 'Bank');

class _Core implements RustLibApi {
  /// The held list the core reports.
  List<HeldItem> held = [];
  final decisions = <(int, InterceptDecision)>[];

  /// The answer to a decision; Ok by default, and the request then leaves the list.
  DecideResult Function(int hid, InterceptDecision d) answer = (_, _) => const DecideResult(status: DecideStatus.ok);
  final details = <int, HeldDetail>{};
  final flows = <int, FlowDetail>{};
  final replays = <int>[];
  final sentFrom = <(ComposeRequest, int)>[];
  final set = <InterceptSettings>[];
  Completer<void>? gate;

  @override
  Future<InterceptState> crateApiInterceptList() async => InterceptState(
        enabled: set.isEmpty || set.last.enabled,
        generation: 100 + decisions.length,
        serverNowMs: DateTime.now().millisecondsSinceEpoch,
        held: held,
        observed: true,
        phoneObserving: true,
        webObserving: false,
      );

  @override
  Future<DecideResult> crateApiInterceptDecide({required PlatformInt64 hid, required InterceptDecision decision}) async {
    decisions.add((hid.toInt(), decision));
    // A decision that takes its time, when a test holds it back.
    if (gate != null) await gate!.future;
    final r = answer(hid.toInt(), decision);
    if (r.status != DecideStatus.invalid && decision.kind != DecisionKind.extend) {
      held = [for (final h in held) if (h.hid != hid) h];
    }
    return r;
  }

  @override
  Future<HeldDetail> crateApiInterceptHeldDetail({required PlatformInt64 hid}) async {
    final d = details[hid.toInt()];
    if (d == null) throw Exception('the request is no longer held');
    return d;
  }

  @override
  Future<FlowDetail?> crateApiGetFlow({required PlatformInt64 id}) async => flows[id.toInt()];

  @override
  Future<BodyView?> crateApiGetBody({required PlatformInt64 id, required bool response, required bool decode}) async => null;

  @override
  Future<PlatformInt64> crateApiReplayFlow({required PlatformInt64 id}) async {
    replays.add(id.toInt());
    return 900;
  }

  @override
  Future<PlatformInt64> crateApiSendRequestFrom({required ComposeRequest request, required PlatformInt64 source}) async {
    sentFrom.add((request, source.toInt()));
    return 901;
  }

  @override
  Future<void> crateApiInterceptSetSettings({required InterceptSettings settings}) async => set.add(settings);

  @override
  void crateApiInterceptHeartbeat() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

final _core = _Core();

Widget _app0(Widget home) => MaterialApp(theme: appTheme(Brightness.light), home: home);

/// A held request, its deadline [leftMs] from now.
HeldItem _held(int hid, {int flowId = 0, String method = 'POST', String url = 'https://api.bank.com/v1/transfer?id=7', int leftMs = 5800}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return HeldItem(
    hid: hid,
    flowId: flowId == 0 ? hid + 100 : flowId,
    method: method,
    url: url,
    host: 'api.bank.com',
    app: _app,
    createdMs: now - 2000,
    deadlineMs: now + leftMs,
    autoAction: AutoAction.forward,
    bodySize: 12,
    protocol: 'HTTP/2',
  );
}

FlowDetail _flow(int id,
        {HoldInfo? hold, InterceptTrace? trace, String state = 'active', String url = 'https://api.bank.com/v1/transfer?id=7', bool truncated = false}) =>
    FlowDetail(
      summary: FlowSummary(
        id: id,
        startedMs: DateTime.now().millisecondsSinceEpoch - 2000,
        protocol: 'HTTP/2',
        scheme: 'https',
        method: 'POST',
        host: 'api.bank.com',
        port: 443,
        path: url.substring(url.indexOf('/', 8)),
        requestSize: 12,
        responseSize: 0,
        state: state,
        app: _app,
        pinned: false,
        hold: hold,
      ),
      url: url,
      httpVersion: 'HTTP/2',
      clientAddr: '10.0.0.2:51234',
      serverAddr: '93.184.216.34:443',
      requestHeaders: const [Header(name: 'content-type', value: 'application/json')],
      responseHeaders: const [],
      requestBodyTruncated: truncated,
      responseBodyTruncated: false,
      wsMessages: const [],
      intercept: trace,
    );

HeldDetail _heldDetail(int hid, {required String url, required Uint8List body, List<Header> headers = const []}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return HeldDetail(
    hid: hid,
    flowId: hid + 100,
    method: 'POST',
    url: url,
    headers: headers,
    body: body,
    httpVersion: 'HTTP/2',
    websocket: false,
    app: _app,
    createdMs: now - 1000,
    deadlineMs: now + 7000,
    serverNowMs: now,
    autoAction: AutoAction.forward,
  );
}

/// The held list as the capture has it, and the core's the same.
void _hold(List<HeldItem> items) {
  _core.held = items;
  capture.interceptState = InterceptState(
    enabled: true,
    generation: 1,
    serverNowMs: DateTime.now().millisecondsSinceEpoch,
    held: items,
    observed: true,
    phoneObserving: true,
    webObserving: false,
  );
  capture.filterChanged();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _core);

  final hostCalls = <MethodCall>[];
  // What the host answers, by method.
  final hostSays = <String, Object?>{};

  setUp(() {
    hostCalls.clear();
    hostSays.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async {
        hostCalls.add(call);
        return call.method == 'listApps' ? <Object>[] : hostSays[call.method];
      },
    );
    setLanguage('en');
    _core
      ..held = []
      ..decisions.clear()
      ..answer = ((_, _) => const DecideResult(status: DecideStatus.ok))
      ..details.clear()
      ..flows.clear()
      ..replays.clear()
      ..sentFrom.clear()
      ..set.clear();
    capture.debugSaveSettings = () async {};
    capture.settings = AppSettings(onlyApps: ['com.bank.app'], firstRunDone: true);
    capture.running = true;
    capture.interceptOn = true;
    capture.heldCount = 0;
    capture.interceptState = null;
    capture.pip = false;
    capture.pipStashed = false;
    capture.debugSetFlows([]);
  });

  Widget section() => _app0(Scaffold(body: ListenableBuilder(listenable: capture, builder: (_, _) => HeldSection())));

  testWidgets('the held section lists each request with its countdown, Let through and Drop', (tester) async {
    _hold([_held(1), _held(2, method: 'GET', url: 'https://api.bank.com/v1/balance')]);
    await tester.pumpWidget(section());
    expect(find.text(t.heldSection(2)), findsOneWidget);
    expect(find.text('POST'), findsOneWidget);
    expect(find.text('GET'), findsOneWidget);
    expect(find.text('/v1/balance'), findsOneWidget);
    expect(find.text('api.bank.com'), findsNWidgets(2));
    // The ring shows the seconds left: 6, or a little less on a busy computer (real time counts).
    expect(find.descendant(of: find.byKey(const ValueKey('held-row-1')), matching: find.textContaining(RegExp(r'^[3-6]$'))), findsOneWidget);
    // Several held: "Let all through" too.
    expect(find.byKey(const ValueKey('held-release-all')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('held-forward-1')));
    await tester.pump();
    expect(_core.decisions.last.$1, 1);
    expect(_core.decisions.last.$2.kind, DecisionKind.forward);
    expect(_core.decisions.last.$2.edited, isNull);
    // The list is read again at once: the request is gone from it.
    await tester.pump();
    expect(find.byKey(const ValueKey('held-row-1')), findsNothing);
    expect(find.text(t.heldSection(1)), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('held-drop-2')));
    await tester.pump();
    await tester.pump();
    expect(_core.decisions.last.$1, 2);
    expect(_core.decisions.last.$2.kind, DecisionKind.synthetic);
    expect(_core.decisions.last.$2.synthetic, isNull);
    expect(find.byKey(const ValueKey('held-section')), findsNothing);
  });

  testWidgets('a row decided elsewhere first says who decided and what came of it', (tester) async {
    _hold([_held(3)]);
    _core.answer = (_, _) => const DecideResult(status: DecideStatus.alreadyDecided, decidedBy: DecidedBy.web, outcome: HoldOutcome.modified);
    await tester.pumpWidget(section());
    await tester.tap(find.byKey(const ValueKey('held-forward-3')));
    await tester.pump();
    expect(find.text('${t.heldOutcomeModified} · ${t.heldDecidedWeb}'), findsOneWidget);
  });

  testWidgets('a double tap on a row sends one decision and says nothing about the second', (tester) async {
    _hold([_held(4)]);
    final gate = _core.gate = Completer<void>();
    addTearDown(() => _core.gate = null);
    await tester.pumpWidget(section());
    // Two taps before the first answer: the second is not sent, and no "already decided" shows.
    await tester.tap(find.byKey(const ValueKey('held-forward-4')));
    await tester.tap(find.byKey(const ValueKey('held-forward-4')), warnIfMissed: false);
    gate.complete();
    await tester.pump();
    await tester.pump();
    expect(_core.decisions, hasLength(1));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a row already decided on this phone says nothing', (tester) async {
    _hold([_held(4)]);
    _core.answer = (_, _) => const DecideResult(status: DecideStatus.alreadyDecided, decidedBy: DecidedBy.phone, outcome: HoldOutcome.forwarded);
    await tester.pumpWidget(section());
    await tester.tap(find.byKey(const ValueKey('held-forward-4')));
    await tester.pump();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('the row buttons wait while a decision is on its way', (tester) async {
    _hold([_held(4)]);
    await tester.pumpWidget(section());
    final gate = _core.gate = Completer<void>();
    addTearDown(() => _core.gate = null);
    final f = capture.decideHeld(4, forwardDecision());
    await tester.pump();
    IconButton button(String key) => tester.widget<IconButton>(find.byKey(ValueKey(key)));
    expect(capture.isDecidingHeld(4), isTrue);
    expect(button('held-forward-4').onPressed, isNull);
    expect(button('held-drop-4').onPressed, isNull);
    // The floating window's twin gets the same answer, not a second decision.
    final again = capture.onPipAction('drop:4');
    gate.complete();
    expect((await f).status, DecideStatus.ok);
    expect((await again)!.status, DecideStatus.ok);
    expect(_core.decisions, hasLength(1));
    expect(capture.isDecidingHeld(4), isFalse);
  });

  testWidgets('the Overview shows two held requests and leads to all of them', (tester) async {
    _hold([_held(1), _held(2), _held(3)]);
    var opened = 0;
    await tester.pumpWidget(_app0(Scaffold(
      body: ListenableBuilder(listenable: capture, builder: (_, _) => HeldSection(max: 2, onViewAll: () => opened++)),
    )));
    expect(find.byType(HeldRow), findsNWidgets(2));
    await tester.tap(find.text(t.viewAll('3')));
    expect(opened, 1);
  });

  group('the decision bar of a held request', () {
    Future<void> open(WidgetTester tester, {int hid = 5}) async {
      final item = _held(hid);
      _core.flows[item.flowId.toInt()] =
          _flow(item.flowId.toInt(), hold: HoldInfo(hid: hid, deadlineMs: item.deadlineMs, autoAction: AutoAction.forward));
      _hold([item]);
      await tester.pumpWidget(_app0(FlowDetailScreen(id: item.flowId.toInt())));
      await tester.pump();
      await tester.pump();
    }

    /// The core's record of the flow once the hold is over.
    void decided(int hid, HoldOutcome outcome, DecidedBy by, {int? status}) {
      final id = hid + 100;
      _core.flows[id] = _flow(id,
          state: 'done', trace: InterceptTrace(outcome: outcome, decidedBy: by, heldMs: 3000, syntheticStatus: status));
    }

    testWidgets('Let through: the bar then says it went through', (tester) async {
      await open(tester);
      expect(find.byKey(const ValueKey('hold-bar')), findsOneWidget);
      expect(find.text(t.heldBadge), findsOneWidget);
      expect(find.text(t.heldAutoForwardIn(6)), findsOneWidget);
      decided(5, HoldOutcome.forwarded, DecidedBy.phone);
      await tester.tap(find.byKey(const ValueKey('hold-forward')));
      await tester.pump();
      await tester.pump();
      expect(_core.decisions.single.$2.kind, DecisionKind.forward);
      expect(find.byKey(const ValueKey('hold-bar')), findsNothing);
      expect(find.byKey(const ValueKey('hold-resolved')), findsOneWidget);
      expect(find.text(t.heldOutcomeForwarded), findsOneWidget);
      // Ours: no "decided on the phone" line.
      expect(find.byKey(const ValueKey('hold-by')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the main button is the widest, and the words have the room the padding took', (tester) async {
      await open(tester);
      Size size(String key) => tester.getSize(find.byKey(ValueKey(key)));
      expect(size('hold-forward').width, greaterThan(size('hold-edit').width));
      expect(size('hold-edit').width, moreOrLessEquals(size('hold-drop').width, epsilon: 0.1));
      final button = tester.widget<ButtonStyleButton>(find.byKey(const ValueKey('hold-forward')));
      expect(button.style!.padding!.resolve({}), const EdgeInsets.symmetric(horizontal: 8));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('AlreadyDecided: the web page came first, the bar says what it did', (tester) async {
      await open(tester);
      _core.answer = (_, _) => const DecideResult(status: DecideStatus.alreadyDecided, decidedBy: DecidedBy.web, outcome: HoldOutcome.synthetic);
      await tester.tap(find.byKey(const ValueKey('hold-drop')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('hold-resolved')), findsOneWidget);
      expect(find.text(t.heldOutcomeSynthetic(502)), findsOneWidget);
      expect(find.text(t.heldDecidedWeb), findsOneWidget);
      expect(find.byKey(const ValueKey('hold-send-anyway')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Gone: the app left; Send anyway sends it from HttpSapsan', (tester) async {
      await open(tester);
      _core.answer = (_, _) => const DecideResult(status: DecideStatus.gone, decidedBy: DecidedBy.system);
      await tester.tap(find.byKey(const ValueKey('hold-forward')));
      await tester.pump();
      await tester.pump();
      expect(find.text(t.heldOutcomeGone), findsOneWidget);
      expect(find.text(t.heldGoneText), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hold-send-anyway')));
      await tester.pump();
      expect(_core.replays, [105]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Send anyway goes once on a double tap', (tester) async {
      await open(tester);
      _core.answer = (_, _) => const DecideResult(status: DecideStatus.gone, decidedBy: DecidedBy.system);
      await tester.tap(find.byKey(const ValueKey('hold-forward')));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('hold-send-anyway')));
      await tester.tap(find.byKey(const ValueKey('hold-send-anyway')), warnIfMissed: false);
      await tester.pump();
      expect(_core.replays, [105]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Send anyway with a body cut at the limit asks first', (tester) async {
      await open(tester);
      _core.flows[105] = _flow(105,
          truncated: true, trace: const InterceptTrace(outcome: HoldOutcome.clientGone, decidedBy: DecidedBy.system, heldMs: 3000));
      _core.answer = (_, _) => const DecideResult(status: DecideStatus.gone, decidedBy: DecidedBy.system);
      await tester.tap(find.byKey(const ValueKey('hold-forward')));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('hold-send-anyway')));
      await tester.pumpAndSettle();
      expect(find.text(t.heldTruncatedText), findsOneWidget);
      // Cancel: nothing goes, and the button works again.
      await tester.tap(find.text(t.cancel));
      await tester.pumpAndSettle();
      expect(_core.replays, isEmpty);
      await tester.tap(find.byKey(const ValueKey('hold-send-anyway')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hold-send-truncated')));
      await tester.pump();
      expect(_core.replays, [105]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('decided in the web page while the screen is open: the bar follows without an error', (tester) async {
      await open(tester);
      decided(5, HoldOutcome.synthetic, DecidedBy.web, status: 503);
      _hold([]);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('hold-bar')), findsNothing);
      expect(find.text(t.heldOutcomeSynthetic(503)), findsOneWidget);
      expect(find.text(t.heldDecidedWeb), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the timer let it through: said as such', (tester) async {
      await open(tester);
      decided(5, HoldOutcome.autoForwarded, DecidedBy.timer);
      _hold([]);
      await tester.pump();
      await tester.pump();
      expect(find.text(t.heldOutcomeAutoForwarded), findsOneWidget);
      expect(find.byKey(const ValueKey('hold-by')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('+15 s and Close the connection from the menu', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('hold-menu')));
      await tester.pumpAndSettle();
      expect(find.text(t.heldExtendHint), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hold-extend')));
      await tester.pumpAndSettle();
      expect(_core.decisions.single.$2.kind, DecisionKind.extend);
      expect(_core.decisions.single.$2.extendS, heldExtendSeconds);
      // Still held.
      expect(find.byKey(const ValueKey('hold-bar')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hold-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hold-abort')));
      await tester.pumpAndSettle();
      expect(_core.decisions.last.$2.kind, DecisionKind.abort);
      expect(find.text(t.heldOutcomeAborted), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets("Don't hold this host: a Don't-intercept rule, and the request goes on", (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('hold-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hold-skip-host')));
      await tester.pumpAndSettle();
      final rule = capture.settings.interceptRules.single;
      expect(rule.action, RuleAction.skip);
      expect(rule.enabled, isTrue);
      expect(rule.hosts, ['api.bank.com']);
      expect(rule.path, isNull);
      expect(rule.apps, isEmpty);
      expect(rule.methods, isEmpty);
      // The core has the rule, and the request was let through unchanged.
      expect(_core.set.last.rules.single, rule);
      expect(_core.decisions.single.$2.kind, DecisionKind.forward);
      expect(_core.decisions.single.$2.edited, isNull);
      expect(find.text(t.heldRuleAdded('api.bank.com')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets("Don't hold this path: the path without its query, as an exact mask", (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('hold-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hold-skip-path')));
      await tester.pumpAndSettle();
      final rule = capture.settings.interceptRules.single;
      expect(rule.action, RuleAction.skip);
      expect(rule.hosts, ['api.bank.com']);
      expect(rule.path, const PathMatch(kind: PathMatchKind.glob, pattern: '/v1/transfer'));
      expect(_core.decisions.single.$2.kind, DecisionKind.forward);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('a path with a star offers no Don\'t hold this path (the mask would be wider)', (tester) async {
    final item = _held(6, url: 'https://api.bank.com/api/v1/*/export');
    _core.flows[item.flowId.toInt()] = _flow(item.flowId.toInt(),
        url: 'https://api.bank.com/api/v1/*/export',
        hold: HoldInfo(hid: 6, deadlineMs: item.deadlineMs, autoAction: AutoAction.forward));
    _hold([item]);
    await tester.pumpWidget(_app0(FlowDetailScreen(id: item.flowId.toInt())));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('hold-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('hold-skip-host')), findsOneWidget);
    expect(find.byKey(const ValueKey('hold-skip-path')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  test('a quick rule for a path is never a wildcard', () {
    expect(canSkipPath('/v1/transfer'), isTrue);
    expect(canSkipPath('/api/v1/*/export'), isFalse);
    expect(() => skipRuleFor(id: 1, host: 'a.com', path: '/a/*'), throwsArgumentError);
  });

  test('a quick rule is not added twice', () async {
    _core.held = [_held(1), _held(2)];
    await capture.skipHeld(hid: 1, host: 'API.bank.com');
    await capture.skipHeld(hid: 2, host: 'api.bank.com');
    expect(capture.settings.interceptRules, hasLength(1));
    expect(capture.settings.interceptRules.single.hosts, ['api.bank.com']);
    expect(_core.decisions.map((d) => d.$1), [1, 2]);
  });

  test('paths and URLs of held requests', () {
    expect(urlPath('https://a.com/v1/pay?x=1#f'), '/v1/pay');
    expect(urlPath('https://a.com'), '/');
    expect(urlPath('https://a.com?x=1'), '/');
    expect(pathWithQuery('https://a.com/v1/pay?x=1'), '/v1/pay?x=1');
    expect(pathWithQuery('https://a.com?x=1'), '/?x=1');
    expect(pathWithQuery('https://a.com'), '/');
  });

  group('the composer for a held request', () {
    // A raw query the composer would write differently if it rebuilt it ("%20" as "+").
    const url = 'https://api.bank.com/v1/pay?q=hello%20world&sig=AbC';

    Future<HoldOutcome?> Function() openComposer(WidgetTester tester, HeldDetail hd) {
      HoldOutcome? result;
      var done = false;
      return () async {
        await tester.pumpWidget(_app0(Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<HoldOutcome>(MaterialPageRoute(builder: (_) => ComposeScreen.held(held: hd)));
                  done = true;
                },
                child: const Text('open'),
              ),
            ),
          ),
        )));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        return done ? result : null;
      };
    }

    Future<void> tall(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400 * 2);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
    }

    testWidgets('a binary body goes out byte for byte; an unchanged URL goes out as it came', (tester) async {
      await tall(tester);
      final bin = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x00, 0xff, 0xfe, 0x80, 0x0d, 0x0a]);
      final hd = _heldDetail(7, url: url, body: bin, headers: const [Header(name: 'content-type', value: 'application/octet-stream')]);
      _hold([_held(7, url: url)]);
      await openComposer(tester, hd)();
      expect(find.text(t.heldBadge), findsOneWidget);
      expect(find.text(t.send), findsNothing);
      expect(find.text(t.binaryBody('10 B')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('compose-held-edit')));
      await tester.pumpAndSettle();
      final d = _core.decisions.single.$2;
      expect(d.kind, DecisionKind.forward);
      expect(d.edited!.url, url);
      expect(d.edited!.body, bin);
      expect(d.edited!.method, 'POST');
      expect(d.edited!.headers.map((h) => '${h.name}: ${h.value}'), ['content-type: application/octet-stream']);
      // Ok closes the composer.
      expect(find.byKey(const ValueKey('compose-held-bar')), findsNothing);
    });

    testWidgets('an edited query parameter rebuilds the URL', (tester) async {
      await tall(tester);
      final hd = _heldDetail(8, url: url, body: Uint8List.fromList(utf8.encode('{"a":1}')));
      _hold([_held(8, url: url)]);
      await openComposer(tester, hd)();
      await tester.enterText(find.widgetWithText(TextField, 'AbC'), 'XyZ');
      await tester.tap(find.byKey(const ValueKey('compose-held-edit')));
      await tester.pumpAndSettle();
      final e = _core.decisions.single.$2.edited!;
      expect(e.url, isNot(url));
      expect(e.url, startsWith('https://api.bank.com/v1/pay?'));
      expect(e.url, contains('sig=XyZ'));
      expect(utf8.decode(e.body), '{"a":1}');
    });

    testWidgets('Let through unchanged and Drop send no edit', (tester) async {
      await tall(tester);
      final hd = _heldDetail(9, url: url, body: Uint8List(0));
      _hold([_held(9, url: url)]);
      await openComposer(tester, hd)();
      await tester.tap(find.byKey(const ValueKey('compose-held-forward')));
      await tester.pumpAndSettle();
      expect(_core.decisions.single.$2.kind, DecisionKind.forward);
      expect(_core.decisions.single.$2.edited, isNull);

      _core.decisions.clear();
      _hold([_held(9, url: url)]);
      await openComposer(tester, hd)();
      await tester.tap(find.byKey(const ValueKey('compose-held-drop')));
      await tester.pumpAndSettle();
      expect(_core.decisions.single.$2.kind, DecisionKind.synthetic);
    });

    testWidgets('an invalid edit keeps the composer open with the reason', (tester) async {
      await tall(tester);
      final hd = _heldDetail(10, url: url, body: Uint8List(0));
      _hold([_held(10, url: url)]);
      _core.answer = (_, _) => const DecideResult(status: DecideStatus.invalid, error: 'Invalid header name');
      await openComposer(tester, hd)();
      await tester.tap(find.byKey(const ValueKey('compose-held-edit')));
      await tester.pumpAndSettle();
      expect(find.text(t.heldInvalid('Invalid header name')), findsOneWidget);
      expect(find.byKey(const ValueKey('compose-held-bar')), findsOneWidget);
    });

    testWidgets('the app left meanwhile: Send anyway sends the edited request with the flow as its source', (tester) async {
      await tall(tester);
      final bin = Uint8List.fromList([0, 1, 2, 0xff]);
      final hd = _heldDetail(11, url: url, body: bin);
      _hold([_held(11, url: url)]);
      _core.answer = (_, _) => const DecideResult(status: DecideStatus.gone, decidedBy: DecidedBy.system);
      await openComposer(tester, hd)();
      await tester.tap(find.byKey(const ValueKey('compose-held-edit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('compose-held-end')), findsOneWidget);
      expect(find.text(t.heldGoneText), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('compose-held-send')));
      await tester.pump();
      final (req, source) = _core.sentFrom.single;
      expect(source, 111);
      expect(req.url, url);
      expect(req.body, bin);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a multipart form: an edited field goes out in a valid form', (tester) async {
      await tall(tester);
      final body = Uint8List.fromList([
        ...utf8.encode('--orig\r\nContent-Disposition: form-data; name="amount"\r\n\r\n10\r\n'),
        ...utf8.encode('--orig\r\nContent-Disposition: form-data; name="doc"; filename="a.bin"\r\n\r\n'),
        0x00, 0xff, 0x10,
        ...utf8.encode('\r\n--orig--\r\n'),
      ]);
      final hd = _heldDetail(12,
          url: url, body: body, headers: const [Header(name: 'content-type', value: 'multipart/form-data; boundary=orig')]);
      _hold([_held(12, url: url)]);
      await openComposer(tester, hd)();
      expect(find.text('a.bin'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, '10'), '9999');
      await tester.tap(find.byKey(const ValueKey('compose-held-edit')));
      await tester.pumpAndSettle();
      final e = _core.decisions.single.$2.edited!;
      final ct = e.headers.firstWhere((h) => h.name.toLowerCase() == 'content-type').value;
      final parts = parseMultipart(Uint8List.fromList(e.body), ct)!;
      expect(parts.map((p) => p.name), ['amount', 'doc']);
      expect(utf8.decode(parts[0].body), '9999');
      expect(parts[1].body, [0x00, 0xff, 0x10]);
      expect(e.url, url);
    });
  });

  group('the composer for a held multipart form', () {
    const url = 'https://api.bank.com/v1/upload';
    // A preamble, a part header the form does not keep, a quoted boundary and an epilogue: all of
    // it goes out as it came while the fields are not touched.
    final body = Uint8List.fromList([
      ...utf8.encode('preamble\r\n'),
      ...utf8.encode('--orig\r\nContent-Disposition: form-data; name="amount"\r\nContent-Transfer-Encoding: 8bit\r\n\r\n10\r\n'),
      ...utf8.encode('--orig\r\nContent-Disposition: form-data; name="doc"; filename="a.bin"\r\nContent-Type: application/octet-stream\r\n\r\n'),
      0x00, 0xff, 0x10,
      ...utf8.encode('\r\n--orig--\r\nepilogue'),
    ]);
    const ct = 'multipart/form-data; boundary="orig"; charset=utf-8';

    Future<void> openIt(WidgetTester tester, int hid) async {
      tester.view.physicalSize = const Size(1080, 2400 * 2);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      final hd = _heldDetail(hid, url: url, body: body, headers: const [
        Header(name: 'content-type', value: ct),
        Header(name: 'authorization', value: 'Bearer a'),
      ]);
      _hold([_held(hid, url: url)]);
      await tester.pumpWidget(_app0(ComposeScreen.held(held: hd)));
      await tester.pump();
    }

    String header(EditedRequest e, String name) => e.headers.firstWhere((h) => h.name.toLowerCase() == name).value;

    testWidgets('untouched: the body and its Content-Type go out as they came', (tester) async {
      await openIt(tester, 20);
      expect(find.text('a.bin'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('compose-held-edit')));
      await tester.pump();
      final e = _core.decisions.single.$2.edited!;
      expect(e.body, body);
      expect(header(e, 'content-type'), ct);
      expect(e.url, url);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('only a header edited: the body still goes byte for byte', (tester) async {
      await openIt(tester, 21);
      await tester.enterText(find.widgetWithText(TextField, 'Bearer a'), 'Bearer b');
      await tester.tap(find.byKey(const ValueKey('compose-held-edit')));
      await tester.pump();
      final e = _core.decisions.single.$2.edited!;
      expect(e.body, body);
      expect(header(e, 'content-type'), ct);
      expect(header(e, 'authorization'), 'Bearer b');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a field edited: a new form with a boundary of its own', (tester) async {
      await openIt(tester, 22);
      await tester.enterText(find.widgetWithText(TextField, '10'), '11');
      await tester.tap(find.byKey(const ValueKey('compose-held-edit')));
      await tester.pump();
      final e = _core.decisions.single.$2.edited!;
      final type = header(e, 'content-type');
      expect(type, isNot(ct));
      final parts = parseMultipart(Uint8List.fromList(e.body), type)!;
      expect(parts.map((p) => p.name), ['amount', 'doc']);
      expect(utf8.decode(parts[0].body), '11');
      expect(parts[1].body, [0x00, 0xff, 0x10]);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('the composer countdown follows +15 s made elsewhere', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final hd = _heldDetail(23, url: 'https://api.bank.com/v1/pay', body: Uint8List(0));
    _hold([_held(23, leftMs: 6800)]);
    await tester.pumpWidget(_app0(ComposeScreen.held(held: hd)));
    await tester.pump();
    Finder ring(String s) => find.descendant(of: find.byKey(const ValueKey('compose-held-ring')), matching: find.text(s));
    expect(ring('7'), findsOneWidget);
    // The web page added 15 s: the held list has the new deadline.
    _hold([_held(23, leftMs: 21800)]);
    await tester.pump();
    expect(ring('22'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  group('time and changes of a held request', () {
    const url = 'https://api.bank.com/v1/pay?a=1';

    Future<void> open(WidgetTester tester, int hid) async {
      tester.view.physicalSize = const Size(1080, 2400 * 2);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      _hold([_held(hid, url: url, leftMs: 6800)]);
      await tester.pumpWidget(_app0(ComposeScreen.held(held: _heldDetail(hid, url: url, body: Uint8List(0)))));
      await tester.pump();
    }

    testWidgets('+15 s in the editor gives more time and keeps what was typed', (tester) async {
      await open(tester, 31);
      _core.answer = (_, d) {
        final item = _held(31, url: url, leftMs: 21800);
        // The held list has the new deadline too, as the core's does.
        if (d.kind == DecisionKind.extend) _core.held = [item];
        return DecideResult(status: DecideStatus.ok, deadlineMs: item.deadlineMs);
      };
      await tester.enterText(find.widgetWithText(TextField, '1'), '2');
      await tester.tap(find.byKey(const ValueKey('compose-held-extend')));
      await tester.pump();
      await tester.pump();
      expect(_core.decisions.single.$2.kind, DecisionKind.extend);
      expect(find.descendant(of: find.byKey(const ValueKey('compose-held-ring')), matching: find.text('22')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('compose-held-edit')));
      await tester.pump();
      expect(_core.decisions.last.$2.edited!.url, endsWith('?a=2'));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the time ran out: said what became of it and that the changes are still here', (tester) async {
      await open(tester, 32);
      await tester.enterText(find.widgetWithText(TextField, '1'), '2');
      _core.flows[132] =
          _flow(132, state: 'done', trace: const InterceptTrace(outcome: HoldOutcome.autoForwarded, decidedBy: DecidedBy.timer, heldMs: 8000));
      _hold([]);
      await tester.pump();
      await tester.pump();
      expect(find.textContaining(t.heldOutcomeAutoForwarded), findsOneWidget);
      expect(find.text(t.heldEditsKept), findsOneWidget);
      expect(find.byKey(const ValueKey('compose-held-extend')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('compose-held-send')));
      await tester.pump();
      expect(_core.sentFrom.single.$1.url, endsWith('?a=2'));
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the floating window', () {
    testWidgets('shows the oldest held request with its seconds and how many more wait', (tester) async {
      await tester.pumpWidget(_app0(SizedBox(
        width: 130,
        height: 231,
        child: PipView(flows: const [], live: true, held: [_held(1, url: 'https://api.bank.com/v1/transfer?id=7'), _held(2)]),
      )));
      expect(find.byKey(const ValueKey('pip-held')), findsOneWidget);
      expect(find.text('/v1/transfer'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      expect(find.text(t.interceptSeconds(6)), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('fits a narrow window with many requests, and shows the end of a long path', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final now = DateTime.now().millisecondsSinceEpoch;
      FlowSummary flow(int i, {int? status = 200, String path = '/v1/cart', String method = 'GET', String state = 'done'}) => FlowSummary(
            id: i,
            startedMs: now,
            protocol: 'HTTP/2',
            scheme: 'https',
            method: method,
            host: 'api.example.com',
            port: 443,
            path: path,
            status: status,
            requestSize: 0,
            responseSize: 0,
            state: state,
            pinned: false,
          );
      await tester.pumpWidget(_app0(Center(
        child: SizedBox(
          width: 118,
          height: 210,
          child: PipView(live: true, flows: [
            for (var i = 0; i < 2400; i++) flow(i, status: i % 3 == 0 ? 404 : 200),
            flow(2401, status: null, path: '', method: ''),
            flow(2402, path: '/api/v2/users/42/orders?page=1'),
            flow(2403, status: null, state: 'error', path: '/lost'),
          ]),
        ),
      )));
      expect(find.text('…/42/orders'), findsOneWidget);
      expect(find.text('api.example.com'), findsOneWidget);
      expect(find.text('2403'), findsOneWidget);
      // Under its count and in its row, a word like the status codes beside it.
      expect(find.text('ERR'), findsNWidgets(2));
      // The graph comes with the first request; before it there is no line.
      expect(find.byKey(const ValueKey('pip-pace')), findsOneWidget);
      await tester.pumpWidget(_app0(const Center(child: SizedBox(width: 118, height: 210, child: PipView(live: true, flows: [])))));
      expect(find.byKey(const ValueKey('pip-pace')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    test("its buttons decide on the request it shows, and Android is told which one that is", () async {
      _core.held = [_held(4), _held(6)];
      final r = await capture.onPipAction('forward:4');
      expect(r!.status, DecideStatus.ok);
      expect(_core.decisions.single, isA<(int, InterceptDecision)>());
      expect(_core.decisions.single.$1, 4);
      expect(_core.decisions.single.$2.kind, DecisionKind.forward);
      // The list read again: the window now shows the next one.
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(hostCalls.where((c) => c.method == 'setPipHeld').last.arguments, {'hid': 6});
      await capture.onPipAction('drop:6');
      expect(_core.decisions.last.$1, 6);
      expect(_core.decisions.last.$2.kind, DecisionKind.synthetic);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(hostCalls.where((c) => c.method == 'setPipHeld').last.arguments, {'hid': null});
    });
  });

  testWidgets('The small window draws nothing while nothing changes', (tester) async {
    for (final held in [<HeldItem>[], [_held(1)]]) {
      await tester.pumpWidget(_app0(Center(child: SizedBox(width: 118, height: 210, child: PipView(live: true, flows: const [], held: held)))));
      await tester.pump(const Duration(milliseconds: 20));
      expect(tester.binding.hasScheduledFrame, isFalse, reason: '$held');
    }
    await tester.pumpWidget(const SizedBox());
  });

  group('held requests in notifications', () {
    test('on while intercept is on; the floating window then leaves them out', () async {
      hostSays['holdNotificationsShown'] = true;
      _hold([_held(4)]);
      // Any decision reads the list again: the window is told about the held one.
      await capture.onPipAction('forward:99');
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(hostCalls.where((c) => c.method == 'setPipHeld').last.arguments, {'hid': 4});
      await capture.setHoldNotify(true);
      expect(capture.settings.holdNotify, isTrue);
      expect(hostCalls.where((c) => c.method == 'setHoldNotifications').last.arguments, {'on': true});
      expect(capture.holdsInNotifications, isTrue);
      expect(hostCalls.where((c) => c.method == 'setPipHeld').last.arguments, {'hid': null});
      // Intercept off: nothing to show.
      await capture.setInterceptEnabled(false);
      await Future<void>.delayed(Duration.zero);
      expect(hostCalls.where((c) => c.method == 'setHoldNotifications').last.arguments, {'on': false});
      await capture.setHoldNotify(false);
      expect(capture.holdsInNotifications, isFalse);
    });

    test('one that cannot pop up leaves them to the floating window', () async {
      hostSays['holdNotificationsShown'] = false;
      hostSays['notificationsAllowed'] = false;
      _hold([_held(4)]);
      await capture.setHoldNotify(true);
      expect(hostCalls.map((c) => c.method), contains('requestNotifications'));
      expect(capture.holdsInNotifications, isFalse);
      expect(capture.holdNotifyBlocked, isTrue);
      // Allowed in the system's prompt: known on the return to the app.
      hostSays['holdNotificationsShown'] = true;
      capture.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(capture.holdsInNotifications, isTrue);
      await capture.setHoldNotify(false);
    });

    testWidgets('Edit in the notification opens the request with its editor', (tester) async {
      final item = _held(8);
      _core.flows[108] = _flow(108, hold: HoldInfo(hid: 8, deadlineMs: item.deadlineMs, autoAction: AutoAction.forward));
      _core.details[8] = _heldDetail(8, url: item.url, body: Uint8List.fromList([123, 125]));
      _hold([item]);
      await tester.pumpWidget(_app0(const HomeScreen()));
      await tester.pump();
      Future<void> asked({required int hid, required bool edit}) async {
        hostSays['takeOpenHold'] = {'hid': hid, 'edit': edit};
        await capture.openHoldIfAsked();
        hostSays.remove('takeOpenHold');
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
      }

      await asked(hid: 8, edit: true);
      expect(find.byType(ComposeScreen), findsOneWidget);
      // Again while it is being edited: the same editor, not a second one over the changes.
      await asked(hid: 8, edit: true);
      expect(find.byType(ComposeScreen, skipOffstage: false), findsOneWidget);
      expect(find.byType(FlowDetailScreen, skipOffstage: false), findsOneWidget);
      Navigator.of(tester.element(find.byType(ComposeScreen))).pop();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byType(FlowDetailScreen), findsOneWidget);
      // On its own screen already: the editor opens over that one.
      await asked(hid: 8, edit: true);
      expect(find.byType(FlowDetailScreen, skipOffstage: false), findsOneWidget);
      Navigator.of(tester.element(find.byType(ComposeScreen))).pop();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      Navigator.of(tester.element(find.byType(FlowDetailScreen))).pop();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      // Decided meanwhile: said, nothing opens.
      await asked(hid: 9, edit: false);
      expect(find.byType(FlowDetailScreen), findsNothing);
      expect(find.text(t.heldNotHeld), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
