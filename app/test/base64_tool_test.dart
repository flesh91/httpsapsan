import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/base64_tool.dart';
import 'package:netsieve/json_text.dart';

void main() {
  group('decode', () {
    test('standard with padding', () {
      expect(bytesAsUtf8(tryDecodeBase64('c29tZUlkLDI3MA==')!), 'someId,270');
    });
    test('without padding', () {
      expect(bytesAsUtf8(tryDecodeBase64('c29tZUlkLDI3MA')!), 'someId,270');
    });
    test('url-safe alphabet', () {
      final std = base64.encode(utf8.encode('a+b/c?d=e'));
      final url = std.replaceAll('+', '-').replaceAll('/', '_').replaceAll('=', '');
      expect(bytesAsUtf8(tryDecodeBase64(url)!), 'a+b/c?d=e');
    });
    test('invalid characters', () => expect(tryDecodeBase64('not base64!'), isNull));
    test('wrong length', () => expect(tryDecodeBase64('abcde'), isNull));
    test('empty', () => expect(tryDecodeBase64(''), isNull));
  });

  group('encode', () {
    test('standard padded', () => expect(encodeBase64('someId,270'), 'c29tZUlkLDI3MA=='));
    test('no padding', () => expect(encodeBase64('someId,270', padded: false), 'c29tZUlkLDI3MA'));
    test('url-safe', () {
      final e = encodeBase64(' barr??>>', urlSafe: true);
      expect(e.contains('+'), isFalse);
      expect(e.contains('/'), isFalse);
      expect(bytesAsUtf8(tryDecodeBase64(e)!), ' barr??>>');
    });
    test('round trips cyrillic', () {
      const s = 'Привіт, світ 1,2,3';
      expect(bytesAsUtf8(tryDecodeBase64(encodeBase64(s))!), s);
    });
  });

  group('looksLikeBase64', () {
    test('base64 of readable text', () => expect(looksLikeBase64('eyJpZCI6MjcwfQ=='), isTrue));
    test('a plain short word is not flagged', () => expect(looksLikeBase64('orders'), isFalse));
    test('a readable word that is long enough but not base64 text', () {
      // "administrators1" is valid-ish charset but decodes to a non-text blob.
      expect(looksLikeBase64('administratorsX'), isFalse);
    });
    test('a hex id is not flagged', () => expect(looksLikeBase64('a1b2c3d4e5f60718'), isFalse));
    test('spaces are not base64', () => expect(looksLikeBase64('hello world value'), isFalse));
    test('encoded JSON is flagged', () => expect(looksLikeBase64(encodeBase64('{"someId":270}')), isTrue));
  });

  group('Decoded', () {
    test('text', () {
      final d = Decoded.of('c29tZUlkLDI3MA==');
      expect(d.valid, isTrue);
      expect(d.binary, isFalse);
      expect(d.text, 'someId,270');
    });
    test('binary shows hex', () {
      final d = Decoded.of(base64.encode([0x00, 0xFF, 0x10, 0x80]));
      expect(d.valid, isTrue);
      expect(d.binary, isTrue);
      expect(d.text, '00 ff 10 80');
    });
    test('invalid', () => expect(Decoded.of('!!!').valid, isFalse));
  });

  group('jsonHasBase64', () {
    final b64 = encodeBase64('{"userId":42,"role":"admin"}');

    test('a base64 string value', () {
      expect(jsonHasBase64(JsonNode.parse('{"data":"$b64"}')!), isTrue);
    });
    test('nested in an object', () {
      expect(jsonHasBase64(JsonNode.parse('{"a":{"b":"$b64"}}')!), isTrue);
    });
    test('inside an array', () {
      expect(jsonHasBase64(JsonNode.parse('["$b64"]')!), isTrue);
    });
    test('plain fields are not base64', () {
      expect(jsonHasBase64(JsonNode.parse('{"name":"hello world","n":7,"ok":true}')!), isFalse);
    });
    test('short words are not base64', () {
      expect(jsonHasBase64(JsonNode.parse('["short","words","tiny"]')!), isFalse);
    });
    test('stops within the budget', () {
      final many = List.generate(50, (i) => '"v$i"').join(',');
      expect(jsonHasBase64(JsonNode.parse('[$many]')!, budget: 3), isFalse);
    });
  });
}
