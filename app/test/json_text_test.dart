import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/body_doc.dart';
import 'package:netsieve/json_text.dart';

/// JSON laid out from its own text, and bodies in the charset of their Content-Type.
void main() {
  const body = '{"ціна":14.50, "сума":100.00,"id":12345678901234567890,"e":1e3,"role":"user","role":"admin","none":{ },"list":[ ]}';

  PreparedBody prepare(String text, [String type = 'application/json']) => prepareBody(BodyRequest(Uint8List.fromList(utf8.encode(text)), type));

  test('only the white space changes: numbers, a repeated name and the order stay', () {
    const laidOut = '{\n  "ціна": 14.50,\n  "сума": 100.00,\n  "id": 12345678901234567890,\n  "e": 1e3,\n'
        '  "role": "user",\n  "role": "admin",\n  "none": {},\n  "list": []\n}';
    expect(formatJsonText(body), laidOut);
    expect(formatJsonText(laidOut), laidOut);
    expect(prepare(body).pretty.text, laidOut);
    // Text that is sent keeps its escapes too.
    expect(formatJsonText(r' {"a":"\u0416\/ {,}:[\"]"} '), '{\n  "a": "\\u0416\\/ {,}:[\\"]"\n}');
    expect(formatJsonText(' 1.0 '), '1.0');
  });

  test('what is not JSON is left to the caller', () {
    for (final s in ['', 'abc', '{"a":1,}', '{"a":1} x', "{'a':1}", '[1', '01', '{"a" 1}']) {
      expect(formatJsonText(s), isNull, reason: s);
    }
  });

  test('nesting that its indent would blow up comes back as it is', () {
    final deep = '${'[' * 100000}${']' * 100000}';
    expect(formatJsonText(deep), deep);
  });

  test('as the encoder lays it out, for whatever JSON', () {
    final rnd = math.Random(5);
    Object? make(int depth) => switch (rnd.nextInt(depth > 4 ? 5 : 8)) {
          0 => null,
          1 => rnd.nextBool(),
          2 => rnd.nextInt(1000) - 500,
          3 => String.fromCharCodes([for (var i = rnd.nextInt(8); i > 0; i--) const [0x22, 0x5c, 0x7b, 0x2c, 0x3a, 0x0a, 0x416, 0x61, 0x5d][rnd.nextInt(9)]]),
          4 => 0.25 * rnd.nextInt(9) + 0.25,
          5 => [for (var i = rnd.nextInt(5); i > 0; i--) make(depth + 1)],
          _ => {for (var i = rnd.nextInt(5); i > 0; i--) 'k"$i': make(depth + 1)},
        };
    Object? read(JsonNode n) => n.isObject
        ? {for (final e in n.all) e.name: read(e)}
        : n.isArray
            ? [for (final e in n.all) read(e)]
            : (n.isString ? n.string : jsonDecode(n.source));
    for (var i = 0; i < 500; i++) {
      final v = make(0);
      final pretty = const JsonEncoder.withIndent('  ').convert(v);
      for (final text in [jsonEncode(v), pretty, const JsonEncoder.withIndent('\r\n\t ').convert(v)]) {
        expect(formatJsonText(text), pretty);
        expect(indentJson(text, readable: true), pretty);
        expect(read(JsonNode.parse(text)!), v);
      }
    }
  });

  test('the viewers show escaped letters as letters', () {
    expect(prepare(r'{"\u043a":"\u0416\n"}').pretty.text, '{\n  "к": "Ж\\n"\n}');
  });

  test('the tree has the numbers as written and both of a repeated name', () {
    final (nodes, count) = prepare(body).json!.shown;
    expect(count, 8);
    expect([for (final n in nodes) (n.name, n.source)].take(6), [
      ('ціна', '14.50'), ('сума', '100.00'), ('id', '12345678901234567890'), ('e', '1e3'), ('role', '"user"'), ('role', '"admin"'), //
    ]);
    final long = JsonNode.parse('[${List.filled(3000, '0').join(',')}]')!.shown;
    expect((long.$1.length, long.$2), (JsonNode.shownLimit, 3000));
    expect(JsonNode.parse('[1'), isNull);
  });

  test('the variables of a GraphQL request keep their numbers', () {
    expect(prepare('{"query":"{ a }","variables":{"price":14.50,"id":12345678901234567890}}').pretty.text,
        contains('# variables\n{\n  "price": 14.50,\n  "id": 12345678901234567890\n}'));
  });

  test('a large body is not slower to prepare than by the encoder', () {
    final items = [
      for (var i = 0; i < 40000; i++) {'id': i, 'name': 'Товар $i', 'price': i * 1.25, 'tags': ['a', null], 'url': 'https://example.com/items/$i'},
    ];
    for (final text in [jsonEncode(items), jsonEncode(items).replaceAll('Товар', r'\u0422\u043e\u0432\u0430\u0440')]) {
      int time(void Function() f) {
        f(); // warm up
        final sw = Stopwatch()..start();
        f();
        return sw.elapsedMilliseconds;
      }

      final before = time(() => const JsonEncoder.withIndent('  ').convert(jsonDecode(text)));
      final now = time(() {
        jsonDecode(text);
        indentJson(text, readable: true);
        JsonNode.of(text).shown;
      });
      // ignore: avoid_print
      print('${(text.length / 1048576).toStringAsFixed(1)} M characters: ${now}ms, by the encoder ${before}ms');
      expect(now, lessThan(before * 2 + 100));
    }
  });

  group('charset', () {
    Uint8List bytes(List<int> b) => Uint8List.fromList(b);
    test('windows-1251, windows-1252 and latin1 by the Content-Type, the rest as UTF-8', () {
      // "Привіт, №1 – Її" with its euro sign.
      final cp1251 = bytes([0xcf, 0xf0, 0xe8, 0xe2, 0xb3, 0xf2, 0x2c, 0x20, 0xb9, 0x31, 0x20, 0x96, 0x20, 0xaf, 0xbf, 0x88]);
      for (final type in ['text/html; charset=windows-1251', 'text/html;Charset="Windows-1251"', "text/plain; charset='cp1251'"]) {
        expect(decodeText(cp1251, type), 'Привіт, №1 \u2013 Її€', reason: type);
        expect(textDoc(BodyRequest(cp1251, type)).text, 'Привіт, №1 \u2013 Її€');
        expect(prepareBody(BodyRequest(cp1251, type)).pretty.text, 'Привіт, №1 \u2013 Її€');
      }
      expect(decodeText(bytes([0x63, 0x61, 0x66, 0xe9, 0x80, 0xff]), 'text/plain; charset=ISO-8859-1'), 'café€ÿ');
      expect(decodeText(bytes([0x93, 0x78, 0x94]), 'text/plain; charset=windows-1252'), '\u201cx\u201d');
      final utf = bytes(utf8.encode('Їжак é'));
      for (final type in ['', 'text/plain', 'text/plain; charset=utf-8', 'text/plain; charset=unknown']) {
        expect(decodeText(utf, type), 'Їжак é');
      }
    });

    test('JSON in windows-1251 is laid out in letters', () {
      final p = prepareBody(BodyRequest(bytes([0x7b, 0x22, 0xe0, 0x22, 0x3a, 0x22, 0xff, 0x22, 0x7d]), 'application/json; charset=windows-1251'));
      expect(p.pretty.text, '{\n  "а": "я"\n}');
    });
  });
}
