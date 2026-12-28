import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show Int64List, PlatformInt64;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/flow_actions.dart';
import 'package:netsieve/format.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/screens/flow_detail.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/code_view.dart';
import 'package:netsieve/widgets/common.dart';

import 'highlight_test.dart' show loadAppFonts;

/// The screen of one request over a fake core: what stays as it was left, what follows a body
/// still coming in, and what fits a narrow phone.
class _Core implements RustLibApi {
  FlowDetail? flow;
  Uint8List body = Uint8List(0);
  String type = 'text/plain';
  bool truncated = false, decoded = false;
  final reads = <bool>[];
  final replays = <int>[];
  Completer<PlatformInt64>? answer;

  @override
  Future<FlowDetail?> crateApiGetFlow({required PlatformInt64 id}) async => flow;

  @override
  Future<BodyView?> crateApiGetBody({required PlatformInt64 id, required bool response, required bool decode}) async {
    reads.add(response);
    return BodyView(bytes: Uint8List.fromList(body), decoded: decoded, truncated: truncated, contentType: type);
  }

  @override
  Future<PlatformInt64> crateApiReplayFlow({required PlatformInt64 id}) {
    replays.add(id.toInt());
    return (answer = Completer<PlatformInt64>()).future;
  }

  @override
  Future<String> crateApiExportHar({required Int64List ids}) async => '{}';

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

final _core = _Core();

FlowDetail _flow({String state = 'done', int size = 100, HoldInfo? hold, String version = 'HTTP/2.0', String label = 'Demo Shop', String protocol = 'HTTP/2'}) => FlowDetail(
      summary: FlowSummary(
        id: 1,
        startedMs: 1700000000000,
        protocol: protocol,
        scheme: 'https',
        method: 'POST',
        host: 'api.example.com',
        port: 443,
        path: '/v1/items',
        status: hold == null ? 200 : null,
        requestSize: 100,
        responseSize: size,
        state: state,
        app: AppInfo(uid: 10123, package: 'uid:10123', label: label),
        pinned: false,
        hold: hold,
      ),
      url: 'https://api.example.com/v1/items',
      httpVersion: version,
      clientAddr: '',
      serverAddr: '',
      tlsVersion: 'TLS 1.3',
      requestHeaders: const [],
      responseHeaders: const [],
      requestBodyTruncated: false,
      responseBodyTruncated: false,
      wsMessages: const [],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _core);
  // Widths are those of the phone.
  setUpAll(loadAppFonts);

  setUp(() {
    setLanguage('uk');
    _core
      ..flow = _flow()
      ..body = Uint8List.fromList(utf8.encode('{"price":14.50,"role":"user","role":"admin"}'))
      ..type = 'application/json'
      ..truncated = false
      ..decoded = false
      ..answer = null
      ..reads.clear()
      ..replays.clear();
  });
  tearDown(() => setLanguage('en'));

  Future<void> open(WidgetTester tester, {double width = 412, double scale = 1, Brightness brightness = Brightness.light, int id = 1, bool response = true}) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    // Over another screen, so the bar has its arrow back.
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      theme: appTheme(brightness),
      initialRoute: '/flow',
      routes: {'/': (_) => const Scaffold(), '/flow': (_) => FlowDetailScreen(id: id)},
    ));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    // It opens on the request; most of these are about the response.
    final tab = find.widgetWithText(Tab, t.response);
    if (!response || tab.evaluate().isEmpty) return;
    await tester.tap(tab);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }

  /// Lets a second pass, so that the screen polls the flow and the body is read again if due.
  Future<void> second(WidgetTester tester, [int count = 1]) async {
    for (var i = 0; i < 10 * count; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  Set<Object?> mode(WidgetTester tester) => (tester.widget(find.byWidgetPredicate((w) => w is SegmentedButton)) as SegmentedButton).selected;
  String shown(WidgetTester tester) => tester.widget<CodeView>(find.byType(CodeView)).doc.text;

  /// Every text of [within] is on one line and whole.
  void expectWhole(WidgetTester tester, Finder within) {
    for (final p in tester.renderObjectList<RenderParagraph>(find.descendant(of: within, matching: find.byType(RichText)))) {
      final text = p.text.toPlainText();
      expect(p.didExceedMaxLines, isFalse, reason: text);
      expect(p.size.height, lessThan(p.getMaxIntrinsicHeight(double.infinity) * 1.5), reason: '$text is on one line');
      expect(p.size.width + 0.5, greaterThanOrEqualTo(p.getMaxIntrinsicWidth(double.infinity)), reason: text);
    }
  }

  testWidgets('the tree shows the numbers as written and both of a repeated name', (tester) async {
    await open(tester);
    await tester.tap(find.text(t.tree));
    await tester.pump();
    for (final row in ['price: 14.50', 'role: "user"', 'role: "admin"']) {
      expect(find.text(row, findRichText: true), findsOneWidget);
    }
    await close(tester);
  });

  testWidgets('the mode of the body, its search and a closed section stay over a visit to the other tab', (tester) async {
    await open(tester);
    await tester.tap(find.text(t.hex));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '7b');
    await tester.pump(const Duration(milliseconds: 300));
    // A field with the focus keeps its tab by itself.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    final headers = find.text(t.headers(0).split(' (').first);
    await tester.tap(headers);
    await tester.pump();
    expect(find.byType(KeyValueTable), findsNothing);
    final reads = _core.reads.length;
    await tester.tap(find.text(t.request));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.response));
    await tester.pumpAndSettle();
    expect(mode(tester).single.toString(), contains('hex'));
    expect(shown(tester), startsWith('00000000  7b'));
    expect(find.widgetWithText(TextField, '7b'), findsOneWidget);
    expect(find.byType(KeyValueTable), findsNothing);
    // Both were read before: neither again.
    expect(_core.reads.length - reads, 0);
    await close(tester);
  });

  testWidgets('a second tap on Repeat sends nothing while the first is on its way', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip(t.replay));
    await tester.tap(find.byTooltip(t.replay), warnIfMissed: false);
    await tester.pump();
    expect(_core.replays, [1]);
    // Said once, and the button is busy for as long as it takes.
    expect(find.text(t.sending), findsOneWidget);
    await second(tester, 5);
    expect(find.text(t.sending), findsNothing);
    expect(find.byTooltip(t.sending), findsOneWidget);
    expect(find.byTooltip(t.replay), findsNothing);
    _core.answer!.complete(2);
    await second(tester);
    expect(find.text(t.sending), findsNothing);
    expect(tester.widgetList<FlowDetailScreen>(find.byType(FlowDetailScreen, skipOffstage: false)).map((s) => s.id), [1, 2]);
    // And again, once it is over.
    Navigator.of(tester.element(find.byType(FlowDetailScreen))).pop();
    await second(tester);
    await tester.tap(find.byTooltip(t.replay));
    await tester.pump();
    expect(_core.replays, [1, 1]);
    _core.answer!.completeError('no route');
    await second(tester);
    expect(find.text('no route'), findsOneWidget);
    expect(find.byTooltip(t.replay), findsOneWidget);
    await close(tester);
  });

  testWidgets('the second of two quick taps on Repeat sends nothing from the result either', (tester) async {
    for (final gap in [60, 200, 350]) {
      _core.replays.clear();
      await open(tester);
      await tester.tap(find.byTooltip(t.replay));
      _core.answer!.complete(2);
      await tester.pump();
      await tester.pump(Duration(milliseconds: gap));
      await tester.tap(find.byTooltip(t.replay).last, warnIfMissed: false);
      await second(tester);
      expect(_core.replays, [1], reason: '$gap ms');
      // A tap of its own does.
      await tester.tap(find.byTooltip(t.replay).last);
      await tester.pump();
      expect(_core.replays, [1, 2]);
      _core.answer!.completeError('no route');
      await second(tester);
      await close(tester);
    }
  });

  testWidgets('the result of Repeat does not cover the screen the user went on to', (tester) async {
    await open(tester);
    unawaited(replayFlow(tester.element(find.byType(TabBar)), 1));
    await tester.pump();
    unawaited(Navigator.of(tester.element(find.byType(TabBar))).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('elsewhere')))));
    await second(tester);
    _core.answer!.complete(2);
    await second(tester);
    expect(find.text('elsewhere'), findsOneWidget);
    expect(find.byType(FlowDetailScreen), findsNothing);
    await tester.tap(find.text(t.show));
    await second(tester);
    expect(tester.widget<FlowDetailScreen>(find.byType(FlowDetailScreen)).id, 2);
    await close(tester);
  });

  group('a response still coming in', () {
    List<String> events(int n) => [for (var i = 0; i < n; i++) 'data: event $i'];
    void grow(int n, {String state = 'active'}) {
      _core.body = Uint8List.fromList(utf8.encode(events(n).join('\n')));
      _core.type = 'text/event-stream';
      _core.flow = _flow(state: state, size: _core.body.length);
    }

    testWidgets('shows what came since, in the same mode and place, and is not read without need', (tester) async {
      grow(0);
      await open(tester);
      expect(find.text(t.waitingBody), findsOneWidget);
      grow(300);
      await second(tester);
      expect(shown(tester), endsWith('event 299'));
      await tester.tap(find.text(t.text));
      await tester.pump();
      final list = tester.state<ScrollableState>(find.ancestor(of: find.byType(CodeView), matching: find.byType(Scrollable)).first);
      list.position.jumpTo(1500);
      await tester.pump();
      // Nothing new: not read.
      var reads = _core.reads.length;
      await second(tester, 5);
      expect(_core.reads.length, reads);
      // New bytes at every poll: read at most once a second, and the page stays where it was.
      for (var i = 1; i <= 50; i++) {
        grow(300 + i);
        await tester.pump(const Duration(milliseconds: 100));
        expect(list.position.pixels, 1500);
        expect(find.byType(CodeView), findsOneWidget);
      }
      expect(_core.reads.length - reads, inInclusiveRange(2, 5));
      await second(tester, 2);
      expect(shown(tester), endsWith('event 349'));
      expect(mode(tester).single.toString(), contains('text'));
      // On the other tab it waits.
      await tester.tap(find.text(t.request));
      await tester.pumpAndSettle();
      reads = _core.reads.length;
      grow(400);
      await second(tester, 4);
      expect(_core.reads.length, reads);
      await tester.tap(find.text(t.response));
      await second(tester, 2);
      expect(shown(tester), endsWith('event 399'));
      // The end is read at once.
      grow(401, state: 'done');
      await second(tester);
      expect(shown(tester), endsWith('event 400'));
      await close(tester);
    });

    testWidgets('that starts while the request is shown is read once its tab is', (tester) async {
      grow(0);
      await open(tester);
      await tester.tap(find.text(t.request));
      await tester.pumpAndSettle();
      final reads = _core.reads.length;
      grow(5);
      await second(tester, 3);
      expect(_core.reads.length, reads);
      await tester.tap(find.text(t.response));
      await second(tester, 2);
      expect(shown(tester), endsWith('event 4'));
      await close(tester);
    });

    testWidgets('a body cut at the limit is not read again: nothing more of it is kept', (tester) async {
      grow(10);
      _core.truncated = true;
      await open(tester);
      final reads = _core.reads.length;
      grow(20);
      await second(tester, 3);
      expect(_core.reads.length, reads);
      await close(tester);
    });
  });

  testWidgets('a body in windows-1251 is shown and copied in letters', (tester) async {
    _core
      ..type = 'text/plain; charset=windows-1251'
      ..body = Uint8List.fromList([0xcf, 0xf0, 0xe8, 0xe2, 0xb3, 0xf2]);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(tester);
    expect(shown(tester), 'Привіт');
    await tester.tap(find.text(t.text));
    await tester.pump();
    expect(shown(tester), 'Привіт');
    await tester.tap(find.byTooltip(t.copy));
    expect(copied, 'Привіт');
    await close(tester);
  });

  testWidgets('Hex keeps its columns: it scrolls sideways and has no wrap switch', (tester) async {
    await open(tester, width: 360);
    expect(tester.widget<CodeView>(find.byType(CodeView)).wrap, isTrue);
    expect(find.byTooltip(t.wrapLines), findsOneWidget);
    await tester.tap(find.text(t.hex));
    await tester.pump();
    expect(tester.widget<CodeView>(find.byType(CodeView)).wrap, isFalse);
    expect(find.byTooltip(t.wrapLines), findsNothing);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('opens on the request, held or not, also of a WebSocket, and stays there', (tester) async {
    _core.flow = _flow(state: 'active', size: 0, hold: const HoldInfo(hid: 5, deadlineMs: 4000000000000, autoAction: AutoAction.forward));
    await open(tester, response: false);
    int tab() => DefaultTabController.of(tester.element(find.byType(TabBar))).index;
    expect(tab(), 0);
    _core.flow = _flow(state: 'active');
    await second(tester);
    expect(tab(), 0);
    for (final protocol in ['HTTP/2', 'WebSocket']) {
      _core.flow = _flow(protocol: protocol);
      await open(tester, response: false);
      expect(find.byType(Tab), findsNWidgets(protocol == 'WebSocket' ? 3 : 2));
      expect(tab(), 0);
    }
    await close(tester);
  });

  testWidgets('a HAR that could not be saved says why', (tester) async {
    const host = MethodChannel('netsieve/host');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        host, (call) async => call.method == 'saveFile' ? throw PlatformException(code: 'io', message: 'no space left') : null);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(host, null));
    await open(tester);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.saveHar));
    await tester.pumpAndSettle();
    expect(find.text('no space left'), findsOneWidget);
    await close(tester);
  });

  for (final lang in ['uk', 'fr', 'de', 'pl', 'ru']) {
    for (final (width, scale) in [(360.0, 1.0), (360.0, 1.3), (320.0, 1.0)]) {
      testWidgets('${width.toInt()} px, text at $scale, $lang: the names of the modes, the size and the connection are whole', (tester) async {
        setLanguage(lang);
        _core.decoded = true;
        await open(tester, width: width, scale: scale);
        expect(tester.takeException(), isNull);
        expectWhole(tester, find.byWidgetPredicate((w) => w is SegmentedButton));
        expect(tester.getRect(find.text('${formatSize(_core.body.length)} · ${t.decoded}')).height, greaterThan(16 * 0.6 * scale));
        await tester.tap(find.text(t.request));
        await tester.pumpAndSettle();
        // HTTP/2 once, with the version of TLS.
        expect(tester.getRect(find.text('HTTP/2 · TLS 1.3')).height, greaterThan(12 * scale));
        await close(tester);
      });

      testWidgets('${width.toInt()} px, text at $scale, $lang: the buttons of a held request are readable', (tester) async {
        setLanguage(lang);
        _core.flow = _flow(state: 'active', size: 0, hold: const HoldInfo(hid: 5, deadlineMs: 4000000000000, autoAction: AutoAction.forward));
        await open(tester, width: width, scale: scale);
        for (final (key, label) in [('hold-forward', t.heldForward), ('hold-edit', t.heldEdit), ('hold-drop', t.heldDrop)]) {
          final text = find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(label));
          final p = tester.renderObject<RenderParagraph>(find.descendant(of: text, matching: find.byType(RichText)));
          // As drawn: the size of the font, less what the words had to shrink.
          final drawn = 14 * scale * tester.getRect(text).height / p.size.height;
          expect(drawn, greaterThan(11), reason: label);
        }
        await close(tester);
      });
    }
  }

  testWidgets('a short name of the app is whole in the title of a narrow phone', (tester) async {
    for (final (width, scale) in [(412.0, 1.0), (360.0, 1.0), (360.0, 1.3), (320.0, 1.0)]) {
      await open(tester, width: width, scale: scale);
      final p = tester.renderObject<RenderParagraph>(find.descendant(of: find.text('Demo Shop'), matching: find.byType(RichText)));
      expect(p.didExceedMaxLines, isFalse, reason: '$width x$scale');
      expect(tester.takeException(), isNull);
      await close(tester);
    }
  });

  testWidgets('the wrap switch that is on is seen on its colour', (tester) async {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
      return x > y ? x / y : y / x;
    }

    for (final b in Brightness.values) {
      await open(tester, brightness: b);
      final icon = find.descendant(of: find.byTooltip(t.wrapLines), matching: find.byType(RichText));
      final fg = tester.widget<RichText>(icon).text.style!.color!;
      expect(contrast(fg, Theme.of(tester.element(icon)).colorScheme.secondaryContainer), greaterThan(4.5), reason: b.name);
      await close(tester);
    }
  });
}
