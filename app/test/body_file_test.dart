import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/body_doc.dart';
import 'package:netsieve/body_file.dart';

Uint8List _b(String s) => Uint8List.fromList(utf8.encode(s));
Uint8List _cat(List<Object> xs) =>
    Uint8List.fromList([for (final x in xs) ...(x is String ? utf8.encode(x) : x as List<int>)]);

void main() {
  group('editableBody', () {
    test('plain text and JSON are editable', () {
      expect(editableBody(_b('{"a": 1}'))?.text, '{"a": 1}');
      expect(editableBody(_b('привіт\tсвіт\n'))?.crlf, false);
      expect(editableBody(Uint8List(0))?.text, '');
    });

    test('CRLF line breaks are shown as LF and remembered', () {
      final e = editableBody(_b('a\r\nb\r\n'))!;
      expect(e.text, 'a\nb\n');
      expect(e.crlf, true);
    });

    test('a BOM is kept', () {
      final e = editableBody(Uint8List.fromList([0xef, 0xbb, 0xbf, 0x61]))!;
      expect(composeBodyBytes(text: e.text, crlf: e.crlf), [0xef, 0xbb, 0xbf, 0x61]);
    });

    test('invalid UTF-8, control characters and mixed line breaks are binary', () {
      expect(editableBody(Uint8List.fromList([0x61, 0xff, 0x62])), isNull);
      expect(editableBody(Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])), isNull);
      expect(editableBody(_b('a\u0000b')), isNull);
      expect(editableBody(_b('a\u001bb')), isNull);
      expect(editableBody(_b('a\r\nb\nc')), isNull);
      expect(editableBody(_b('a\rb')), isNull);
      // gzip
      expect(editableBody(Uint8List.fromList(gzip.encode(utf8.encode('hello')))), isNull);
    });
  });

  group('composeBodyBytes', () {
    test('binary bytes go out unchanged', () {
      final bin = Uint8List.fromList([0, 1, 0xff, 0xfe, 0x0d, 0x0a]);
      expect(composeBodyBytes(binary: bin, text: 'ignored'), same(bin));
    });

    test('a CRLF body keeps its CRLF, also after editing', () {
      final src = _b('--b\r\nContent-Disposition: form-data; name="a"\r\n\r\n1\r\n--b--\r\n');
      final e = editableBody(src)!;
      expect(composeBodyBytes(text: e.text, crlf: e.crlf), src);
      expect(utf8.decode(composeBodyBytes(text: '${e.text}x\ny', crlf: true)), endsWith('--b--\r\nx\r\ny'));
    });

    test('an LF body stays LF; empty text is no body', () {
      expect(composeBodyBytes(text: 'a\nb'), _b('a\nb'));
      expect(composeBodyBytes(text: ''), isEmpty);
    });
  });

  group('parseMultipart', () {
    final png = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0xff, 0x0a, 0x2d, 0x2d];

    test('text and binary parts with CRLF', () {
      final body = _cat([
        '--XyZ\r\n',
        'Content-Disposition: form-data; name="title"\r\n\r\n',
        'Hello\r\nworld\r\n',
        '--XyZ\r\n',
        'Content-Disposition: form-data; name="file"; filename="pic.png"\r\n',
        'Content-Type: image/png\r\n\r\n',
        png,
        '\r\n--XyZ--\r\n',
      ]);
      final parts = parseMultipart(body, 'multipart/form-data; boundary=XyZ')!;
      expect(parts, hasLength(2));
      expect(parts[0].name, 'title');
      expect(parts[0].filename, isNull);
      expect(utf8.decode(parts[0].body), 'Hello\r\nworld');
      expect(parts[1].name, 'file');
      expect(parts[1].filename, 'pic.png');
      expect(parts[1].contentType, 'image/png');
      expect(parts[1].body, png);
    });

    test('LF line breaks, a quoted boundary and no closing --', () {
      final body = _cat([
        '--a"b\n',
        'Content-Disposition: form-data; name="x"\n\n',
        'one\n',
        '--a"b\n',
        'Content-Disposition: form-data; name="bin"; filename="d.bin"\n',
        'Content-Type: application/octet-stream\n\n',
        png,
      ]);
      final parts = parseMultipart(body, 'multipart/form-data; boundary="a\\"b"');
      // The quoted value is read up to the first quote; the body's first "--" line gives it then.
      expect(parts, hasLength(2));
      expect(utf8.decode(parts![0].body), 'one');
      expect(parts[1].body, png);
    });

    test('the boundary comes from the body when the header has none', () {
      final body = _b('preamble\r\n--q1\r\nContent-Disposition: form-data; name="k"\r\n\r\nv\r\n--q1--');
      final parts = parseMultipart(body, 'multipart/form-data')!;
      expect(parts.single.name, 'k');
      expect(utf8.decode(parts.single.body), 'v');
    });

    test('a longer string that starts like the boundary does not end a part', () {
      final body = _b('--b\r\nContent-Disposition: form-data; name="t"\r\n\r\nx\r\n--bb\r\ny\r\n--b--\r\n');
      final parts = parseMultipart(body, 'multipart/form-data; boundary=b')!;
      expect(utf8.decode(parts.single.body), 'x\r\n--bb\r\ny');
    });

    test('the part the body ends inside is partial', () {
      final closed = parseMultipart(_b('--b\r\nContent-Disposition: form-data; name="a"\r\n\r\n1\r\n--b--\r\n'), 'multipart/form-data; boundary=b')!;
      expect(closed.single.partial, isFalse);
      final cut = parseMultipart(_b('--b\r\nContent-Disposition: form-data; name="a"\r\n\r\n1\r\n--b\r\nContent-Disposition: form-data; name="f"\r\n\r\nabc'), 'multipart/form-data; boundary=b')!;
      expect(cut.map((p) => p.partial), [false, true]);
    });

    test('an empty part body and a body with no parts', () {
      final parts = parseMultipart(_b('--b\r\nContent-Disposition: form-data; name="e"\r\n\r\n\r\n--b--'), 'multipart/form-data; boundary=b')!;
      expect(parts.single.body, isEmpty);
      expect(parseMultipart(_b('no parts here'), 'multipart/form-data; boundary=b'), isNull);
    });

    test('prepareBody gives the parts of a multipart body', () {
      final body = _b('--b\r\nContent-Disposition: form-data; name="a"\r\n\r\n1\r\n--b--\r\n');
      expect(prepareBody(BodyRequest(body, 'multipart/form-data; boundary=b')).parts, hasLength(1));
      expect(prepareBody(BodyRequest(body, 'text/plain')).parts, isNull);
    });
  });

  group('file names', () {
    test('Content-Disposition filename, also RFC 5987, wins', () {
      expect(bodyFileName(disposition: 'attachment; filename="report 1.pdf"', url: 'https://h/x', fallback: 'f'), 'report 1.pdf');
      expect(bodyFileName(disposition: "attachment; filename*=UTF-8''%D0%B7%D0%B2%D1%96%D1%82.txt; filename=x.txt", fallback: 'f'), 'звіт.txt');
      expect(bodyFileName(disposition: 'attachment; filename="../../etc/passwd"', fallback: 'f'), 'passwd.bin');
    });

    test('a sent name without an extension gets the one of its type; one it has stays', () {
      expect(bodyFileName(disposition: 'attachment; filename="report"', fallback: 'f', contentType: 'application/pdf'), 'report.pdf');
      expect(bodyFileName(disposition: 'attachment; filename="data.v2"', fallback: 'f', contentType: 'application/pdf'), 'data.v2');
      final blob = MultipartPart(headers: const [('Content-Disposition', 'form-data; name="file"; filename="blob"'), ('Content-Type', 'image/png')], body: Uint8List(0));
      expect(partFileName(blob, 0), 'blob.png');
    });

    test('invisible and bidirectional characters do not reach the name', () {
      expect(bodyFileName(disposition: "attachment; filename*=UTF-8''invoice%E2%80%AEfdp.apk", fallback: 'f'), 'invoice_fdp.apk');
      expect(bodyFileName(disposition: "attachment; filename*=UTF-8''a%E2%80%8Bb%E2%81%A6.txt", fallback: 'f'), 'a_b_.txt');
    });

    test('a URL path that is not UTF-8 keeps its segment as sent', () {
      expect(bodyFileName(url: 'https://host/files/caf%E9.pdf', fallback: 'f', contentType: 'application/pdf'), 'caf%E9.pdf');
      expect(bodyFileName(url: 'https://h/a/%E9.bin', fallback: 'f'), '%E9.bin');
      expect(bodyFileName(url: 'https://h/a/%D0%B7.txt', fallback: 'f'), 'з.txt');
    });

    test('a Windows path in a part\'s file name is read without escapes', () {
      final win = MultipartPart(headers: const [('Content-Disposition', r'form-data; name="f"; filename="C:\Users\me\pic.png"')], body: Uint8List(0));
      expect(win.filename, r'C:\Users\me\pic.png');
      expect(partFileName(win, 0), 'pic.png');
      expect(dispositionParam(r'attachment; filename="a\"b.txt"', 'filename'), 'a"b.txt');
    });

    test('else the last segment of the URL, with the extension of the type', () {
      expect(bodyFileName(url: 'https://h/api/users/42?x=1', fallback: 'f', contentType: 'application/json; charset=utf-8'), '42.json');
      expect(bodyFileName(url: 'https://h/img/logo.png', fallback: 'f', contentType: 'image/png'), 'logo.png');
      expect(bodyFileName(url: 'https://h/a/app.apk', fallback: 'f', contentType: 'application/octet-stream'), 'app.apk');
      expect(bodyFileName(url: 'https://h/index.php', fallback: 'f', contentType: 'text/html'), 'index.php.html');
    });

    test('else the fallback', () {
      expect(bodyFileName(url: 'https://h/', fallback: 'flow-7-response', contentType: 'image/webp'), 'flow-7-response.webp');
      expect(bodyFileName(url: '', fallback: 'flow-7-request', contentType: null), 'flow-7-request.bin');
      expect(bodyFileName(fallback: 'x', contentType: 'application/problem+json'), 'x.json');
      expect(bodyFileName(fallback: 'x', contentType: 'image/jpeg'), 'x.jpg');
      expect(bodyFileName(fallback: 'x', contentType: 'application/zip'), 'x.zip');
      expect(bodyFileName(fallback: 'x', contentType: 'application/pdf'), 'x.pdf');
      expect(bodyFileName(fallback: 'x', contentType: 'text/html'), 'x.html');
      expect(bodyFileName(fallback: 'x', contentType: 'image/gif'), 'x.gif');
    });

    test('a part is named by its file name, else its field', () {
      final withFile = MultipartPart(headers: const [('Content-Disposition', 'form-data; name="f"; filename="a.png"')], body: Uint8List(0));
      final field = MultipartPart(headers: const [('Content-Disposition', 'form-data; name="meta"'), ('Content-Type', 'application/json')], body: Uint8List(0));
      final bare = MultipartPart(headers: const [], body: Uint8List(0));
      expect(partFileName(withFile, 0), 'a.png');
      expect(partFileName(field, 1), 'meta.json');
      expect(partFileName(bare, 2), 'part-3.txt');
    });

    test('the type for Downloads follows the extension', () {
      expect(mimeForName('a.png'), 'image/png');
      expect(mimeForName('a.JSON'), 'application/json');
      expect(mimeForName('a.apk'), 'application/vnd.android.package-archive');
      expect(mimeForName('a.php'), 'application/octet-stream');
      expect(mimeForName('noext'), 'application/octet-stream');
    });
  });

  group('buildMultipart', () {
    final png = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x00, 0xff];

    test('text and file parts on CRLF, the closing delimiter last', () {
      final body = buildMultipart([
        const MultipartField.text('title', 'Привіт'),
        MultipartField.file('file', filename: 'a.png', contentType: 'image/png', bytes: Uint8List.fromList(png)),
      ], 'XyZ');
      expect(
        body,
        _cat([
          '--XyZ\r\nContent-Disposition: form-data; name="title"\r\n\r\nПривіт\r\n',
          '--XyZ\r\nContent-Disposition: form-data; name="file"; filename="a.png"\r\nContent-Type: image/png\r\n\r\n',
          png,
          '\r\n--XyZ--\r\n',
        ]),
      );
    });

    test('quotes and line breaks in names cannot leave the quotes or the header line', () {
      final body = buildMultipart([
        MultipartField.file('a"\r\nX-Evil: 1', filename: 'x".php\r\n\r\nboom', contentType: 'text/plain\r\nX-Evil: 2', bytes: _b('1')),
      ], 'b');
      final text = latin1.decode(body);
      expect(text, contains('name="a%22%0D%0AX-Evil: 1"; filename="x%22.php%0D%0A%0D%0Aboom"'));
      expect(text, contains('Content-Type: text/plain X-Evil: 2\r\n'));
      expect(text.split('\r\n').where((l) => l.startsWith('X-Evil')), isEmpty);
      final parts = parseMultipart(body, multipartContentType('b'))!;
      expect(parts.single.headers.length, 2);
      expect(parts.single.name, 'a%22%0D%0AX-Evil: 1');
      expect(parts.single.body, _b('1'));
    });

    test('a file without a type goes as octet-stream; an empty file field as filename=""', () {
      final text = utf8.decode(buildMultipart([
        MultipartField.file('f', filename: 'x', bytes: Uint8List(0)),
        const MultipartField.file('g'),
      ], 'b'));
      expect(text, contains('name="f"; filename="x"\r\nContent-Type: application/octet-stream\r\n'));
      expect(text, contains('name="g"; filename=""\r\nContent-Type: application/octet-stream\r\n\r\n\r\n'));
    });

    test('a text field with CRLF breaks sends them so', () {
      final text = utf8.decode(buildMultipart([const MultipartField.text('m', 'a\nb', crlf: true)], 'b'));
      expect(text, contains('\r\n\r\na\r\nb\r\n--b--'));
    });

    test('random boundaries differ and fit the content type', () {
      final a = randomBoundary(), b = randomBoundary();
      expect(a, isNot(b));
      expect(RegExp(r'^[-A-Za-z0-9]{40,70}$').hasMatch(a), isTrue);
      expect(multipartContentType(a), 'multipart/form-data; boundary=$a');
      final fields = [MultipartField.text('x', 'has --$a inside')];
      expect(boundaryFits(fields, a), isFalse);
      expect(boundaryFits(fields, b), isTrue);
    });
  });

  group('multipartFields', () {
    final png = [0x89, 0x50, 0x4e, 0x47, 0x00, 0xff, 0x0d, 0x0a];
    final captured = _cat([
      '--orig\r\nContent-Disposition: form-data; name="title"\r\n\r\nline1\r\nline2\r\n',
      '--orig\r\nContent-Disposition: form-data; name="meta"\r\nContent-Type: application/json\r\n\r\n{"a":1}\r\n',
      '--orig\r\nContent-Disposition: form-data; name="file"; filename="C:\\pics\\a.png"\r\nContent-Type: image/png\r\n\r\n',
      png,
      '\r\n--orig\r\nContent-Disposition: form-data; name="blob"\r\n\r\n',
      [0x00, 0xfe, 0x01],
      '\r\n--orig--\r\n',
    ]);
    const ct = 'multipart/form-data; boundary=orig';

    test('text, typed text, file and binary parts become fields', () {
      final f = multipartFields(captured, ct)!;
      expect(f.map((x) => x.name), ['title', 'meta', 'file', 'blob']);
      expect(f[0].isFile, isFalse);
      expect(f[0].value, 'line1\nline2');
      expect(f[0].crlf, isTrue);
      expect(f[1].contentType, 'application/json');
      expect(f[2].isFile, isTrue);
      expect(f[2].filename, 'C:\\pics\\a.png');
      expect(f[2].bytes, png);
      expect(f[3].isFile, isTrue);
      expect(f[3].filename, isNull);
      expect(f[3].bytes, [0x00, 0xfe, 0x01]);
    });

    test('built again with a new boundary, the parts are the same', () {
      final rebuilt = buildMultipart(multipartFields(captured, ct)!, 'NEW');
      final a = parseMultipart(captured, ct)!;
      final b = parseMultipart(rebuilt, multipartContentType('NEW'))!;
      expect(b.length, a.length);
      for (var i = 0; i < a.length; i++) {
        expect(b[i].name, a[i].name);
        expect(b[i].header('content-disposition')!.contains('filename'), a[i].header('content-disposition')!.contains('filename'));
        expect(dispositionParam(b[i].header('content-disposition')!, 'filename', raw: true),
            dispositionParam(a[i].header('content-disposition')!, 'filename', raw: true));
        expect(b[i].contentType, a[i].contentType ?? (a[i].filename != null || i == 3 ? 'application/octet-stream' : null));
        expect(b[i].body, a[i].body);
      }
    });

    test('not a form: another type, a part with no name, a body cut short', () {
      expect(multipartFields(captured, 'multipart/mixed; boundary=orig'), isNull);
      expect(multipartFields(_b('--b\r\nContent-Type: text/plain\r\n\r\nx\r\n--b--\r\n'), 'multipart/form-data; boundary=b'), isNull);
      expect(
        multipartFields(_b('--b\r\nContent-Disposition: form-data; name="f"; filename="v.mp4"\r\n\r\n0123'), 'multipart/form-data; boundary=b'),
        isNull,
      );
      expect(multipartFields(_b('just text'), 'multipart/form-data; boundary=b'), isNull);
    });

    test('cut short on a part boundary: no closing delimiter, not a form', () {
      const ct = 'multipart/form-data; boundary=b';
      const one = '--b\r\nContent-Disposition: form-data; name="a"\r\n\r\n1\r\n';
      expect(multipartFields(_b('$one--b--\r\n'), ct), hasLength(1));
      expect(multipartFields(_b('$one--b'), ct), isNull);
      expect(multipartFields(_b('$one--b\r\n'), ct), isNull);
    });
  });
}
