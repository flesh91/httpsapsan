import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/body_doc.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/syntax.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/body_search.dart';
import 'package:netsieve/widgets/code_view.dart';
import 'package:netsieve/widgets/common.dart';
import 'package:netsieve/widgets/highlight.dart';

/// The runs of [d] as (text, kind), whitespace-only plain runs left out.
List<(String, Tok)> runs(CodeDoc d) {
  final out = <(String, Tok)>[];
  var start = 0;
  for (var i = 0; i < d.ends.length; i++) {
    final text = d.text.substring(start, d.ends[i]);
    final kind = Tok.values[d.kinds[i]];
    if (!(kind == Tok.plain && text.trim().isEmpty)) out.add((text, kind));
    start = d.ends[i];
  }
  return out;
}

/// The kind the token [text] got (its first occurrence as a whole run).
Tok? kindOf(CodeDoc d, String text) {
  for (final (t, k) in runs(d)) {
    if (t == text) return k;
  }
  return null;
}

/// Runs cover the text in order, without gaps, and their texts join back into it; no run
/// ends between the two halves of a surrogate pair.
void expectCovers(CodeDoc d) {
  var prev = 0;
  for (final e in d.ends) {
    expect(e, greaterThan(prev));
    if (e < d.text.length) {
      final split = (d.text.codeUnitAt(e - 1) & 0xFC00) == 0xD800 && (d.text.codeUnitAt(e) & 0xFC00) == 0xDC00;
      expect(split, isFalse, reason: 'a run ends inside a surrogate pair at $e of ${jsonEncode(d.text)}');
    }
    prev = e;
  }
  if (d.text.isNotEmpty) expect(d.ends.last, d.text.length);
  final st = CodeStyles.of(Look.dark);
  // In a row, characters that would break it are drawn as pictures, one for one; the whole
  // document in one text keeps them.
  String shown(String t) => t.replaceAll(RegExp('[\r\u000B\u000C\u0085\u2028\u2029\u240D\u240B\u240C\u2424]'), '#');
  expect(shown(codeSpan(d, 0, d.text.length, st).toPlainText()), shown(d.text));
  expect(codeSpan(d, 0, d.text.length, st).toPlainText().length, d.text.length);
  expect(docSpan(d, st).toPlainText(), d.text);
}

CodeDoc doc(String text, Lang lang, {String? boundary}) {
  final d = CodeDoc.build(text, lang: lang, boundary: boundary);
  expectCovers(d);
  return d;
}

List<int> varint(int v) {
  final out = <int>[];
  while (v >= 0x80) {
    out.add((v & 0x7f) | 0x80);
    v >>= 7;
  }
  out.add(v);
  return out;
}

/// The app's own font and the phone's Roboto (Flutter keeps a copy), so that widths in the layout tests are the phone's, not the test
/// font's (whose glyphs are a whole em wide).
Future<void> loadAppFonts() async {
  const families = {
    'JetBrains Mono': ['JetBrainsMono-Regular', 'JetBrainsMono-Medium', 'JetBrainsMono-SemiBold', 'JetBrainsMono-Bold'],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(File('assets/fonts/$f.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await loader.load();
  }
  final sdk = File(Platform.resolvedExecutable).parent.parent.parent.parent.path;
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Italic', 'BoldItalic']) {
    roboto.addFont(File('$sdk/artifacts/material_fonts/Roboto-$w.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
  }
  await roboto.load();
}

/// Relative luminance and contrast ratio as WCAG defines them.
double luminance(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final x = luminance(a), y = luminance(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

/// Copies the selection with the keyboard and returns what reached the clipboard.
Future<String?> copySelection(WidgetTester tester) async {
  String? copied;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
    return null;
  });
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
  return copied;
}

Future<void> selectAll(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

/// Drags the mouse from [from] to [to], selecting the text between.
Future<void> mouseSelect(WidgetTester tester, Offset from, Offset to) async {
  final g = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
  await tester.pump();
  await g.moveTo(Offset.lerp(from, to, 0.5)!);
  await tester.pump();
  await g.moveTo(to);
  await tester.pump();
  await g.up();
  await tester.pumpAndSettle();
}

/// The row of a code view that shows exactly [text].
Finder rowOf(String text) => find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText() == text);

Widget page(Widget child, {double? width, double scale = 1, ScrollController? controller, Brightness brightness = Brightness.dark}) => MaterialApp(
      theme: appTheme(brightness),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: ListView(controller: controller, children: [
              width == null ? child : Align(alignment: Alignment.topLeft, child: SizedBox(width: width, child: child)),
            ]),
          ),
        ),
      ),
    );

void main() {
  setUpAll(loadAppFonts);

  group('JSON', () {
    test('keys, strings, numbers, literals, punctuation', () {
      final d = doc('{"name": "Сапсан", "n": -1.5e3, "ok": true, "no": false, "z": null, "a": [1, 2]}', Lang.json);
      expect(kindOf(d, '"name"'), Tok.key);
      expect(kindOf(d, '"Сапсан"'), Tok.string);
      expect(kindOf(d, '-1.5e3'), Tok.number);
      expect(kindOf(d, 'true'), Tok.literal);
      expect(kindOf(d, 'false'), Tok.literal);
      expect(kindOf(d, 'null'), Tok.literal);
      expect(kindOf(d, '{"'), isNull); // braces and quotes are separate runs
      expect(runs(d).first, ('{', Tok.punct));
      expect(runs(d).last, (']}', Tok.punct)); // neighbouring punctuation is one run
    });

    test('escapes inside strings do not end them', () {
      final d = doc(r'{"a": "x\"y\n\u0416z", "b\"k": 1}', Lang.json);
      final r = runs(d);
      final i = r.indexOf(('"x', Tok.string));
      expect(i, greaterThanOrEqualTo(0));
      expect(r.sublist(i, i + 6), [
        ('"x', Tok.string),
        (r'\"', Tok.escape),
        ('y', Tok.string),
        (r'\n\u0416', Tok.escape),
        ('z"', Tok.string),
        (',', Tok.punct),
      ]);
      // A key with an escaped quote is still one key.
      final k = r.indexOf(('"b', Tok.key));
      expect(r.sublist(k, k + 4), [('"b', Tok.key), (r'\"', Tok.escape), ('k"', Tok.key), (':', Tok.punct)]);
    });

    test('nested structures pretty-printed', () {
      final p = prepareBody(BodyRequest(
        Uint8List.fromList(utf8.encode('{"user":{"id":7,"tags":["a",{"deep":[true,null]}]},"list":[]}')),
        'application/json',
      ));
      final d = p.pretty;
      expectCovers(d);
      expect(p.isJson, isTrue);
      expect(d.text, contains('\n      {\n        "deep": [\n'));
      expect(kindOf(d, '"deep"'), Tok.key);
      expect(kindOf(d, '"a"'), Tok.string);
      expect(d.indentUnit, 2);
      // "deep" sits four levels in: four guides.
      expect(d.levels[d.lineOf(d.text.indexOf('"deep"'))], 4);
      expect(d.levels[0], 0);
    });

    test('an unclosed string stops at the end of its line', () {
      final d = doc('{"a": "abc\n  "b": 1}', Lang.json);
      expect(kindOf(d, '"abc'), Tok.string);
      expect(kindOf(d, '"b"'), Tok.key);
      expect(kindOf(d, '1'), Tok.number);
    });

    test('NDJSON: one value per line', () {
      final d = doc('{"a":1}\n{"b":"x"}\n', Lang.json);
      expect(kindOf(d, '"a"'), Tok.key);
      expect(kindOf(d, '"b"'), Tok.key);
      expect(kindOf(d, '"x"'), Tok.string);
      expect(d.lineCount, 3);
    });

    test('words that only start like literals stay plain', () {
      final d = doc('[trueish, nullable, f]', Lang.json);
      expect(runs(d).where((e) => e.$2 == Tok.literal), isEmpty);
    });
  });

  test('server-sent events with JSON data', () {
    final d = doc('event: update\r\ndata: {"a": [1]}\r\n: keep-alive\r\nid: 42\r\ndata: plain text\r\n\r\n', Lang.sse);
    expect(kindOf(d, 'event'), Tok.key);
    expect(kindOf(d, 'update'), Tok.string);
    expect(kindOf(d, '"a"'), Tok.key);
    expect(kindOf(d, ': keep-alive'), Tok.comment);
    expect(kindOf(d, '42'), Tok.number);
    expect(kindOf(d, 'plain text'), Tok.string);
    expect(langFor('text/event-stream', ''), Lang.sse);
  });

  group('markup', () {
    test('XML: declaration, tags, attributes, text, entities, CDATA, comments', () {
      final d = doc(
        '<?xml version="1.0"?>\n<a:root xmlns:a="urn:x" id=\'7\'>\n  <name>Tom &amp; Jerry</name>\n'
        '  <!-- note -->\n  <data><![CDATA[x < y]]></data>\n  <empty/>\n</a:root>',
        Lang.markup,
      );
      expect(kindOf(d, 'xml'), Tok.keyword);
      expect(kindOf(d, 'a:root'), Tok.tag);
      expect(kindOf(d, 'xmlns:a'), Tok.attr);
      expect(kindOf(d, '"urn:x"'), Tok.string);
      expect(kindOf(d, "'7'"), Tok.string);
      expect(kindOf(d, 'Tom '), Tok.string);
      expect(kindOf(d, '&amp;'), Tok.escape);
      expect(kindOf(d, '<!-- note -->'), Tok.comment);
      expect(kindOf(d, '><![CDATA['), Tok.punct);
      expect(kindOf(d, 'x < y'), Tok.string);
      expect(kindOf(d, '/>'), Tok.punct);
      expect(kindOf(d, '</'), Tok.punct);
    });

    test('HTML: script as JavaScript, JSON script as JSON, style as CSS', () {
      final d = doc(
        '<!DOCTYPE html><html><head><style>body { color: #fff; }</style>'
        '<script type="application/ld+json">{"@type": "Thing"}</script>'
        '<SCRIPT>const n = 1; // done\n</SCRIPT></head><body class=x>Hi</body></html>',
        Lang.markup,
      );
      expect(kindOf(d, 'DOCTYPE'), Tok.keyword);
      expect(kindOf(d, 'body'), Tok.tag);
      expect(kindOf(d, 'color'), Tok.key);
      expect(kindOf(d, '#fff'), Tok.number);
      expect(kindOf(d, '"@type"'), Tok.key);
      expect(kindOf(d, 'const'), Tok.keyword);
      expect(kindOf(d, '// done'), Tok.comment);
      expect(kindOf(d, 'x'), Tok.string);
      expect(kindOf(d, 'Hi'), Tok.string);
    });

    test('an unclosed comment and an unclosed tag run to the end', () {
      final d = doc('<a>x</a><!-- open', Lang.markup);
      expect(runs(d).last, ('<!-- open', Tok.comment));
      final e = doc('<a href="x', Lang.markup);
      expect(runs(e).last, ('"x', Tok.string));
    });

    test('SVG is markup', () {
      expect(langFor('image/svg+xml', '<svg'), Lang.markup);
      final p = prepareBody(BodyRequest(Uint8List.fromList(utf8.encode('<svg width="10"><path d="M0 0"/></svg>')), 'image/svg+xml'));
      expect(kindOf(p.pretty, 'path'), Tok.tag);
    });
  });

  test('form-urlencoded with escapes', () {
    final d = doc('user=tom&pass=a%20b+c&flag&empty=', Lang.form);
    expect(runs(d), [
      ('user', Tok.key),
      ('=', Tok.punct),
      ('tom', Tok.string),
      ('&', Tok.punct),
      ('pass', Tok.key),
      ('=', Tok.punct),
      ('a', Tok.string),
      ('%20', Tok.escape),
      ('b', Tok.string),
      ('+', Tok.escape),
      ('c', Tok.string),
      ('&', Tok.punct),
      ('flag', Tok.key),
      ('&', Tok.punct),
      ('empty', Tok.key),
      ('=', Tok.punct),
    ]);
  });

  test('multipart: boundaries, part headers, a JSON part', () {
    const ct = 'multipart/form-data; boundary="XyZ"';
    const body = '--XyZ\r\n'
        'Content-Disposition: form-data; name="meta"\r\n'
        'Content-Type: application/json\r\n'
        '\r\n'
        '{"id": 1}\r\n'
        '--XyZ\r\n'
        'Content-Disposition: form-data; name="file"; filename="a.txt"\r\n'
        '\r\n'
        'hello {not json}\r\n'
        '--XyZ--\r\n';
    expect(boundaryOf(ct), 'XyZ');
    final d = doc(body, Lang.multipart, boundary: boundaryOf(ct));
    expect(kindOf(d, '--XyZ'), Tok.keyword);
    expect(kindOf(d, '--XyZ--'), Tok.keyword);
    expect(kindOf(d, 'Content-Disposition'), Tok.key);
    expect(kindOf(d, 'form-data'), Tok.string);
    expect(kindOf(d, 'name'), Tok.attr);
    expect(kindOf(d, '"meta"'), Tok.string);
    expect(kindOf(d, '"id"'), Tok.key);
    expect(runs(d).firstWhere((e) => e.$1.contains('hello')).$2, Tok.plain);
    expect(runs(d).where((e) => e.$1.contains('not json')), hasLength(1));
    // Without the Content-Type the boundary is read from the first line.
    final e = doc(body, Lang.multipart);
    expect(kindOf(e, '--XyZ'), Tok.keyword);
  });

  group('JavaScript', () {
    test('keywords, strings, templates, regex, comments, numbers, calls, keys', () {
      final d = doc(
        'const re = /a[/]b\\/c/gi; // tail\n'
        'let s = `x \${f(1 + y)} \\\${z}`;\n'
        "var o = {key: 'v', \"q\": 0x1F, big: 10n, e: 1e-3};\n"
        'return a / b; /* block */ if (!done) run(null, undefined);',
        Lang.javascript,
      );
      expect(kindOf(d, 'const'), Tok.keyword);
      expect(kindOf(d, '/a[/]b\\/c/gi'), Tok.string);
      expect(kindOf(d, '// tail'), Tok.comment);
      expect(kindOf(d, '`x '), Tok.string);
      expect(kindOf(d, r'${'), Tok.punct);
      expect(kindOf(d, 'f'), Tok.function);
      expect(kindOf(d, 'key'), Tok.key);
      expect(kindOf(d, '"q"'), Tok.key);
      expect(kindOf(d, "'v'"), Tok.string);
      expect(kindOf(d, '0x1F'), Tok.number);
      expect(kindOf(d, '10n'), Tok.number);
      expect(kindOf(d, '1e-3'), Tok.number);
      expect(kindOf(d, '/* block */'), Tok.comment);
      expect(kindOf(d, 'null'), Tok.literal);
      expect(kindOf(d, 'undefined'), Tok.literal);
      expect(kindOf(d, 'run'), Tok.function);
      // "a / b" is a division, not a regular expression.
      expect(runs(d).where((e) => e.$1.startsWith('/ b')), isEmpty);
    });

    test('an unclosed block comment and template run to the end', () {
      expect(runs(doc('x = 1; /* open', Lang.javascript)).last, ('/* open', Tok.comment));
      expect(runs(doc('x = `open\nstill', Lang.javascript)).last, ('`open\nstill', Tok.string));
    });
  });

  test('CSS: selectors, properties, values, at-rules', () {
    final d = doc(
      '@media (max-width: 600px) {\n  .card > a:hover, #main { color: #0af !important; margin: 0 4px; }\n}\n'
      '/* note */ div { background: url("x.png") rgb(1, 2, 3); font-family: "Inter", sans-serif }',
      Lang.css,
    );
    expect(kindOf(d, '@media'), Tok.keyword);
    expect(kindOf(d, '.card'), Tok.tag);
    expect(kindOf(d, 'hover'), Tok.tag);
    expect(kindOf(d, '#main'), Tok.tag);
    expect(kindOf(d, 'color'), Tok.key);
    expect(kindOf(d, '#0af'), Tok.number);
    expect(kindOf(d, '!important'), Tok.keyword);
    expect(kindOf(d, '4px'), Tok.number);
    expect(kindOf(d, '/* note */'), Tok.comment);
    expect(kindOf(d, 'url'), Tok.function);
    expect(kindOf(d, 'rgb'), Tok.function);
    expect(kindOf(d, '"Inter"'), Tok.string);
    expect(kindOf(d, 'sans-serif'), Tok.string);
  });

  group('GraphQL', () {
    test('a request body shows the query, laid out, and its variables', () {
      final body = jsonEncode({
        'operationName': 'Q',
        'query': r'query Q($id: ID!, $n: Int = 10) { user(id: $id) { name ...F friends(first: $n, where: {active: true}) '
            r'@include(if: true) { edges { node { id } } } ... on Admin { level } status } } fragment F on User { email }',
        'variables': {'id': 'u1', 'n': 3},
      });
      final p = prepareBody(BodyRequest(Uint8List.fromList(utf8.encode(body)), 'application/json'));
      final d = p.pretty;
      expectCovers(d);
      expect(d.text, startsWith('query Q(\$id: ID!, \$n: Int = 10) {\n  user(id: \$id) {\n    name\n    ...F\n'
          '    friends(first: \$n, where: {active: true}) @include(if: true) {\n      edges {\n'));
      expect(d.text, contains('    ... on Admin {\n      level\n    }\n    status\n  }\n}\n\nfragment F on User {\n  email\n}'));
      expect(d.text, contains('# operationName\n"Q"'));
      expect(d.text, contains('# variables\n{\n  "id": "u1",'));
      expect(kindOf(d, 'query'), Tok.keyword);
      expect(kindOf(d, 'Q'), Tok.function);
      expect(kindOf(d, r'$id'), Tok.attr);
      expect(kindOf(d, 'ID'), Tok.type);
      expect(kindOf(d, 'user'), Tok.key);
      expect(kindOf(d, '@include'), Tok.keyword);
      expect(kindOf(d, 'on'), Tok.keyword);
      expect(kindOf(d, 'Admin'), Tok.type);
      expect(kindOf(d, 'true'), Tok.literal);
      expect(kindOf(d, '# variables'), Tok.comment);
      expect(kindOf(d, '"id"'), Tok.key);
      // The tree still has the JSON.
      expect(p.isJson, isTrue);
      expect(p.json!.all.singleWhere((n) => n.name == 'variables').source, '{"id":"u1","n":3}');
    });

    test('a query with line breaks is kept as sent', () {
      const q = 'query {\n  me { id }\n}';
      expect(formatGraphql(q), q);
      expect(isGraphqlRequest({'query': q}), isTrue);
      expect(isGraphqlRequest({'query': 'SELECT 1'}), isFalse);
      expect(isGraphqlRequest([{'query': '{ a }'}, {'query': 'mutation M { b }'}]), isTrue);
    });

    test('raw GraphQL with comments, block strings and enum values', () {
      final d = doc('# list\nquery { items(order: DESC, note: """multi\nline""") { id } }', Lang.graphql);
      expect(kindOf(d, '# list'), Tok.comment);
      expect(kindOf(d, 'DESC'), Tok.literal);
      expect(kindOf(d, '"""multi\nline"""'), Tok.string);
      expect(kindOf(d, 'order'), Tok.attr);
    });
  });

  test('protobuf text in the same colours', () {
    final inner = [...varint(1 << 3 | 2), 1, 0x78];
    final bytes = Uint8List.fromList([
      ...varint(1 << 3 | 2), 5, ...utf8.encode('hello'),
      ...varint(2 << 3), ...varint(150),
      ...varint(3 << 3 | 2), inner.length, ...inner,
    ]);
    final p = prepareBody(BodyRequest(bytes, 'application/x-protobuf'));
    final d = p.pretty;
    expectCovers(d);
    expect(d.text, '1: "hello"\n2: 150\n3 {\n  1: "x"\n}');
    expect(runs(d).take(7), [
      ('1', Tok.key),
      (':', Tok.punct),
      ('"hello"', Tok.string),
      ('2', Tok.key),
      (':', Tok.punct),
      ('150', Tok.number),
      ('3', Tok.key),
    ]);
    final t = doc('1: 0x40490fdb  # fixed32, as float 3\n# trailers\ngrpc-status: 0', Lang.protobuf);
    expect(kindOf(t, '0x40490fdb'), Tok.number);
    expect(kindOf(t, '# fixed32, as float 3'), Tok.comment);
    expect(kindOf(t, 'grpc-status'), Tok.key);
    expect(kindOf(t, '0'), Tok.string);
  });

  test('empty body', () {
    for (final lang in Lang.values) {
      final d = CodeDoc.build('', lang: lang);
      expect(d.lineCount, 1);
      expect(d.ends, isEmpty);
      expect(codeSpan(d, 0, 0, CodeStyles.of(Look.dark)).toPlainText(), '');
      final rows = RowLayout.build(d, 40);
      expect(rows.count, 1);
    }
  });

  test('every language: the spans join back into the text', () {
    final samples = {
      Lang.plain: 'just text\n\twith a tab',
      Lang.json: '[{"a": "b\\"c"}, 1, -2.5, true]\n{"x": nul',
      Lang.sse: 'data: {"a": 1}\n\nevent: x',
      Lang.markup: '<a b="c">d &lt; e<![CDATA[f]]><!-- g --><script>let h = "i";</script><style>j{k:l}</style>',
      Lang.form: 'a=b%2Fc&d',
      Lang.multipart: '--b\r\nX: y\r\n\r\nz\r\n--b--',
      Lang.javascript: 'f(`a\${b}c`, /d/g, "e\\n", 0.5) // f',
      Lang.css: 'a{b:c;d:1px}/* e */',
      Lang.graphql: 'query Q(\$a: [Int!]) { b(c: \$a) @d { ...E } }',
      Lang.protobuf: '1 {\n  2: "x"\n}\n# trailers\ny: z',
    };
    for (final MapEntry(key: lang, value: text) in samples.entries) {
      final d = CodeDoc.build(text, lang: lang, boundary: lang == Lang.multipart ? 'b' : null);
      expectCovers(d);
      if (lang != Lang.plain) expect(d.highlighted, isTrue, reason: '$lang');
    }
  });

  group('rows', () {
    test('a long line wraps to its indent, and never splits a surrogate pair', () {
      final line = '    "k": "${'a😀b' * 30}"';
      final d = CodeDoc.build('{\n$line\n}', lang: Lang.json);
      final rows = RowLayout.build(d, 30);
      final l = 1;
      final first = rows.firstRow[l], last = rows.firstRow[l + 1];
      expect(last - first, greaterThan(3));
      final parts = <String>[];
      for (var r = first; r < last; r++) {
        expect(rows.hang(d, r), 4);
        final text = d.text.substring(rows.start[r], rows.end(d, r));
        expect(colsBetween(d.text, rows.start[r], rows.start[r] + text.trimRight().length), lessThanOrEqualTo(30 - 4));
        expect(text.startsWith(' '), isFalse);
        expect(text.codeUnitAt(0) & 0xFC00, isNot(0xDC00));
        parts.add(text);
      }
      expect(parts.join(), line.trimLeft());
    });

    test('a very long line without wrapping is cut into rows of noWrapCols', () {
      final big = 'x' * (RowLayout.noWrapCols * 2 + 5);
      final d = CodeDoc.build(big);
      final rows = RowLayout.build(d, RowLayout.noWrapCols);
      expect(rows.count, 3);
      expect(rows.rowOf(d, RowLayout.noWrapCols + 1), 1);
      expect(rows.rowOf(d, big.length - 1), 2);
    });

    test('wide characters take two columns', () {
      final d = CodeDoc.build('中文字符' * 10);
      expect(d.maxCols, 80);
      final rows = RowLayout.build(d, 30);
      expect(rows.count, 3);
    });

    test('a blank line inside a block keeps the guides', () {
      final d = CodeDoc.build('a:\n    b\n\n    c\nd');
      expect(d.indentUnit, 4);
      expect(d.levels.toList(), [0, 1, 1, 1, 0]);
    });

    test('copying a selection takes the document between its edges, in either order', () {
      final text = '{\n  "a": 1,\n\n  "b": "x\u2028y\rz"\n}';
      final d = CodeDoc.build(text, lang: Lang.json);
      final from = text.indexOf('1,'), to = text.indexOf('z"') + 1;
      expect(selectionText(d, from, to), text.substring(from, to));
      expect(selectionText(d, to, from), text.substring(from, to));
      expect(selectionText(d, from, to), contains('\n\n  "b": "x\u2028y\rz'));
      expect(selectionText(d, from, from), isNull);
      expect(selectionText(d, null, to), isNull);
    });

    test('a row is never wider than the columns it is given, however deep the indent', () {
      final deep = [for (var i = 0; i < 30; i++) '${'  ' * i}"k$i": "${'v' * (i * 3)}",'].join('\n');
      final d = CodeDoc.build('{\n$deep\n}', lang: Lang.json);
      for (final cols in [1, 5, 14, 19, 20, 21, 45]) {
        final rows = RowLayout.build(d, cols);
        for (var r = 0; r < rows.count; r++) {
          final w = rows.hang(d, r) + colsBetween(d.text, rows.start[r], rows.end(d, r));
          final text = d.text.substring(rows.start[r], rows.end(d, r));
          // Spaces at a break stay at the row's end, unseen; the rest must fit.
          final seen = rows.hang(d, r) + colsBetween(text, 0, text.trimRight().length);
          expect(seen, lessThanOrEqualTo(cols), reason: 'row $r ($w columns) at $cols columns');
        }
        // Nothing is lost: the rows of each line join back into it.
        for (var l = 0; l < d.lineCount; l++) {
          final joined = StringBuffer();
          for (var r = rows.firstRow[l]; r < rows.firstRow[l + 1]; r++) {
            joined.write(d.text.substring(rows.start[r], rows.end(d, r)));
          }
          expect(joined.toString(), d.text.substring(d.lineStarts[l] + d.lead[l], d.contentEnd(l)));
        }
      }
    });

    test('a long row is cut into pieces at whole characters', () {
      final line = '${'ab😀中' * 100}x';
      final d = CodeDoc.build(line);
      final rows = RowLayout.build(d, RowLayout.noWrapCols);
      final (starts, at) = rows.pieces(d, 0, 64);
      expect(starts.first, 0);
      expect(at.first, 0);
      for (var k = 1; k < starts.length; k++) {
        expect(d.text.codeUnitAt(starts[k]) & 0xFC00, isNot(0xDC00));
        expect(at[k], colsBetween(d.text, 0, starts[k]));
        expect(at[k] - at[k - 1], inInclusiveRange(64, 65));
      }
      expect(starts.length, greaterThan(9));
    });
  });

  test('a lone CR or a line separator inside a row is drawn, not obeyed', () {
    final d = CodeDoc.build('a\rb\u2028c\r\nd');
    expect(d.lineCount, 2);
    final span = codeSpan(d, 0, d.contentEnd(0), CodeStyles.of(Look.dark));
    expect(span.toPlainText(), 'a\u240Db\u2424c');
  });

  test('search marks every match and the current one', () {
    final d = CodeDoc.build('{"Name": "name", "x": "NAME"}', lang: Lang.json);
    final m = d.findAll('name');
    expect(m, [2, 10, 23]);
    final st = CodeStyles.of(Look.dark);
    final span = codeSpan(d, 0, d.text.length, st, matches: m, matchLength: 4, current: 1);
    expect(span.toPlainText(), d.text);
    final marked = <(String, Color?)>[];
    span.visitChildren((s) {
      if (s is TextSpan && s.text != null && s.style?.backgroundColor != null) marked.add((s.text!, s.style!.backgroundColor));
      return true;
    });
    expect(marked, [('Name', st.match), ('name', st.current), ('NAME', st.match)]);
    // A match that starts before a row still marks the row's part of it.
    final part = codeSpan(d, 4, 8, st, matches: m, matchLength: 4, current: -1);
    expect(part.toPlainText(), 'me":');
  });

  test('a body of several megabytes: time to prepare, lay out and search', () {
    final items = [
      for (var i = 0; i < 25000; i++)
        {
          'id': i,
          'name': 'Товар №$i',
          'price': i * 1.25,
          'active': i.isEven,
          'tags': ['a', 'b', null],
          'meta': {'sku': 'SKU-$i-${'x' * 40}', 'url': 'https://example.com/items/$i?ref=list'},
        },
    ];
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(items)));
    expect(bytes.length, greaterThan(4 * 1024 * 1024));
    final sw = Stopwatch()..start();
    final p = prepareBody(BodyRequest(bytes, 'application/json'));
    final prepared = sw.elapsedMilliseconds;
    expect(p.highlightSkipped, isTrue); // past 2 MB once formatted
    sw.reset();
    final full = prepareBody(BodyRequest(bytes, 'application/json', highlightAll: true));
    final highlighted = sw.elapsedMilliseconds;
    sw.reset();
    final d = full.pretty;
    final tokenizeOnly = Stopwatch()..start();
    CodeDoc.build(d.text, lang: Lang.json);
    final tokenized = tokenizeOnly.elapsedMilliseconds;
    sw.reset();
    final rows = RowLayout.build(d, 42);
    final laidOut = sw.elapsedMilliseconds;
    sw.reset();
    final hits = d.findAll('товар №2499');
    final searched = sw.elapsedMilliseconds;
    expect(full.highlightSkipped, isFalse);
    expect(d.highlighted, isTrue);
    expect(rows.count, greaterThanOrEqualTo(d.lineCount));
    expect(hits, hasLength(11));
    // ignore: avoid_print
    print('body ${(bytes.length / 1048576).toStringAsFixed(1)} MB, formatted ${(d.text.length / 1048576).toStringAsFixed(1)} MB, '
        '${d.lineCount} lines, ${d.ends.length} runs: prepare (parse, format, lines) ${prepared}ms, '
        'with highlighting ${highlighted}ms, tokenize + index alone ${tokenized}ms, wrap to 42 columns ${laidOut}ms '
        '(${rows.count} rows), search ${searched}ms');
    // Generous bounds: this runs in the isolate on a phone, the point is it stays linear.
    expect(highlighted, lessThan(15000));
    expect(laidOut, lessThan(3000));
  });

  testWidgets('only the rows near the screen are built; reveal scrolls to a match', (tester) async {
    final text = [for (var i = 0; i < 20000; i++) '  "line$i": $i,'].join('\n');
    final d = CodeDoc.build('{\n$text\n}', lang: Lang.json);
    final key = GlobalKey<CodeViewState>();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          const SizedBox(height: 300, child: Text('above')),
          CodeView(key: key, doc: d),
        ]),
      ),
    ));
    await tester.pump();
    final built = find.byType(RichText).evaluate().length;
    expect(built, lessThan(400));
    expect(find.text('1'), findsWidgets); // the first line number
    final target = d.text.indexOf('"line15000"');
    key.currentState!.reveal(target);
    await tester.pumpAndSettle();
    expect(find.text('15002'), findsOneWidget); // its line number (the '{' is line 1)
    expect(find.byType(RichText).evaluate().length, lessThan(400));
    // Without wrapping the same document scrolls sideways and still builds few rows.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ListView(children: [CodeView(doc: d, wrap: false)])),
    ));
    await tester.pump();
    expect(find.byType(RichText).evaluate().length, lessThan(400));
  });

  testWidgets('select all and copy: the text of the rows, without line numbers, indent kept', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    final body = '{\n  "a": {\n    "b": "${'long ' * 30}"\n  },\n\n  "c": [1, 2]\n}';
    final d = CodeDoc.build(body, lang: Lang.json);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ListView(children: [SizedBox(width: 400, child: CodeView(doc: d))])),
    ));
    await tester.pump();
    // Long-press a word to start a selection, then select everything and copy.
    final row = find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains('"c"'));
    await tester.longPress(row);
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    // The whole document is on screen, so all of it is copied as it is: the indent and the
    // blank line stay, the wrapped line is one line again, no line numbers.
    expect(copied, body);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  group('linear on hostile bodies', () {
    test('protobuf: thousands of varint and string fields are highlighted in linear time', () {
      Uint8List body(int count, {required bool strings}) => Uint8List.fromList([
            for (var i = 0; i < count; i++)
              ...(strings ? [...varint(2 << 3 | 2), 3, 0x61, 0x62, 0x63] : [...varint(1 << 3), ...varint(i * 7919)]),
          ]);
      for (final strings in [false, true]) {
        final small = body(5000, strings: strings), big = body(40000, strings: strings);
        prepareBody(BodyRequest(small, 'application/x-protobuf')); // warm up
        final sw = Stopwatch()..start();
        final p = prepareBody(BodyRequest(big, 'application/x-protobuf'));
        final ms = sw.elapsedMilliseconds;
        expect(p.pretty.lineCount, greaterThanOrEqualTo(40000));
        expect(p.pretty.highlighted, isTrue);
        expect(kindOf(p.pretty, strings ? '"abc"' : '7919'), strings ? Tok.string : Tok.number);
        // ignore: avoid_print
        print('protobuf, 40000 ${strings ? 'string' : 'varint'} fields: ${ms}ms');
        // Before the fix 20 s for the varints: every line searched the rest of the text.
        expect(ms, lessThan(400));
      }
    });

    test('JavaScript: an unclosed regular expression class repeated does not go quadratic', () {
      final text = '(/[' * 80000;
      final sw = Stopwatch()..start();
      final d = CodeDoc.build(text, lang: Lang.javascript);
      final ms = sw.elapsedMilliseconds;
      expectCovers(d);
      // ignore: avoid_print
      print('JavaScript "(/[" x 80000: ${ms}ms');
      expect(ms, lessThan(400)); // was 8 s
      // A regular expression after a failed one on another line is still one.
      final e = doc('x = (/[\nconst re = /a[/]b/g;', Lang.javascript);
      expect(kindOf(e, '/a[/]b/g'), Tok.string);
    });

    test('deeply nested JSON is shown as it came rather than blown up by its indent', () {
      final deep = Uint8List.fromList(utf8.encode('${'[' * 4000}${']' * 4000}'));
      expect(jsonPrettySize(deep), greaterThan(16000000));
      expect(prepareInline(deep), isFalse); // not on the UI thread
      final sw = Stopwatch()..start();
      final p = prepareBody(BodyRequest(deep, 'application/json'));
      final ms = sw.elapsedMilliseconds;
      expect(p.isJson, isTrue);
      expect(p.pretty.text.length, lessThan(10 * deep.length));
      expect(p.pretty.highlighted, isTrue);
      expect(ms, lessThan(500));
      // Ordinary JSON is still formatted, and the estimate is close to the formatted size.
      final items = jsonEncode([
        for (var i = 0; i < 500; i++) {'id': i, 'name': 'n$i', 'tags': ['a', 'b'], 'meta': {'x': null, 'y': true}},
      ]);
      final bytes = Uint8List.fromList(utf8.encode(items));
      final pretty = const JsonEncoder.withIndent('  ').convert(jsonDecode(items));
      expect(jsonPrettySize(bytes), inInclusiveRange(pretty.length * 0.9, pretty.length * 1.1));
      expect(prepareInline(bytes), isTrue);
      expect(prepareBody(BodyRequest(bytes, 'application/json')).pretty.text, pretty);
      // Not JSON: counted as it is.
      expect(jsonPrettySize(Uint8List.fromList(utf8.encode('a[[[[]]]]'))), 9);
    });
  });

  test('multipart with a boundary in mixed case, whatever the case of the Content-Type', () {
    const b = '----WebKitFormBoundary7MA4YWxkTrZu0gW';
    const ct = 'multipart/form-data; boundary=$b';
    const body = '--$b\r\nContent-Disposition: form-data; name="meta"\r\nContent-Type: application/json\r\n\r\n'
        '{"id": 1}\r\n--$b\r\nContent-Disposition: form-data; name="f"\r\n\r\nplain\r\n--$b--\r\n';
    final bytes = Uint8List.fromList(utf8.encode(body));
    // As sent, and lower-cased on the way (the boundary then matches nothing in the body).
    for (final type in [ct, ct.toLowerCase(), 'MULTIPART/FORM-DATA; BOUNDARY=$b']) {
      final p = prepareBody(BodyRequest(bytes, type));
      expectCovers(p.pretty);
      expect(p.pretty.highlighted, isTrue, reason: type);
      expect(kindOf(p.pretty, '--$b'), Tok.keyword, reason: type);
      expect(kindOf(p.pretty, '--$b--'), Tok.keyword, reason: type);
      expect(kindOf(p.pretty, 'Content-Disposition'), Tok.key, reason: type);
      expect(kindOf(p.pretty, '"id"'), Tok.key, reason: type);
    }
  });

  test('an escaped character outside the BMP stays whole', () {
    final d = doc("x = '\\😀'; y = \"\\😀\";", Lang.javascript);
    expect(kindOf(d, '\\😀'), Tok.escape);
    // Random bodies in every language: no run ends inside a surrogate pair.
    final rnd = math.Random(7);
    const alphabet = ['\\', '"', "'", '`', '/', '*', '[', ']', '{', '}', '(', ')', '\$', '#', '<', '>', '&', '%', ':', ',',
      ';', '=', '-', '\n', '\r', ' ', 'a', 'Z', '1', 'é', '😀', '中', 'true', '<!--', '*/', '\${'];
    for (final lang in Lang.values) {
      for (var n = 0; n < 200; n++) {
        final text = [for (var i = 0; i < rnd.nextInt(40); i++) alphabet[rnd.nextInt(alphabet.length)]].join();
        expectCovers(CodeDoc.build(text, lang: lang, boundary: lang == Lang.multipart ? 'a' : null));
      }
    }
  });

  test('search matches stay readable over every token colour, in every theme', () {
    for (final b in Look.values) {
      final st = CodeStyles.of(b);
      final bg = lookTheme(b).colorScheme.surfaceContainerLowest;
      final match = Color.alphaBlend(st.match, bg);
      final current = Color.alphaBlend(st.current, bg);
      for (final k in Tok.values) {
        final fg = st.colors.of(k) ?? st.base.color!;
        expect(contrast(fg, match), greaterThanOrEqualTo(3), reason: '$b $k on a match');
      }
      // The current match draws its own text colour over whatever token it covers.
      expect(contrast(st.currentText, current), greaterThanOrEqualTo(4.5), reason: '$b current match');
      final d = CodeDoc.build('{"ok": true, "s": "rail"}', lang: Lang.json);
      final span = codeSpan(d, 0, d.text.length, st, matches: d.findAll('true'), matchLength: 4, current: 0);
      final marked = <TextSpan>[];
      span.visitChildren((s) {
        if (s is TextSpan && s.style?.backgroundColor != null) marked.add(s);
        return true;
      });
      expect(marked.single.text, 'true');
      expect(marked.single.style!.color, st.currentText);
      expect(marked.single.style!.backgroundColor, st.current);
    }
  });

  test('a WebSocket text frame is coloured by how it looks', () {
    final st = CodeStyles.of(Look.dark);
    List<(String, Color?)> colours(TextSpan span) {
      final out = <(String, Color?)>[];
      span.visitChildren((s) {
        if (s is TextSpan && s.text != null) out.add((s.text!, s.style?.color));
        return true;
      });
      return out;
    }

    final json = messageSpan('{"type":"next","payload":{"n":1}}', st);
    expect(json.toPlainText(), '{"type":"next","payload":{"n":1}}');
    expect(colours(json), contains(('"type"', st.colors.key)));
    expect(colours(json), contains(('"next"', st.colors.string)));
    // Socket.IO puts its packet type before the JSON.
    final io = messageSpan('42["chat",{"text":"hi"}]', st);
    expect(colours(io), contains(('"text"', st.colors.key)));
    expect(colours(io), contains(('42', st.colors.number)));
    final xml = messageSpan('<a b="c">d</a>', st);
    expect(colours(xml), contains(('a', st.colors.tag)));
    // A line break, CR included, stays itself in a frame of several lines.
    expect(messageSpan('{"a":\r\n1}', st).toPlainText(), '{"a":\r\n1}');
    expect(colours(messageSpan('PING', st)).every((e) => e.$2 == null), isTrue);
    expect(colours(messageSpan('[${'1,' * 40000}1]', st, limit: 1000)).every((e) => e.$2 == null), isTrue);
  });

  test('the notice for a large body does not claim a size it did not measure', () {
    expect(T(true).highlightOffLarge, isNot(contains('2 МБ')));
    expect(T(false).highlightOffLarge, isNot(contains('2 MB')));
  });

  group('copying from the code view', () {
    const body = '{\n  "a": {\n    "b": "x"\n  },\n\n  "c": [1, 2]\n}';

    for (final wrap in [true, false]) {
      testWidgets('select all and copy, ${wrap ? 'wrapped' : 'scrolling sideways'}: the body as it is', (tester) async {
        final text = '{\n  "a": {\n    "b": "${'long ' * 30}"\n  },\n\n  "c": [1, 2]\n}';
        await tester.pumpWidget(page(CodeView(doc: CodeDoc.build(text, lang: Lang.json), wrap: wrap), width: 400));
        await tester.pump();
        await tester.longPress(rowOf('"c": [1, 2]'));
        await tester.pumpAndSettle();
        await selectAll(tester);
        expect(await copySelection(tester), text);
      });

      testWidgets('dragging over rows, ${wrap ? 'wrapped' : 'scrolling sideways'}: line breaks and indent kept', (tester) async {
        final d = CodeDoc.build(body, lang: Lang.json);
        await tester.pumpWidget(page(CodeView(doc: d, wrap: wrap), width: 400));
        await tester.pump();
        final a = tester.getRect(rowOf('"a": {'));
        final c = tester.getRect(rowOf('"c": [1, 2]'));
        await mouseSelect(tester, a.centerLeft + const Offset(1, 0), c.centerRight + const Offset(6, 0));
        expect(await copySelection(tester), body.substring(body.indexOf('"a"'), body.indexOf(']') + 1));
      });
    }

    testWidgets('a single row copies its characters, not the pictures drawn for them', (tester) async {
      const text = '"x\u2028y\rz"';
      await tester.pumpWidget(page(CodeView(doc: CodeDoc.build(text, lang: Lang.json)), width: 400));
      await tester.pump();
      final row = tester.getRect(rowOf('"x\u2424y\u240Dz"'));
      await mouseSelect(tester, row.centerLeft + const Offset(1, 0), row.centerRight + const Offset(6, 0));
      expect(await copySelection(tester), text);
    });

    testWidgets('select all copies the whole body, not only the rows that are built', (tester) async {
      final text = '[\n${[for (var i = 0; i < 3000; i++) '  {"id": $i, "name": "item $i"}'].join(',\n')}\n]';
      final d = CodeDoc.build(text, lang: Lang.json);
      await tester.pumpWidget(page(CodeView(doc: d), width: 400));
      await tester.pump();
      expect(find.byType(RichText).evaluate().length, lessThan(400));
      await tester.longPress(rowOf('{"id": 3, "name": "item 3"},'));
      await tester.pumpAndSettle();
      await selectAll(tester);
      expect(await copySelection(tester), text);
    });

    testWidgets('a selection stays on its text while the page scrolls and rows come and go', (tester) async {
      final text = '{\n${[for (var i = 0; i < 3000; i++) '  "line$i": $i,'].join('\n')}\n}';
      final d = CodeDoc.build(text, lang: Lang.json);
      final controller = ScrollController();
      await tester.pumpWidget(page(CodeView(doc: d), width: 400, controller: controller));
      await tester.pump();
      final from = tester.getRect(rowOf('"line2": 2,'));
      final to = tester.getRect(rowOf('"line4": 4,'));
      await mouseSelect(tester, from.centerLeft + const Offset(1, 0), to.centerRight + const Offset(6, 0));
      final selected = text.substring(text.indexOf('"line2"'), text.indexOf('"line5"') - 3);
      expect(await copySelection(tester), selected);
      // Far down: the selected rows are gone, others are built where they were on screen.
      for (final y in [2000.0, 8000.0, 30000.0]) {
        controller.jumpTo(y);
        await tester.pump();
        await tester.pump();
        expect(rowOf('"line2": 2,'), findsNothing);
        expect(await copySelection(tester), selected, reason: 'scrolled to $y');
      }
      controller.jumpTo(0);
      await tester.pump();
      await tester.pump();
      expect(await copySelection(tester), selected);
      // Back on screen, the rows show the same selection again, from where the document has it.
      List<TextSelection> marks(String row) => tester.renderObject<RenderParagraph>(rowOf(row)).selections;
      expect(marks('"line1": 1,'), isEmpty);
      expect(marks('"line3": 3,'), [const TextSelection(baseOffset: 0, extentOffset: 11)]);
      expect(marks('"line5": 5,'), isEmpty);
    });

    testWidgets('without wrapping, a selection over the pieces of a long row copies that text', (tester) async {
      final line = [for (var i = 0; i < 400; i++) 'w$i'].join(' ');
      final text = '{\n  "long": "$line",\n  "next": 1\n}';
      final d = CodeDoc.build(text, lang: Lang.json);
      await tester.pumpWidget(page(CodeView(doc: d, wrap: false), width: 400));
      await tester.pump();
      // The long row is built in pieces; drag from the start of the row before it to the end of
      // the row after it.
      final pieces = find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().startsWith('"long"'));
      expect(pieces, findsOneWidget);
      expect(tester.widget<RichText>(pieces).text.toPlainText().length, lessThan(line.length));
      final open = tester.getRect(rowOf('{'));
      final next = tester.getRect(rowOf('"next": 1'));
      await mouseSelect(tester, open.centerLeft + const Offset(1, 0), next.centerRight + const Offset(6, 0));
      expect(await copySelection(tester), text.substring(0, text.indexOf('1\n}') + 1));
    });
  });

  group('layout', () {
    testWidgets('a large font on a narrow phone: no row is wider than the text area', (tester) async {
      final lines = [for (var i = 0; i < 1100; i++) '  "n$i": "${'abcdefghij' * (i % 7)}",'];
      final d = CodeDoc.build('{\n${lines.join('\n')}\n}', lang: Lang.json);
      // 360 dp less the card and section margins; text at the largest system scale.
      for (final (width, scale) in [(304.0, 2.0), (356.0, 2.0), (304.0, 1.0)]) {
        await tester.pumpWidget(page(CodeView(doc: d), width: width, scale: scale));
        await tester.pump();
        final view = tester.getRect(find.byType(CodeView));
        var rows = 0;
        for (final e in find.byType(RichText).evaluate()) {
          final r = tester.getRect(find.byWidget(e.widget));
          if (r.top < view.top || r.top > view.bottom) continue;
          rows++;
          expect(r.right, lessThanOrEqualTo(view.right + 0.5), reason: '${(e.widget as RichText).text.toPlainText()} at $width, x$scale');
        }
        expect(rows, greaterThan(50));
      }
    });

    testWidgets('without wrapping, a minified megabyte on one line builds only what is near the screen', (tester) async {
      final js = 'function f(a){return a+1};var x="${'y' * 50}";' * 12000;
      final d = CodeDoc.build(js, lang: Lang.javascript);
      await tester.pumpWidget(page(CodeView(doc: d, wrap: false), width: 400));
      await tester.pump();
      int built() => find.byType(RichText).evaluate().fold(0, (n, e) => n + (e.widget as RichText).text.toPlainText().length);
      // Was every row whole: 120 rows of 4000 characters.
      expect(built(), lessThan(40000));
      // Scroll sideways: the pieces there are built, each one the document's text at its place.
      final hs = tester.state<ScrollableState>(find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.right));
      for (final x in [1500.0, 9000.0, 20000.0]) {
        hs.position.jumpTo(x);
        await tester.pump();
        await tester.pump();
        expect(built(), lessThan(40000));
        final viewport = tester.getRect(find.byWidget(hs.widget));
        final contentLeft = viewport.left - hs.position.pixels;
        // The first row: its pieces cover the visible width and show the text at their column.
        final pieces = <(Rect, String)>[
          for (final e in find.byType(RichText).evaluate())
            if ((e.widget as RichText).text.toPlainText().length >= 64)
              (tester.getRect(find.byWidget(e.widget)), (e.widget as RichText).text.toPlainText()),
        ].where((p) => (p.$1.top - viewport.top).abs() < 1).toList()
          ..sort((a, b) => a.$1.left.compareTo(b.$1.left));
        expect(pieces, isNotEmpty);
        expect(pieces.first.$1.left, lessThanOrEqualTo(viewport.left));
        expect(pieces.last.$1.right, greaterThanOrEqualTo(viewport.right));
        for (final (rect, text) in pieces) {
          final charW = rect.width / text.length;
          final col = ((rect.left - contentLeft) / charW).round();
          expect(text, d.text.substring(col, col + text.length), reason: 'piece at column $col');
        }
      }
    });

    testWidgets('the search field keeps room for the query, the title row does not overflow', (tester) async {
      for (final width in [316.0, 368.0]) {
        for (final scale in [1.0, 1.5, 2.0]) {
          for (final (count, current) in [(0, 0), (4567, 122)]) {
            for (final uk in [true, false]) {
              t = T(uk);
              await tester.pumpWidget(page(
                BodySearchField(
                  controller: TextEditingController(text: 'accessToken'),
                  query: 'accessToken',
                  count: count,
                  current: current,
                  onChanged: (_) {},
                  onSubmitted: (_) {},
                  onStep: (_) {},
                  onClear: () {},
                ),
                width: width,
                scale: scale,
              ));
              expect(tester.takeException(), isNull);
              final field = tester.getSize(find.byType(EditableText));
              expect(field.width, greaterThanOrEqualTo(60), reason: 'query width at $width, x$scale, $count matches');
            }
          }
          // The title row of the body: size, wrap switch and copy on one line.
          await tester.pumpWidget(page(
            Section(
              title: T(true).body,
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                const Flexible(child: Text('1.2 MB · декодовано · обрізано', maxLines: 1, overflow: TextOverflow.ellipsis)),
                IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.wrap_text, size: 20), onPressed: () {}),
                IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.copy, size: 18), onPressed: () {}),
              ]),
              child: const SizedBox(height: 10),
            ),
            width: width + 44,
            scale: scale,
          ));
          expect(tester.takeException(), isNull, reason: 'title row at $width, x$scale');
        }
      }
      t = T(false);
    });
  });
}
