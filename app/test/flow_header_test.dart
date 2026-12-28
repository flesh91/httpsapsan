import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/format.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/screens/flow_detail.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/highlight.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/widgets/hiding_scaffold.dart';

FlowDetail flow(
        {String method = 'GET', String protocol = 'HTTP/2', int? status = 200, String state = 'done', String? error, String? url, String scheme = 'https', int port = 443, Timings? timings, String? tlsVersion}) =>
    FlowDetail(
      summary: FlowSummary(
        id: 1,
        startedMs: DateTime(2026, 12, 21, 10, 15, 30).millisecondsSinceEpoch,
        protocol: protocol,
        scheme: scheme,
        method: method,
        host: 'api.example.com',
        port: port,
        path: '/v1/items?page=2',
        status: status,
        contentType: 'application/json; charset=utf-8',
        requestSize: 1234,
        responseSize: 1234567,
        durationMs: 321,
        state: state,
        error: error,
        app: const AppInfo(uid: 10123, package: 'uid:10123', label: 'Example App with a long name'),
        pinned: false,
      ),
      url: url ?? (method.isEmpty ? '' : 'https://api.example.com/v1/items?page=2'),
      httpVersion: method.isEmpty ? '' : 'HTTP/2',
      clientAddr: '10.0.0.2:51234',
      serverAddr: '93.184.216.34:443',
      tlsSni: 'api.example.com',
      tlsAlpn: 'h2',
      tlsVersion: tlsVersion,
      tlsCipher: tlsVersion == null ? null : 'TLS_AES_128_GCM_SHA256',
      timings: timings,
      requestHeaders: const [],
      responseHeaders: const [],
      requestBodyTruncated: false,
      responseBodyTruncated: false,
      responseReason: 'OK',
      wsMessages: const [],
    );

Widget page(FlowDetail d, {double width = 360, double scale = 1, Brightness brightness = Brightness.dark}) => MaterialApp(
      theme: appTheme(brightness),
      home: MediaQuery(
        data: MediaQueryData(size: Size(width, 800), textScaler: TextScaler.linear(scale)),
        child: Scaffold(body: SingleChildScrollView(child: SizedBox(width: width, child: FlowHeader(detail: d)))),
      ),
    );

/// The detail screen's layout on a whole screen of [size]: app bar, header and tabs, and a
/// body that fills the rest.
Widget screen(FlowDetail d, {required Size size, double scale = 1, Brightness brightness = Brightness.light}) => MaterialApp(
      theme: appTheme(brightness),
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
      home: DefaultTabController(
        length: 2,
        initialIndex: 1,
        child: HidingScaffold(
          appBar: AppBar(title: const Text('api.example.com')),
          below: [FlowDetailHead(detail: d, tabs: [Tab(text: t.request), Tab(text: t.response)])],
          body: (context) => const TabBarView(children: [SizedBox.expand(key: Key('req')), SizedBox.expand(key: Key('resp'))]),
        ),
      ),
    );

const jwt = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIn0.'
    'SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c';

String allText(WidgetTester tester) => [
      for (final w in tester.widgetList<RichText>(find.byType(RichText))) w.text.toPlainText(),
    ].join('\n').replaceAll('\u200B', '');

void main() {
  setUp(() => t = T(false));

  testWidgets('the header is method, status, time and size, then the whole address', (tester) async {
    await tester.pumpWidget(page(flow()));
    final text = allText(tester);
    expect(text, contains('GET'));
    expect(text, contains('200 OK'));
    expect(text, contains('321 ms · 1.2 MB'));
    expect(text, contains('https://api.example.com/v1/items?page=2'));
    // The connection is a section of the Request tab.
    expect(text, isNot(contains('93.184.216.34')));
    expect(find.byIcon(Icons.expand_more), findsNothing);
    expect(tester.getSize(find.byType(FlowHeader)).height, lessThan(90));
  });

  testWidgets('an address of three lines is whole without an arrow; a longer one opens on a tap', (tester) async {
    Text path() => tester.widget<Text>(find.descendant(of: find.byKey(const ValueKey('flow-head-path')), matching: find.byType(Text)));
    double height() => tester.getSize(find.byType(FlowHeader)).height;
    await tester.pumpWidget(page(flow()));
    expect(path().maxLines, isNull);
    expect(find.byIcon(Icons.expand_more), findsNothing);
    // Without an arrow the copy sign is level with the middle of the address, however many lines.
    for (final url in ['https://api.example.com/v1/items', 'https://api.example.com/v1/items/more']) {
      await tester.pumpWidget(page(flow(url: url)));
      final text = find.descendant(of: find.byKey(const ValueKey('flow-head-path')), matching: find.byType(Text));
      expect(tester.getCenter(find.byIcon(Icons.copy)).dy, moreOrLessEquals(tester.getCenter(text).dy, epsilon: 1));
    }

    final long = 'https://api.example.com/v1/items?${[for (var i = 0; i < 8; i++) 'filter%5B$i%5D=some-value'].join('&')}';
    await tester.pumpWidget(page(flow(url: long)));
    expect(path().maxLines, 3);
    final closed = height();
    expect(closed, lessThan(110));
    // The two signs stand one under the other, together level with the middle of the closed address.
    final copy = tester.getCenter(find.byIcon(Icons.copy)), arrow = tester.getCenter(find.byIcon(Icons.expand_more));
    final address = tester.getRect(find.descendant(of: find.byKey(const ValueKey('flow-head-path')), matching: find.byType(Text)));
    expect(arrow.dx, moreOrLessEquals(copy.dx, epsilon: 0.6));
    expect((copy.dy + arrow.dy) / 2, moreOrLessEquals(address.center.dy, epsilon: 1));
    expect(copy.dx, greaterThan(address.right));
    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pump();
    expect(path().maxLines, isNull);
    expect(path().textSpan!.toPlainText().replaceAll('\u200B', ''), long);
    expect(height(), greaterThan(closed));
    expect(tester.getCenter(find.byIcon(Icons.expand_less)), arrow);
    await tester.tap(find.byKey(const ValueKey('flow-head-path')));
    await tester.pump();
    expect(height(), closed);
  });

  testWidgets('the title is the app with its icon; a long name is cut before the buttons', (tester) async {
    Widget bar(AppInfo? app) => MaterialApp(
          theme: appTheme(Brightness.dark),
          home: Scaffold(
            appBar: AppBar(
              titleSpacing: 0,
              title: FlowTitle(app: app, otherwise: 'Request'),
              actions: [for (var i = 0; i < 4; i++) IconButton(icon: const Icon(Icons.replay), onPressed: () {})],
            ),
          ),
        );
    await tester.pumpWidget(bar(flow().summary.app));
    expect(tester.takeException(), isNull);
    final icon = tester.getRect(find.byType(AppIcon)), name = tester.getRect(find.text('Example App with a long name'));
    expect(icon.right, lessThan(name.left));
    expect(icon.center.dy, moreOrLessEquals(name.center.dy, epsilon: 1));
    expect(name.right, lessThanOrEqualTo(tester.getRect(find.byType(IconButton).first).left));
    await tester.pumpWidget(bar(null));
    expect(find.byType(AppIcon), findsNothing);
    expect(find.text('Request'), findsOneWidget);
  });

  testWidgets('a huge path opened scrolls and leaves the tabs on screen', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(screen(flow(url: 'https://api.example.com/v1/items?q=${'word-' * 400}'), size: const Size(360, 800)));
    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(TabBar)).bottom, lessThan(500));
    final scroll = tester.state<ScrollableState>(
        find.ancestor(of: find.byType(FlowHeader), matching: find.byType(Scrollable)).first);
    expect(scroll.position.maxScrollExtent, greaterThan(0));
  });

  testWidgets('the parts of an address have colours of their own, and nothing is lost', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
        theme: appTheme(Brightness.dark),
        home: Builder(builder: (c) {
          context = c;
          return const SizedBox();
        })));
    List<(String, Color?)> parts(String url) {
      final span = urlSpan(context, url);
      expect(span.toPlainText().replaceAll('\u200B', ''), url);
      return [for (final c in span.children!.cast<TextSpan>()) (c.text!.replaceAll('\u200B', ''), c.style!.color)];
    }

    final c = CodeColors(Look.dark);
    final green = AppTones.dark.success.fg, amber = AppTones.dark.warning.fg;
    expect(parts('https://a.example:8443/v1/x?page=2&q=a=b&flag&=#'), [
      ('https', green), ('://', c.punct), ('a.example', c.key), (':8443', c.number), ('/v1/x', c.string),
      ('?', c.punct), ('page', c.key), ('=', c.punct), ('2', c.number), ('&', c.punct),
      ('q', c.key), ('=', c.punct), ('a=b', c.string), ('&', c.punct), ('flag', c.key), ('&', c.punct),
      ('', c.key), ('=', c.punct), ('#', c.string), //
    ]);
    expect(parts('http://a.example').first, ('http', amber));
    expect(parts('93.184.216.34:443'), [('93.184.216.34', c.key), (':443', c.number)]);
    for (final odd in ['', '?', 'https://', 'https://[::1]:8080/a', 'a b\nc', 'x://y?z']) {
      parts(odd);
    }
  });

  testWidgets('the connection is one line until it is opened', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(Brightness.light),
      home: Scaffold(body: ListView(children: [ConnectionSection(detail: flow())])),
    ));
    expect(find.text('HTTP/2 · TLS'), findsOneWidget);
    expect(find.text(t.server), findsNothing);
    // The summary ends at the right edge of the card.
    expect(tester.getRect(find.byType(Card)).right - tester.getRect(find.text('HTTP/2 · TLS')).right, lessThan(30));
    await tester.tap(find.text(t.connection));
    await tester.pumpAndSettle();
    final text = allText(tester) + tester.widgetList<SelectableText>(find.byType(SelectableText)).map((w) => w.data ?? w.textSpan!.toPlainText()).join('\n');
    for (final v in ['Example App with a long name (uid 10123)', '93.184.216.34:443', '10.0.0.2:51234', 'api.example.com', 'h2', '2026-12-21 10:15:30.000', t.bytes(1234), t.bytes(1234567)]) {
      expect(text, contains(v));
    }
  });

  testWidgets('the steps of the request, each at its place in the whole', (tester) async {
    Future<void> show(Timings timings, {double scale = 1}) => tester.pumpWidget(MaterialApp(
          theme: appTheme(Brightness.dark),
          home: MediaQuery(
            data: MediaQueryData(size: const Size(360, 800), textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: ListView(key: UniqueKey(), children: [ConnectionSection(detail: flow(timings: timings, tlsVersion: 'TLS 1.3'), initiallyOpen: true)]),
            ),
          ),
        ));
    await show(const Timings(dnsMs: 10, connectMs: 20, tlsMs: 30, sendMs: 0, waitMs: 120, receiveMs: 20, reused: false));
    expect(find.text('HTTP/2 · TLS 1.3'), findsOneWidget);
    expect(allText(tester) + tester.widgetList<SelectableText>(find.byType(SelectableText)).map((w) => w.data ?? w.textSpan!.toPlainText()).join('\n'), contains('TLS_AES_128_GCM_SHA256'));
    final bars = find.byKey(const ValueKey('timing-bars'));
    for (final text in ['DNS', 'TCP', 'TLS', t.timeSend, t.timeWait, t.timeReceive, formatDuration(120)]) {
      expect(find.descendant(of: bars, matching: find.text(text)), findsOneWidget);
    }
    expect(find.text(t.connReused), findsNothing);
    // Over a connection already open: said so, with no rows for its making. Large text fits too.
    await show(const Timings(sendMs: 1, waitMs: 5000, receiveMs: 0, reused: true), scale: 2);
    expect(find.text(t.connReused), findsOneWidget);
    expect(find.descendant(of: bars, matching: find.text('TCP')), findsNothing);
    expect(tester.takeException(), isNull);
    // Nothing timed (a mock answered it, or it was kept from before).
    await show(const Timings(reused: false));
    expect(bars, findsNothing);
  });

  testWidgets('the error shows in red at the top and opens on a tap', (tester) async {
    final error = 'connection reset by peer ' * 12;
    await tester.pumpWidget(page(flow(status: null, state: 'error', error: error)));
    final shown = tester.widget<Text>(find.text(t.flowError(error)));
    expect(shown.maxLines, 2);
    expect(shown.style?.color, Theme.of(tester.element(find.text(t.flowError(error)))).colorScheme.error);
    await tester.tap(find.text(t.flowError(error)));
    await tester.pump();
    expect(tester.widget<Text>(find.text(t.flowError(error))).maxLines, isNull);
  });

  testWidgets('a response cut off on the way keeps its status', (tester) async {
    await tester.pumpWidget(page(flow(status: 206, state: 'error', error: 'connection reset')));
    expect(find.text('206 · ${t.error}'), findsOneWidget);
    await tester.pumpWidget(page(flow(status: null, state: 'error', error: 'connection reset')));
    expect(find.text(t.error), findsOneWidget);
  });

  testWidgets('a tunnel is named by its protocol, without a status', (tester) async {
    await tester.pumpWidget(page(flow(method: '', protocol: 'TLS tunnel', status: null)));
    final text = allText(tester);
    expect(text, contains(t.protocolName('TLS tunnel')));
    expect(text, isNot(contains('···')));
  });

  for (final uk in [false, true]) {
    for (final b in Brightness.values) {
      testWidgets('360 dp, text at 200%, ${uk ? 'uk' : 'en'}, ${b.name}: nothing overflows', (tester) async {
        t = T(uk);
        await tester.pumpWidget(page(flow(state: 'active', error: 'stream reset'), scale: 2, brightness: b));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(page(flow(method: '', protocol: 'TCP', status: null), scale: 2, brightness: b));
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final size in const [Size(360, 640), Size(640, 360), Size(360, 800)]) {
    for (final scale in const [1.0, 1.3, 2.0]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()}, text at ${(scale * 100).toInt()}%: the tabs stay on screen with the error open',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final error = 'tls handshake failed: the peer rejected the certificate (unknown ca) while connecting to '
            'api.example.com:443 after 3 attempts';
        await tester.pumpWidget(screen(flow(status: null, state: 'error', error: error), size: size, scale: scale));
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(t.flowError(error)));
        await tester.pump();
        expect(tester.takeException(), isNull);
        final tabs = tester.getRect(find.byType(TabBar));
        expect(tabs.bottom, lessThanOrEqualTo(size.height));
        // The open tab keeps a good part of the screen.
        final body = tester.getRect(find.byKey(const Key('resp')));
        expect(body.height, greaterThan(size.height * 0.2));
        expect(body.bottom, lessThanOrEqualTo(size.height + 0.5));
      });
    }
  }

  testWidgets('a token in the URL is hidden in the header; the button and a long press copy it whole', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final url = 'https://api.example.com/v1/items?page=2&access_token=$jwt';
    await tester.pumpWidget(page(flow(url: url)));
    final text = allText(tester);
    expect(text, isNot(contains(jwt)));
    expect(text, contains('access_token=${jwt.substring(0, 8)}••••'));
    await tester.longPress(find.byKey(const ValueKey('flow-head-path')));
    await tester.pump();
    expect(copied, url);
    copied = null;
    await tester.tap(find.byTooltip(t.copyUrl));
    await tester.pump();
    expect(copied, url);
    await tester.pumpAndSettle();
  });
}
