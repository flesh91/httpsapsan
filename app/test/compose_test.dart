import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show AnyhowException, PlatformInt64;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/body_file.dart';
import 'package:netsieve/screens/compose.dart';
import 'package:netsieve/screens/flow_detail.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/format_json.dart';
import 'package:netsieve/widgets/highlight.dart';
import 'package:netsieve/widgets/send_button.dart';

/// The composer sends a body that is not text byte for byte, and a text body with its line
/// breaks as they were; the core is a fake that keeps what it was asked to send.

class _Core implements RustLibApi {
  final sent = <ComposeRequest>[];
  Object? error;
  bool accept = false;

  @override
  Future<PlatformInt64> crateApiSendRequest({required ComposeRequest request}) async {
    sent.add(request);
    if (accept) return 5;
    // Not a flow to open: the composer stays on screen and shows the error.
    throw error ?? Exception('test: not sent');
  }

  @override
  Future<FlowDetail?> crateApiGetFlow({required PlatformInt64 id}) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

final _core = _Core();

Widget _app(Widget home) => MaterialApp(theme: appTheme(Brightness.light), home: home);

ComposeRequest _req(Uint8List body, {List<Header> headers = const []}) =>
    ComposeRequest(method: 'POST', url: 'https://api.example.com/upload', headers: headers, body: body, http1Only: false);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _core);

  setUp(() {
    _core
      ..sent.clear()
      ..error = null
      ..accept = false;
    setLanguage('en');
  });

  Future<void> send(WidgetTester tester) async {
    await tester.tap(find.text(t.send));
    await tester.pumpAndSettle();
  }

  testWidgets('a binary body is shown as a card and sent byte for byte', (tester) async {
    final bin = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0xff, 0xfe, 0x80, 0x0a]);
    await tester.pumpWidget(_app(ComposeScreen(initial: _req(bin, headers: const [Header(name: 'Content-Type', value: 'image/png')]))));
    await tester.pumpAndSettle();
    expect(find.text(t.binaryBody('13 B')), findsOneWidget);
    expect(find.text(t.saveAsFile), findsOneWidget);
    expect(find.text(t.formatJson), findsNothing);
    await send(tester);
    expect(_core.sent.single.body, bin);
  });

  testWidgets('a short name stands level with the last line of its value; a row switched off is dimmed', (tester) async {
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final long = List.filled(12, 'long value').join(' ');
    Finder text(String s) => find.byWidgetPredicate((w) => w is EditableText && w.controller.text == s);
    for (final scale in [1.0, 2.0]) {
      await tester.pumpWidget(MediaQuery(
        data: MediaQueryData(size: const Size(412, 1600), textScaler: TextScaler.linear(scale)),
        child: MaterialApp(
          useInheritedMediaQuery: true,
          theme: appTheme(Brightness.light),
          home: ComposeScreen(key: ValueKey(scale), initial: _req(Uint8List(0), headers: [const Header(name: 'accept', value: 'x'), Header(name: 'range', value: long)])),
        ),
      ));
      await tester.pumpAndSettle();
      // The wide letters of the tests put even the short name on two lines at 200%.
      expect(tester.getSize(text(long)).height, greaterThan(tester.getSize(text('range')).height * 1.4));
      for (final (i, (name, value)) in [('accept', 'x'), ('range', long)].indexed) {
        final box = tester.getCenter(find.byType(Checkbox).at(i)).dy, close = tester.getCenter(find.byIcon(Icons.close).at(i)).dy;
        expect(tester.getRect(text(name)).bottom, moreOrLessEquals(tester.getRect(text(value)).bottom, epsilon: 0.1));
        // The middle of that line is the middle of the controls; a big text may stand a little over it.
        expect(tester.getRect(text(name)).bottom - scale * 12 * 1.35 / 2, moreOrLessEquals(box, epsilon: scale == 1 ? 1 : 3));
        expect(close, moreOrLessEquals(box, epsilon: 0.5));
      }
      expect(tester.takeException(), isNull);
    }
    double shown(String s) => tester.widget<AnimatedOpacity>(find.ancestor(of: text(s), matching: find.byType(AnimatedOpacity)).first).opacity;
    expect(shown('accept'), 1);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(shown('accept'), lessThan(0.6));
    expect(shown('range'), 1);
  });

  testWidgets('everything on the screen has the edges of the cards; the method is in the frame of the address', (tester) async {
    await tester.pumpWidget(_app(ComposeScreen(initial: _req(Uint8List(0), headers: const [Header(name: 'accept', value: 'x')]))));
    await tester.pumpAndSettle();
    final card = tester.getRect(find.descendant(of: find.byType(Card).first, matching: find.byType(Material)).first);
    final url = tester.getRect(find.ancestor(of: find.text('https://api.example.com/upload'), matching: find.byType(TextField)).first);
    expect((url.left, url.right), (card.left, card.right));
    expect(tester.getRect(find.byType(SendButton)).right, card.right);
    final method = find.byKey(const ValueKey('compose-method'));
    expect(url.contains(tester.getCenter(method)), isTrue);
    await tester.tap(method);
    await tester.pumpAndSettle();
    await tester.tap(find.text('PATCH').last);
    await tester.pumpAndSettle();
    await send(tester);
    expect(_core.sent.single.method, 'PATCH');
  });

  group('colours', () {
    final c = CodeColors(Look.light);

    /// The colours the field that holds [text] draws its pieces in, by piece.
    Map<String, Color?> drawn(WidgetTester tester, String text) {
      final field = tester.state<EditableTextState>(find.byWidgetPredicate((w) => w is EditableText && w.controller.text == text));
      final out = <String, Color?>{};
      void walk(InlineSpan s, Color? above) {
        final span = s as TextSpan;
        final color = span.style?.color ?? above;
        if (span.text case final t? when t.trim().isNotEmpty) out[t.trim()] = color;
        for (final x in span.children ?? const <InlineSpan>[]) {
          walk(x, color);
        }
      }

      // What is laid out now, not what a new build would give.
      final shown = field.renderEditable.text!;
      walk(shown, null);
      expect(shown.toPlainText(), text);
      return out;
    }

    const json = '{"name": "x", "n": 12, "ok": true}';
    Future<void> open(WidgetTester tester, String body, List<Header> headers) async {
      tester.view.physicalSize = const Size(412, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(ComposeScreen(initial: _req(utf8.encode(body), headers: headers))));
      await tester.pumpAndSettle();
    }

    testWidgets('the body is coloured as the viewer does, and so are names and values', (tester) async {
      await open(tester, json, const [Header(name: 'Content-Type', value: 'application/json'), Header(name: 'X-Count', value: '7')]);
      final body = drawn(tester, json);
      expect(body['"name"'], c.key);
      expect(body['"x"'], c.string);
      expect(body['12'], c.number);
      expect(body['true'], c.literal);
      expect(drawn(tester, 'X-Count')['X-Count'], c.key);
      expect(drawn(tester, '7')['7'], c.number);
      expect(drawn(tester, 'application/json')['application/json'], c.string);
      await send(tester);
      expect(utf8.decode(_core.sent.single.body), json);
    });

    testWidgets('the colours stay while the keyboard composes a word', (tester) async {
      await open(tester, json, const [Header(name: 'Content-Type', value: 'application/json')]);
      final field = tester.widget<EditableText>(find.byWidgetPredicate((w) => w is EditableText && w.controller.text == json));
      await tester.showKeyboard(find.byWidget(field));
      field.controller.value = const TextEditingValue(
          text: json, selection: TextSelection.collapsed(offset: 11), composing: TextRange(start: 10, end: 11));
      await tester.pump();
      final body = drawn(tester, json);
      expect(body['"name"'], c.key);
      expect(body['12'], c.number);
      expect(body['x'], c.string);
    });

    testWidgets('typing another Content-Type colours the body by it', (tester) async {
      const text = 'a=1&b=two';
      await open(tester, text, const [Header(name: 'Content-Type', value: 'text/plain')]);
      expect(drawn(tester, text).keys, [text]);
      await tester.enterText(find.widgetWithText(TextField, 'text/plain'), 'application/x-www-form-urlencoded');
      await tester.pump();
      expect(drawn(tester, text)['a'], c.key);
    });

    testWidgets('a swipe that starts on a long value moves the page', (tester) async {
      final value = 'abc ' * 60;
      await open(tester, json, [Header(name: 'Cookie', value: value), for (var i = 0; i < 30; i++) Header(name: 'X-$i', value: '$i')]);
      final field = find.widgetWithText(TextField, value);
      final before = tester.getTopLeft(field).dy;
      await tester.drag(field, const Offset(0, -80));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(field).dy, lessThan(before - 30));
    });

    testWidgets('Next goes from a name to its value, and a value ends the typing', (tester) async {
      await open(tester, '', const [Header(name: 'X-One', value: 'v')]);
      bool focused(String text) => tester.widget<EditableText>(find.byWidgetPredicate((w) => w is EditableText && w.controller.text == text)).focusNode.hasFocus;
      await tester.showKeyboard(find.widgetWithText(TextField, 'X-One'));
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(focused('v'), isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(focused('v'), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.widgetWithText(TextField, 'X-One'), findsOneWidget);
    });

    testWidgets('a body of too many pieces is plain, a long one of few is coloured', (tester) async {
      final many = jsonEncode([for (var i = 0; i < editPiecesMax; i++) i]);
      await open(tester, many, const [Header(name: 'Content-Type', value: 'application/json')]);
      expect(drawn(tester, many).keys, [many]);
      final long = '{"token": "${'a' * 40000}"}';
      await tester.pumpWidget(const SizedBox());
      await open(tester, long, const [Header(name: 'Content-Type', value: 'application/json')]);
      expect(drawn(tester, long)['"token"'], c.key);
    });

    testWidgets('a long header name wraps, and takes no line break', (tester) async {
      await open(tester, '', const [Header(name: 'x-firebase-appcheck-token', value: 'v')]);
      final name = find.widgetWithText(TextField, 'x-firebase-appcheck-token');
      expect(tester.getSize(name).height, greaterThan(tester.getSize(find.widgetWithText(TextField, 'v')).height));
      await tester.enterText(name, 'x-a\nb');
      await send(tester);
      expect(_core.sent.single.headers.single.name, 'x-ab');
    });
  });

  testWidgets('clearing a binary body gives the text field and sends no body', (tester) async {
    await tester.pumpWidget(_app(ComposeScreen(initial: _req(Uint8List.fromList([0, 1, 2, 0xff])))));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(t.clear));
    await tester.tap(find.text(t.clear));
    await tester.pumpAndSettle();
    expect(find.text(t.binaryBody('4 B')), findsNothing);
    expect(find.text(t.formatJson), findsOneWidget);
    await send(tester);
    expect(_core.sent.single.body, isEmpty);
  });

  testWidgets('a CRLF text body (multipart) is sent with its CRLF', (tester) async {
    final body = Uint8List.fromList(utf8.encode('--b\r\nContent-Disposition: form-data; name="a"\r\n\r\nпривіт\r\n--b--\r\n'));
    await tester.pumpWidget(_app(ComposeScreen(initial: _req(body))));
    await tester.pumpAndSettle();
    expect(find.text(t.saveAsFile), findsNothing);
    await send(tester);
    expect(_core.sent.single.body, body);
  });

  testWidgets('the save button writes the original bytes to Downloads', (tester) async {
    final bin = Uint8List.fromList([0x1f, 0x8b, 0x08, 0x00, 0xff]);
    final saved = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async {
        saved.add(call);
        return 'Download/HttpSapsan/${(call.arguments as Map)['name']}';
      },
    );
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('netsieve/host'), null));
    await tester.pumpWidget(_app(ComposeScreen(initial: _req(bin, headers: const [Header(name: 'Content-Type', value: 'application/zip')]))));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.saveAsFile));
    await tester.pumpAndSettle();
    final args = saved.single.arguments as Map;
    expect(saved.single.method, 'saveFile');
    expect(args['name'], 'upload.zip');
    expect(args['bytes'], bin);
    expect(find.text(t.savedTo('Download/HttpSapsan/upload.zip')), findsOneWidget);
  });

  testWidgets('the parts of a multipart body are listed and each one saves its bytes', (tester) async {
    final png = [0x89, 0x50, 0x4e, 0x47, 0x00, 0xff];
    final body = Uint8List.fromList([
      ...utf8.encode('--b\r\nContent-Disposition: form-data; name="title"\r\n\r\nHi\r\n'),
      ...utf8.encode('--b\r\nContent-Disposition: form-data; name="file"; filename="a.png"\r\nContent-Type: image/png\r\n\r\n'),
      ...png,
      ...utf8.encode('\r\n--b--\r\n'),
    ]);
    final parts = parseMultipart(body, 'multipart/form-data; boundary=b')!;
    final saved = <(String, Uint8List, bool)>[];
    await tester.pumpWidget(_app(Scaffold(body: MultipartParts(parts: parts, onSave: (n, b, p) => saved.add((n, b, p))))));
    expect(find.text('title'), findsOneWidget);
    expect(find.text('a.png'), findsOneWidget);
    expect(find.text('image/png · 6 B'), findsOneWidget);
    await tester.tap(find.byTooltip(t.savePart).last);
    expect(saved.single.$1, 'a.png');
    expect(saved.single.$2, png);
    expect(saved.single.$3, isFalse);
  });

  testWidgets('a part the body ends inside says so and saves as cut short', (tester) async {
    final body = Uint8List.fromList([
      ...utf8.encode('--b\r\nContent-Disposition: form-data; name="title"\r\n\r\nHi\r\n'),
      ...utf8.encode('--b\r\nContent-Disposition: form-data; name="file"; filename="v.mp4"\r\nContent-Type: video/mp4\r\n\r\n'),
      0, 1, 2, 3,
    ]);
    final parts = parseMultipart(body, 'multipart/form-data; boundary=b')!;
    final saved = <(String, Uint8List, bool)>[];
    await tester.pumpWidget(_app(Scaffold(body: MultipartParts(parts: parts, onSave: (n, b, p) => saved.add((n, b, p))))));
    expect(find.text('video/mp4 · 4 B · ${t.truncated}'), findsOneWidget);
    await tester.tap(find.byTooltip(t.savePart).first);
    await tester.tap(find.byTooltip(t.savePart).last);
    expect(saved.map((s) => s.$3), [false, true]);
  });

  group('a file as the body, the multipart form', () {
    final calls = <MethodCall>[];
    Object? Function(MethodCall)? answer;

    setUp(() {
      calls.clear();
      answer = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('netsieve/host'),
        (call) async {
          calls.add(call);
          return answer?.call(call);
        },
      );
    });
    tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('netsieve/host'), null));

    Future<void> tall(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    String? sentHeader(String name) {
      for (final h in _core.sent.single.headers) {
        if (h.name.toLowerCase() == name) return h.value;
      }
      return null;
    }

    final png = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0xff]);

    testWidgets('a chosen file becomes the body as it is and its type the Content-Type', (tester) async {
      await tall(tester);
      answer = (_) => {'name': 'cat.png', 'mime': 'image/png', 'bytes': png};
      await tester.pumpWidget(_app(ComposeScreen(
          initial: _req(Uint8List.fromList(utf8.encode('{}')), headers: const [Header(name: 'Content-Type', value: 'application/json')]))));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.pickFile));
      await tester.pumpAndSettle();
      expect(calls.single.method, 'pickFile');
      expect(find.text(t.binaryBody('10 B')), findsOneWidget);
      // The header list shows the new type.
      expect(find.text('image/png'), findsOneWidget);
      expect(find.text('application/json'), findsNothing);
      await send(tester);
      expect(_core.sent.single.body, png);
      expect(sentHeader('content-type'), 'image/png');
    });

    testWidgets('a small text file goes to the text field; a Content-Type the user typed stays', (tester) async {
      await tall(tester);
      final csv = Uint8List.fromList(utf8.encode('a,b\r\n1,2\r\n'));
      answer = (_) => {'name': 'data.csv', 'mime': null, 'bytes': csv};
      await tester.pumpWidget(_app(ComposeScreen(
          initial: _req(Uint8List(0), headers: const [Header(name: 'Content-Type', value: 'text/plain')]))));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'text/plain'), 'text/x-mine');
      await tester.tap(find.text(t.pickFile));
      await tester.pumpAndSettle();
      expect(find.text(t.binaryBody('11 B')), findsNothing);
      expect(find.text('a,b\n1,2\n'), findsOneWidget);
      await send(tester);
      expect(_core.sent.single.body, csv);
      expect(sentHeader('content-type'), 'text/x-mine');
    });

    testWidgets('no Content-Type: the file adds one (by its name when the picker gives no type)', (tester) async {
      await tall(tester);
      answer = (_) => {'name': 'doc.pdf', 'bytes': Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x00, 0xff])};
      await tester.pumpWidget(_app(ComposeScreen(initial: _req(Uint8List(0)))));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.pickFile));
      await tester.pumpAndSettle();
      expect(find.text('Content-Type'), findsOneWidget);
      await send(tester);
      expect(sentHeader('content-type'), 'application/pdf');
    });

    testWidgets('a file over the limit is said plainly and changes nothing', (tester) async {
      await tall(tester);
      answer = (_) => throw PlatformException(code: 'too_large', message: 'larger than 52428800 bytes');
      await tester.pumpWidget(_app(ComposeScreen(initial: _req(Uint8List(0)))));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.pickFile));
      await tester.pumpAndSettle();
      expect(find.text(t.fileTooLarge('50 MB')), findsOneWidget);
      expect(find.text('Content-Type'), findsNothing);
    });

    testWidgets('the form builds multipart/form-data from a text field and a chosen file', (tester) async {
      await tall(tester);
      answer = (_) => {'name': 'a"b.png', 'mime': 'image/png', 'bytes': png};
      await tester.pumpWidget(_app(ComposeScreen(
          initial: _req(Uint8List(0), headers: const [Header(name: 'Content-Type', value: 'application/json')]))));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.bodyModeMultipart));
      await tester.pumpAndSettle();
      expect(find.text(t.formEmpty), findsOneWidget);
      // The form's type with its boundary is in the header list at once.
      expect(find.textContaining('multipart/form-data; boundary='), findsOneWidget);

      await tester.tap(find.text(t.formTextField));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, t.name).last, 'title');
      await tester.enterText(find.widgetWithText(TextField, t.value).last, 'Привіт');
      await tester.tap(find.text(t.formFileField));
      await tester.pumpAndSettle();
      expect(calls.single.method, 'pickFile');
      expect(find.text('a"b.png'), findsOneWidget);
      expect(find.text('image/png · 10 B'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, t.name).last, 'file');
      await send(tester);

      final ct = sentHeader('content-type')!;
      expect(ct, startsWith('multipart/form-data; boundary=----HttpSapsanBoundary'));
      final body = _core.sent.single.body;
      expect(latin1.decode(body), contains('name="file"; filename="a%22b.png"\r\nContent-Type: image/png\r\n\r\n'));
      final parts = parseMultipart(body, ct)!;
      expect(parts.map((p) => p.name), ['title', 'file']);
      expect(utf8.decode(parts[0].body), 'Привіт');
      expect(parts[1].body, png);
      expect(parts.every((p) => !p.partial), isTrue);
    });

    testWidgets('a captured form opens as the form; its file is replaced and the rest goes as it was', (tester) async {
      await tall(tester);
      final old = [0x00, 0x01, 0x02];
      final captured = Uint8List.fromList([
        ...utf8.encode('--orig\r\nContent-Disposition: form-data; name="title"\r\n\r\nHi\r\n'),
        ...utf8.encode('--orig\r\nContent-Disposition: form-data; name="avatar"; filename="old.bin"\r\n\r\n'),
        ...old,
        ...utf8.encode('\r\n--orig--\r\n'),
      ]);
      answer = (_) => {'name': 'new.png', 'mime': 'image/png', 'bytes': png};
      await tester.pumpWidget(_app(ComposeScreen(
          initial: _req(captured, headers: const [Header(name: 'Content-Type', value: 'multipart/form-data; boundary=orig')]))));
      await tester.pumpAndSettle();
      expect(find.text('old.bin'), findsOneWidget);
      expect(find.text('application/octet-stream · 3 B'), findsOneWidget);
      await tester.tap(find.byTooltip(t.replaceFile));
      await tester.pumpAndSettle();
      expect(find.text('new.png'), findsOneWidget);
      await send(tester);
      final ct = sentHeader('content-type')!;
      expect(ct, isNot(contains('boundary=orig')));
      final parts = parseMultipart(_core.sent.single.body, ct)!;
      expect(parts.map((p) => p.name), ['title', 'avatar']);
      expect(utf8.decode(parts[0].body), 'Hi');
      expect(parts[1].filename, 'new.png');
      expect(parts[1].contentType, 'image/png');
      expect(parts[1].body, png);
    });

    testWidgets('leaving the form sends the captured body with its own Content-Type', (tester) async {
      await tall(tester);
      final captured = Uint8List.fromList(utf8.encode('--orig\r\nContent-Disposition: form-data; name="a"\r\n\r\n1\r\n--orig--\r\n'));
      await tester.pumpWidget(_app(ComposeScreen(
          initial: _req(captured, headers: const [Header(name: 'Content-Type', value: 'multipart/form-data; boundary=orig')]))));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.bodyModeRaw));
      await tester.pumpAndSettle();
      await send(tester);
      expect(_core.sent.single.body, captured);
      expect(sentHeader('content-type'), 'multipart/form-data; boundary=orig');
    });

    testWidgets('a removed file leaves an empty file field', (tester) async {
      await tall(tester);
      answer = (_) => {'name': 'x.bin', 'bytes': png};
      await tester.pumpWidget(_app(ComposeScreen(initial: _req(Uint8List(0)))));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.bodyModeMultipart));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.formFileField));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(t.removeFile));
      await tester.pumpAndSettle();
      expect(find.text(t.formNoFile), findsOneWidget);
      await tester.tap(find.byTooltip(t.formRemoveField));
      await tester.pumpAndSettle();
      expect(find.text(t.formEmpty), findsOneWidget);
    });
  });

  group('what goes out is what is on the screen', () {
    Finder field(String text) => find.byWidgetPredicate((w) => w is EditableText && w.controller.text == text);

    Future<void> open(WidgetTester tester, ComposeRequest r) async {
      tester.view.physicalSize = const Size(1080, 2400 * 3);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(ComposeScreen(initial: r)));
      await tester.pumpAndSettle();
    }

    ComposeRequest get(String url, {List<Header> headers = const []}) =>
        ComposeRequest(method: 'GET', url: url, headers: headers, body: Uint8List(0), http1Only: false);

    testWidgets('an edited parameter leaves the other ones byte for byte', (tester) async {
      await open(tester, get('https://a.example/x?sig=aB%2fc%2B~!&flag&q=a+b&empty=&page=1&%E9=%zz#top'));
      await tester.enterText(field('1'), '2 3');
      await send(tester);
      expect(_core.sent.single.url, startsWith('https://a.example/x?sig=aB%2fc%2B~!&flag&q=a+b&empty=&page=2%203&%E9=%zz'));
      // Put back, the address is the one it came with.
      await tester.enterText(field('2 3'), '1');
      await send(tester);
      expect(_core.sent.last.url, 'https://a.example/x?sig=aB%2fc%2B~!&flag&q=a+b&empty=&page=1&%E9=%zz#top');
    });

    testWidgets('an address edited in a captured request is completed as in a new one', (tester) async {
      await open(tester, get('https://a.example/x'));
      await tester.enterText(field('https://a.example/x'), 'b.example/y z');
      await send(tester);
      expect(_core.sent.single.url, 'https://b.example/y%20z');
    });

    testWidgets('an error of the core is said in the language of the app', (tester) async {
      setLanguage('uk');
      await open(tester, get('https://a.example/x'));
      for (final (error, text) in [
        ('URL\n\nCaused by:\n    invalid port number', 'Адреса запиту неправильна. Перевірте її.'),
        ('URL must start with http:// or https://', t.collError('The URL must start with http:// or https://')),
        ('method', t.mockMethodInvalid),
        ('odd', 'Запит не надіслано: odd'),
      ]) {
        _core.error = AnyhowException(error);
        await send(tester);
        expect(find.text(text), findsOneWidget, reason: error);
        ScaffoldMessenger.of(tester.element(find.byType(ComposeScreen))).clearSnackBars();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('a parameter and a header with a value and no name are marked; Send still works', (tester) async {
      await open(tester, get('https://a.example/x?a=1', headers: const [Header(name: 'accept', value: '*/*')]));
      expect(find.text(t.rowNoName), findsNothing);
      await tester.enterText(field('a'), '');
      await tester.pump();
      expect(find.text(t.rowNoName), findsOneWidget);
      await tester.enterText(field('accept'), '');
      await tester.pump();
      expect(find.text(t.rowNoName), findsNWidgets(2));
      await send(tester);
      expect((_core.sent.single.url, _core.sent.single.headers.length), ('https://a.example/x', 0));
    });

    testWidgets('Format JSON says it when the text is no JSON, and keeps big numbers', (tester) async {
      await open(tester, _req(Uint8List.fromList(utf8.encode('{"id":12345678901234567890}'))));
      await tester.tap(find.text(t.formatJson));
      await tester.pumpAndSettle();
      expect(field('{\n  "id": 12345678901234567890\n}'), findsOneWidget);
      await tester.enterText(field('{\n  "id": 12345678901234567890\n}'), 'a=1');
      await tester.tap(find.text(t.formatJson));
      await tester.pumpAndSettle();
      expect(find.text(t.notJson(1)), findsOneWidget);
      expect(field('a=1'), findsOneWidget);
    });

    const type = 'multipart/form-data; boundary=orig';
    final form = Uint8List.fromList(utf8.encode('--orig\r\nContent-Disposition: form-data; name="a"\r\n\r\nold\r\n--orig--\r\n'));

    testWidgets('a field changed in the form is in the body as is, and the other way round', (tester) async {
      await open(tester, _req(form, headers: const [Header(name: 'Content-Type', value: type)]));
      await tester.enterText(field('old'), 'new');
      await tester.tap(find.text(t.bodyModeRaw));
      await tester.pumpAndSettle();
      await send(tester);
      List<MultipartPart> parts() => parseMultipart(
          _core.sent.last.body, _core.sent.last.headers.singleWhere((h) => h.name.toLowerCase() == 'content-type').value)!;
      expect(utf8.decode(parts().single.body), 'new');

      final raw = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .map((w) => w.controller)
          .singleWhere((c) => c.text.contains('form-data; name='));
      raw.text = raw.text.replaceFirst('new', 'raw');
      await tester.tap(find.text(t.bodyModeMultipart));
      await tester.pumpAndSettle();
      expect(field('raw'), findsOneWidget);
      expect(field('new'), findsNothing);
      await send(tester);
      expect(utf8.decode(parts().single.body), 'raw');
    });

    testWidgets('lines typed into a field go as a browser sends them, and the body stays text', (tester) async {
      await open(tester, _req(form, headers: const [Header(name: 'Content-Type', value: type)]));
      await tester.enterText(field('old'), 'one\ntwo');
      await tester.tap(find.text(t.bodyModeRaw));
      await tester.pumpAndSettle();
      expect(find.text(t.formatJson), findsOneWidget);
      await send(tester);
      expect(utf8.decode(_core.sent.single.body), contains('\r\n\r\none\r\ntwo\r\n'));
    });

    testWidgets('a binary body of a changed form is cleared to nothing, not to the form as it came', (tester) async {
      final bytes = Uint8List.fromList([
        ...utf8.encode('--orig\r\nContent-Disposition: form-data; name="a"\r\n\r\nold\r\n'),
        ...utf8.encode('--orig\r\nContent-Disposition: form-data; name="b"\r\n\r\nx\r\n--orig--\r\n'),
      ]);
      final host = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel('netsieve/host');
      host.setMockMethodCallHandler(channel, (_) async => {'name': 'cat.png', 'mime': 'image/png', 'bytes': Uint8List.fromList([0, 0xff])});
      addTearDown(() => host.setMockMethodCallHandler(channel, null));
      await open(tester, _req(bytes, headers: const [Header(name: 'Content-Type', value: type)]));
      await tester.enterText(field('old'), 'new');
      await tester.tap(find.text(t.formFileField));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, t.name).last, 'file');
      await tester.tap(find.text(t.bodyModeRaw));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.clear));
      await tester.pumpAndSettle();
      await send(tester);
      expect(_core.sent.single.body, isEmpty);
    });

    test('a long body with a string that does not end is told at once', () {
      final body = '{"payload":"${r'{\"event\":\"open\",\"ts\":17},' * 2500}';
      final watch = Stopwatch()..start();
      expect(formatJsonBody(body).text, isNull);
      expect(formatJsonBody('$body\\').text, isNull);
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      // Variables are looked for up to there only, and in whole texts as before.
      expect(formatJsonBody('{\n"id": {{id}},\n"a": "x').line, 3);
      expect(formatJsonBody(r'{"id":{{id}},"a":"\"{{b}}\""}').text, '{\n  "id": {{id}},\n  "a": "\\"{{b}}\\""\n}');
    });

    testWidgets('a field without a name is there after a look at the body as is', (tester) async {
      await open(tester, _req(form, headers: const [Header(name: 'Content-Type', value: type)]));
      final names = tester.widgetList<EditableText>(find.byType(EditableText)).map((w) => w.controller).toList();
      names[names.indexWhere((c) => c.text == 'old') - 1].text = '';
      for (final mode in [t.bodyModeRaw, t.bodyModeMultipart]) {
        await tester.tap(find.text(mode));
        await tester.pumpAndSettle();
      }
      expect(field('old'), findsOneWidget);
    });

    testWidgets('a look at the body as is and back rewrites nothing', (tester) async {
      await open(tester, _req(form, headers: const [Header(name: 'Content-Type', value: type)]));
      await tester.tap(find.text(t.bodyModeRaw));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.bodyModeMultipart));
      await tester.pumpAndSettle();
      expect(field('old'), findsOneWidget);
      await send(tester);
      expect(_core.sent.single.body, form);
      expect(_core.sent.single.headers.single.value, type);
    });
  });

  group('back in the editor', () {
    Finder field(String text) => find.byWidgetPredicate((w) => w is EditableText && w.controller.text == text);
    final ask = find.byKey(const ValueKey('leave-confirm'));

    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(_app(Builder(
        builder: (c) => TextButton(
          onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => ComposeScreen(initial: _req(Uint8List(0))))),
          child: const Text('open'),
        ),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> back(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    testWidgets('asks only about changes; to stay keeps them, to discard leaves', (tester) async {
      await open(tester);
      await back(tester);
      expect(find.byType(ComposeScreen), findsNothing);

      await open(tester);
      await tester.enterText(field('https://api.example.com/upload'), 'https://api.example.com/other');
      await back(tester);
      expect(ask, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('leave-stay')));
      await tester.pumpAndSettle();
      expect(field('https://api.example.com/other'), findsOneWidget);
      // Typed back to what it was, there is nothing to lose.
      await tester.enterText(field('https://api.example.com/other'), 'https://api.example.com/upload');
      await back(tester);
      expect(find.byType(ComposeScreen), findsNothing);

      await open(tester);
      await tester.enterText(field('https://api.example.com/upload'), 'https://api.example.com/other');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('leave-discard')));
      await tester.pumpAndSettle();
      expect(find.byType(ComposeScreen), findsNothing);
    });

    testWidgets('one that was sent asks again only when it changed since', (tester) async {
      _core.accept = true;
      await open(tester);
      await tester.enterText(field('https://api.example.com/upload'), 'https://api.example.com/other');
      await tester.tap(find.text(t.send));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      Navigator.of(tester.element(find.byType(FlowDetailScreen))).pop();
      await tester.pumpAndSettle();
      await tester.enterText(field('https://api.example.com/other'), 'https://api.example.com/third');
      await back(tester);
      expect(ask, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('leave-stay')));
      await tester.pumpAndSettle();
      await tester.enterText(field('https://api.example.com/third'), 'https://api.example.com/other');
      await back(tester);
      expect(ask, findsNothing);
      expect(find.byType(ComposeScreen), findsNothing);
    });
  });
}
