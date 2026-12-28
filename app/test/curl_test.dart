import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show PlatformInt64;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/body_file.dart';
import 'package:netsieve/curl.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/screens/compose.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';

/// curl commands as requests, and the "New request" screen they fill in.

class _Core implements RustLibApi {
  final sent = <ComposeRequest>[];

  @override
  Future<PlatformInt64> crateApiSendRequest({required ComposeRequest request}) async {
    sent.add(request);
    throw Exception('test: not sent');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

final _core = _Core();

Map<String, String> _h(ComposeRequest r) => {
      for (final h in r.headers)
        if (!(h.name == 'User-Agent' && h.value == 'HttpSapsan') && !(h.name == 'Accept' && h.value == '*/*')) h.name: h.value,
    };
String _b(ComposeRequest r) => utf8.decode(r.body);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _core);
  setUp(() {
    _core.sent.clear();
    setLanguage('en');
  });

  group('parseCurl', () {
    ComposeRequest p(String s) => parseCurl(s).request;

    test('Copy as cURL (bash) of Chrome', () {
      final r = parseCurl(r"""curl 'https://api.example.com/v1/items?q=a%20b&n=1' \
  -H 'accept: application/json' \
  -H 'content-type: application/json' \
  -b 'sid=1; theme=dark' \
  -H 'user-agent: Mozilla/5.0 (X11)' \
  --data-raw $'{"text":"it\'s \u041f\u0440\u0438\u0432\u0456\u0442\\n\u0021","e":"\ud83d\ude00"}' \
  --compressed""");
      expect(r.request.method, 'POST');
      expect(r.request.url, 'https://api.example.com/v1/items?q=a%20b&n=1');
      expect(_h(r.request), {
        'accept': 'application/json',
        'content-type': 'application/json',
        'user-agent': 'Mozilla/5.0 (X11)',
        'Cookie': 'sid=1; theme=dark',
        'Accept-Encoding': 'gzip, deflate, br',
      });
      expect(_b(r.request), '{"text":"it\'s Привіт\\n!","e":"😀"}');
      expect(jsonDecode(_b(r.request)), {'text': "it's Привіт\n!", 'e': '😀'});
      expect([...r.ignored, ...r.files], isEmpty);
      expect(r.request.headers.where((h) => h.name.toLowerCase() == 'user-agent'), hasLength(1));
    });

    test('Copy as cURL (cmd) of Chrome', () {
      final r = p('curl ^"https://api.example.com/a?x=1^&y=100^%^25^" ^\r\n'
          '  -H ^"content-type: application/json^" ^\r\n'
          '  -H ^"sec-ch-ua: ^\\^"Chromium^\\^";v=^\\^"140^\\^"^" ^\r\n'
          '  --data-raw ^"^{^\\^"a^\\^":^\\^"it\'s^\\^",^\r\n\r\n^\\^"b^\\^":2^}^"');
      expect(r.url, 'https://api.example.com/a?x=1&y=100%25');
      expect(_h(r), {'content-type': 'application/json', 'sec-ch-ua': '"Chromium";v="140"'});
      expect(_b(r), '{"a":"it\'s",\n"b":2}');
    });

    test('an older cmd command, with plain quotes and carets at the line ends', () {
      final r = p('curl "https://a.example/x" ^\n  -H "A: b" ^\n  -X PUT');
      expect((r.method, r.url), ('PUT', 'https://a.example/x'));
      expect(_h(r), {'A': 'b'});
    });

    test('cmd as Chrome writes it now: quotes doubled, --url, all on one line', () {
      final r = p('curl --url ^"https://api.example.com/a^" -H ^"sec-ch-ua: ^"^"Chromium^"^";v=^"^"140^"^"^" '
          '--data-raw ^"^{^"^"name^"^":^"^"John Smith; x|y^"^",^"^"e^"^":^"^"^"^",^"^"p^"^":^"^"C:^\\^\\^\\^\\d^"^"^}^"');
      expect((r.method, r.url), ('POST', 'https://api.example.com/a'));
      expect(_h(r)['sec-ch-ua'], '"Chromium";v="140"');
      expect(jsonDecode(_b(r)), {'name': 'John Smith; x|y', 'e': '', 'p': r'C:\d'});
      final plain = p('curl "https://a.example/x" ^\r\n --data "a^b\'c" ^\r\n -H "X: ^z"');
      expect(_b(plain), "a^b'c");
      expect(_h(plain)['X'], '^z');
    });

    test('PowerShell lines', () {
      final r = p('curl --location "https://a.example/x" `\r\n--header "A: b" `\r\n--data "x=1"');
      expect((r.method, _h(r)['A'], _b(r)), ('POST', 'b', 'x=1'));
    });

    test('the backslashes browsers put before brackets go, unless curl is told not to read them', () {
      expect(p(r"curl 'https://a.example/a?f\[n\]=x&v=\{1\}'").url, 'https://a.example/a?f[n]=x&v={1}');
      expect(p(r"curl -g 'https://a.example/a?f\[n\]=x'").url, r'https://a.example/a?f\[n\]=x');
    });

    test('bytes that are not text stay the bytes they are', () {
      expect(p(r"curl https://a.example --data-binary $'\x08\x96\x01\xd1\x8f'").body, [8, 0x96, 1, 0xd1, 0x8f]);
      expect(p(r"curl https://a.example --data-binary $'💀\xff'").body, [...utf8.encode('💀'), 0xff]);
      expect(_h(p(r"curl https://a.example -H $'X: caf\xe9'")), {'X': 'café'});
    });

    test('a key that signs, or a password curl does not send openly, is not sent openly', () {
      for (final o in ['--aws-sigv4 aws:amz:us-east-1:s3', '--digest', '--ntlm']) {
        final r = parseCurl('curl https://a.example $o -u AKID:SECRET');
        expect(_h(r.request), isEmpty, reason: o);
        expect(r.ignored, contains('-u'));
      }
    });

    test('the address after options with values, known and not', () {
      expect(p('curl --trace-config ids https://a.example/').url, 'https://a.example/');
      expect(p('curl --proxy-pinnedpubkey sha256//x https://a.example/').url, 'https://a.example/');
      expect(p('curl --from-the-future x https://a.example/').url, 'https://a.example/');
      expect(p('curl --compressed a.example https://b.example').url, 'http://a.example');
    });

    test('an uploaded file is named in the folder', () {
      expect(p('curl -T "/tmp/up 1.txt" https://a.example/dir/').url, 'https://a.example/dir/up%201.txt');
      expect(p('curl -T up.txt https://a.example').url, 'https://a.example/up.txt');
      expect(p('curl -T up.txt https://a.example/to?x=/').url, 'https://a.example/to?x=/');
    });

    test('a form value as it is, however long; the type of a file', () {
      final long = 'x' * 6000000;
      final r = parseCurl('curl https://a.example -F \'a="$long\\"";type=text/csv\' -F \$\'b=l1\\nl2\' -F "f=@up.txt;type=text/csv;filename=z.csv"');
      final f = multipartFields(r.request.body, r.request.headers.last.value)!;
      expect((f[0].value.length, f[0].contentType, f[1].value, f[1].crlf), (long.length + 1, 'text/csv', 'l1\nl2', false));
      expect((f[2].isFile, f[2].contentType), (true, 'text/csv'));
      expect(r.ignored, [';filename=z.csv']);
    });

    test('a caret in a bash command stays', () {
      expect(_b(p("curl https://a.example -d 'x ^\ny' -H 'A: b'")), 'x ^\ny');
      expect(_b(p("curl https://a.example -d 'x^\"y^z'")), 'x^"y^z');
    });

    test("this app's own command comes back as it was", () {
      final r = p("curl \\\n  -X PATCH \\\n  'https://a.example/p?a=1&b=%D1%8F' \\\n  -H 'Content-Type: text/plain' \\\n"
          "  -H 'X-Empty;' \\\n  --data-raw 'it'\\''s\n two lines' \\\n  --http2");
      expect((r.method, r.url, r.http1Only), ('PATCH', 'https://a.example/p?a=1&b=%D1%8F', false));
      expect(_h(r), {'Content-Type': 'text/plain', 'X-Empty': ''});
      expect(_b(r), "it's\n two lines");
    });

    test('short options together and with their values attached', () {
      final r = parseCurl('curl -sSLkXPOST -HA:b -dx=1 -d y=2 a.example/p');
      expect((r.request.method, r.request.url, _b(r.request)), ('POST', 'http://a.example/p', 'x=1&y=2'));
      expect(_h(r.request), {'A': 'b', 'Content-Type': 'application/x-www-form-urlencoded'});
      expect(r.ignored, ['-L', '-k']);
    });

    test('--json, -G, --data-urlencode, --url-query', () {
      final j = p("curl --json '{\"a\":1}' https://a.example");
      expect((j.method, _b(j)), ('POST', '{"a":1}'));
      expect(_h(j), {'Content-Type': 'application/json', 'Accept': 'application/json'});
      expect(j.headers.where((h) => h.name == 'Accept'), hasLength(1));
      final g = p("curl -G 'https://a.example/s?k=1' --data-urlencode 'q=a b&c' --data-urlencode '=x/y' -d n=2");
      expect((g.method, g.url, g.body.length), ('GET', 'https://a.example/s?k=1&q=a+b%26c&x%2Fy&n=2', 0));
      expect(_h(g), isEmpty);
      expect(p('curl https://a.example --url-query "a=1 2"').url, 'https://a.example?a=1+2');
    });

    test('sign-in, method and version', () {
      expect(_h(p('curl -u me:pa:ss https://a.example')), {'Authorization': 'Basic ${base64.encode(utf8.encode('me:pa:ss'))}'});
      final inUrl = p('curl https://me:p%40ss@a.example/x');
      expect(inUrl.url, 'https://a.example/x');
      expect(_h(inUrl), {'Authorization': 'Basic ${base64.encode(utf8.encode('me:p@ss'))}'});
      expect(_h(p('curl --oauth2-bearer tok https://a.example')), {'Authorization': 'Bearer tok'});
      expect(p('curl -I https://a.example').method, 'HEAD');
      expect(p('curl --http1.1 https://a.example').http1Only, true);
      expect(p('curl -X delete https://a.example').method, 'DELETE');
    });

    test('a form with a file: the file is to be chosen again', () {
      final r = parseCurl("curl https://a.example/up -F 'title=Hello; world' -F 'photo=@/tmp/a b.png;type=image/png' -F 'j={\"a\":1};type=application/json' --form-string 'x=@y'");
      expect(r.files, ['/tmp/a b.png']);
      final ct = r.request.headers.singleWhere((h) => h.name == 'Content-Type').value;
      final f = multipartFields(r.request.body, ct)!;
      expect([for (final x in f) (x.name, x.isFile, x.value, x.contentType)], [
        ('title', false, 'Hello; world', null),
        ('photo', true, '', 'image/png'),
        ('j', false, '{"a":1}', 'application/json'),
        ('x', false, '@y', null),
      ]);
      expect(r.request.method, 'POST');
    });

    test('files and options that are not carried over are named', () {
      final r = parseCurl('curl -x http://p:8080 --cert c.pem --max-time 5 -o out.json --whatever -d @body.json -b jar.txt https://a.example');
      expect(r.ignored, ['-x', '--cert', '--whatever', '-b jar.txt']);
      final two = parseCurl("curl https://a.example -H @h.txt -d a=1 -d @b.txt -F 'x=<t.txt'");
      expect(two.ignored, ['-H @h.txt', '-F x=<t.txt', '-d @b.txt']);
      expect(two.files, isEmpty);
      expect(r.files, ['body.json']);
      expect((r.request.url, r.request.method, r.request.body.length), ('https://a.example', 'POST', 0));
    });

    test('the end of the command', () {
      expect(p('\$ curl https://a.example/a?x=1&y=2 | jq .').url, 'https://a.example/a?x=1&y=2');
      expect(p('curl https://a.example/a > out 2>&1').url, 'https://a.example/a');
      expect(p('curl https://a.example/a && echo -H "x: y"').headers, hasLength(2));
      expect(_h(p('curl https://a.example/a\ncurl https://b.example -H "x: y"')), isEmpty);
      expect(p('curl https://a.example/1 --next https://b.example -X PUT').method, 'GET');
    });

    test('headers: removed, default, from a file', () {
      expect([for (final h in p('curl https://a.example').headers) h.name], ['User-Agent', 'Accept']);
      expect(p("curl https://a.example -H 'User-Agent:' -H 'Accept:'").headers, isEmpty);
      expect(p("curl https://a.example -A ''").headers.map((h) => h.name), ['Accept']);
      expect(_h(p("curl https://a.example -d a=1 -H 'Content-Type:' -H 'Content-Length: 3'")), isEmpty);
    });

    test('what is not a command says why', () {
      CurlError e(String s) {
        try {
          parseCurl(s);
        } on CurlException catch (x) {
          return x.error;
        }
        fail('read: $s');
      }

      expect(e('wget https://a.example'), CurlError.notCurl);
      expect(e('curling'), CurlError.notCurl);
      expect(e(''), CurlError.notCurl);
      expect(e('curl'), CurlError.noUrl);
      expect(e('curl -X POST'), CurlError.noUrl);
      for (final s in ["curl 'https://a.example", 'curl "https://a.example', r"curl $'https://a.example", r"curl $'\"]) {
        expect(e(s), CurlError.unclosedQuote, reason: s);
      }
    });

    test('any cut of a command either reads or says why', () {
      const all = r"""curl 'https://a.example/x' -H "A: \"b\"" --data-raw $'\x41\u00\101\'' -F 'f=@"a;b";type=x' -u a:b -d @f -""";
      for (var i = 0; i <= all.length; i++) {
        for (final s in [all.substring(0, i), 'curl ${all.substring(i)}', 'curl ^"${all.substring(i)}']) {
          try {
            parseCurl(s);
          } on CurlException catch (_) {}
        }
      }
    });

    // What curl itself sends for the same command, where there is a curl to ask.
    test('the request is the one curl sends', () async {
      final got = <(String, String, String?, String?, String)>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((q) async {
        final body = await utf8.decodeStream(q);
        got.add((q.method, q.uri.toString(), q.headers.value('content-type'), q.headers.value('authorization'), body));
        await q.response.close();
      });
      final u = 'http://127.0.0.1:${server.port}';
      for (final args in [
        "'$u/a?x=1' -d 'a=1' -d b=2",
        "-G '$u/a?x=1' --data-urlencode 'q=a b&c/ї' --data-urlencode =z -d n",
        "$u/j --json '{\"a\":' --json '1}'",
        "-u 'me:п' -X PUT $u/p --data-raw \$'l1\\nl2\\t\\xd1\\x8f'",
        "$u/q -H 'Content-Type;' --data-binary \"a\\\"b\\\\c \\\$HOME\"",
        "-I $u/h",
        "$u/z --url-query 'k=a b'",
        "$u/e --data-urlencode 'a@b.c=1 2'",
        "'$u/g?a\\[1\\]=2&v=\\{3\\}'",
      ]) {
        got.clear();
        final r = await Process.run('/bin/bash', ['-c', 'curl -s $args']);
        if (r.exitCode == 127) return;
        expect(got, hasLength(1), reason: args);
        final m = p('curl $args');
        String? h(String n) => m.headers.where((x) => x.name.toLowerCase() == n).firstOrNull?.value;
        final uri = Uri.parse(m.url);
        expect((m.method, '${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}', h('content-type'), h('authorization'), _b(m)), got.single, reason: args);
      }
      await server.close(force: true);
    }, skip: !(Platform.isMacOS || Platform.isLinux));
  });

  test('hosts outside ASCII, schemes, names and passwords', () {
    expect(asciiHost('bücher.example'), 'xn--bcher-kva.example');
    expect(asciiHost('Пошта.УКР:8443'.split(':').first), 'xn--80a1acn3a.xn--j1amh');
    expect(asciiHost('例え.テスト'), 'xn--r8jz45g.xn--zckzah');
    expect(asciiHost('api.example.com'), 'api.example.com');
    expect(tidyUrl('https://bücher.example/ü'), 'https://xn--bcher-kva.example/%C3%BC');
    expect(tidyUrl('a.example/x?u=https://b.example/ü'), 'a.example/x?u=https://b.example/%C3%BC');
    expect(hasScheme('a.example/x?u=https://b.example'), false);
    expect(parseCurl('curl a.example/r?u=https://b.example').request.url, 'http://a.example/r?u=https://b.example');
    expect(splitLogin('https://a.example/x@y'), (url: 'https://a.example/x@y', login: null));
    expect(splitLogin('https://a:b@c@d.example/x'), (url: 'https://d.example/x', login: 'a:b@c'));
  });

  test('tidyUrl and withQuery', () {
    expect(tidyUrl(' https://a.example/п?q=a b"#frag '), 'https://a.example/%D0%BF?q=a%20b%22');
    expect(tidyUrl('https://a.example/a%20b?x={1}|[2]'), 'https://a.example/a%20b?x={1}|[2]');
    expect(tidyUrl('https://a.example#x'), 'https://a.example');
    expect(withQuery('https://a.example', 'a=1'), 'https://a.example?a=1');
    expect(withQuery('https://a.example?b=2', 'a=1'), 'https://a.example?b=2&a=1');
    expect(withQuery('https://a.example?', 'a=1'), 'https://a.example?a=1');
  });

  group('New request', () {
    String? clip;
    setUp(() {
      clip = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform, (c) async => c.method == 'Clipboard.getData' && clip != null ? {'text': clip} : null);
    });
    tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: const NewRequestScreen()));
      await tester.pumpAndSettle();
    }

    final url = find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == 'https://');
    final body = find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == t.bodyHint);
    final dialog = find.byType(AlertDialog);
    ScrollPosition list(WidgetTester tester) =>
        tester.state<ScrollableState>(find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first).position;
    String urlText(WidgetTester tester) => tester.widget<TextField>(url).controller!.text;

    Future<void> send(WidgetTester tester) async {
      await tester.tap(find.text(t.send));
      await tester.pumpAndSettle();
    }

    testWidgets('an address typed without a scheme goes over https, with the default headers', (tester) async {
      await open(tester);
      expect(find.text('New request'), findsOneWidget);
      await tester.enterText(url, 'a.example/p?q=a b');
      await send(tester);
      final r = _core.sent.single;
      expect((r.method, r.url, r.body.length), ('GET', 'https://a.example/p?q=a%20b', 0));
      expect([for (final h in r.headers) '${h.name}: ${h.value}'], ['User-Agent: HttpSapsan', 'Accept: */*']);
      expect(urlText(tester), 'https://a.example/p?q=a%20b');
    });

    testWidgets('a JSON body gets its type once: a row the user removed stays removed', (tester) async {
      await open(tester);
      await tester.enterText(url, 'https://a.example');
      await tester.ensureVisible(body);
      await tester.enterText(body, '{"a":1}');
      await send(tester);
      expect(_core.sent.last.headers.last, const Header(name: 'Content-Type', value: 'application/json'));
      final row = find.ancestor(of: find.text('Content-Type'), matching: find.byType(Row)).evaluate().length;
      expect(row, greaterThan(0));
      final x = find.descendant(
          of: find.ancestor(of: find.text('application/json'), matching: find.byType(Row)).last, matching: find.byIcon(Icons.close));
      await tester.ensureVisible(x);
      await tester.tap(x);
      await tester.pumpAndSettle();
      // Send is in the header: a pull of the page brings it back.
      await tester.drag(find.byType(ListView).first, const Offset(0, 150));
      await tester.pumpAndSettle();
      await send(tester);
      expect(_core.sent.last.headers.any((h) => h.name == 'Content-Type'), false);
    });

    testWidgets('a command pasted into the address fills the request in', (tester) async {
      await open(tester);
      await tester.enterText(url, "curl -L 'https://a.example/v1?x=1' -H 'X-A: b' -d a=1");
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(urlText(tester), 'https://a.example/v1');
      expect(find.text('X-A'), findsOneWidget);
      expect(find.textContaining('-L'), findsOneWidget);
      await send(tester);
      final r = _core.sent.single;
      expect((r.method, r.url, _b(r)), ('POST', 'https://a.example/v1?x=1', 'a=1'));
    });

    testWidgets('a command typed letter by letter is left alone', (tester) async {
      await open(tester);
      const cmd = 'curl https://a.example/long';
      for (var i = 1; i <= cmd.length; i++) {
        await tester.enterText(url, cmd.substring(0, i));
      }
      await tester.pumpAndSettle();
      expect(urlText(tester), cmd);
      expect(dialog, findsNothing);
    });

    testWidgets('over a filled request it asks first, and Cancel keeps all', (tester) async {
      await open(tester);
      await tester.enterText(url, 'https://mine.example');
      await tester.ensureVisible(body);
      await tester.enterText(body, 'mine');
      // The caret comes into view first.
      await tester.pumpAndSettle();
      list(tester).jumpTo(0);
      await tester.pumpAndSettle();
      await tester.enterText(url, 'curl https://other.example/a/b/c');
      await tester.pumpAndSettle();
      expect(find.text(t.curlReplaces), findsOneWidget);
      await tester.tap(find.text(t.cancel));
      await tester.pumpAndSettle();
      expect(urlText(tester), 'https://mine.example');
      list(tester).jumpTo(list(tester).maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(body).controller!.text, 'mine');
    });

    testWidgets('Import takes the command from the clipboard; an error stays in the dialog', (tester) async {
      clip = "curl 'https://a.example/clip";
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('compose-import-curl')));
      await tester.pumpAndSettle();
      expect(find.text(t.curlReplaces), findsNothing);
      await tester.tap(find.byKey(const ValueKey('curl-import')));
      await tester.pumpAndSettle();
      expect(find.text(t.curlUnclosedQuote), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('curl-text')), "curl 'https://a.example/clip'");
      await tester.tap(find.byKey(const ValueKey('curl-import')));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(urlText(tester), 'https://a.example/clip');
      // Anything else in the clipboard is not put into the dialog.
      clip = 'my secret note';
      await tester.tap(find.byKey(const ValueKey('compose-import-curl')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byKey(const ValueKey('curl-text'))).controller!.text, '');
    });

    testWidgets('no address: said so, nothing is sent; a name and password in it go as a header', (tester) async {
      await open(tester);
      await send(tester);
      expect(find.text(t.urlNeeded), findsOneWidget);
      expect(_core.sent, isEmpty);
      await tester.enterText(url, 'http://admin:s%40@192.168.1.1/status');
      await send(tester);
      final r = _core.sent.single;
      expect(r.url, 'http://192.168.1.1/status');
      expect(r.headers.last, Header(name: 'Authorization', value: basicAuth('admin:s@')));
    });

    testWidgets('a command pasted over a longer address is seen as pasted', (tester) async {
      await open(tester);
      await tester.enterText(url, 'https://api.example.com/v1/users/12345/orders');
      await tester.enterText(url, 'curl https://b.example/x');
      await tester.pumpAndSettle();
      expect(find.text(t.curlReplaces), findsOneWidget);
    });

    testWidgets('the Content-Type a command gives or removes stays', (tester) async {
      await open(tester);
      await tester.enterText(url, "curl https://a.example/x -H 'Content-Type:' -d '{\"a\":1}'");
      await tester.pumpAndSettle();
      await send(tester);
      expect(_core.sent.single.headers.any((h) => h.name.toLowerCase() == 'content-type'), false);
      expect(parseCurl("curl https://a.example -H 'content-type: application/x-protobuf' --data-binary @b.bin").typeGiven, true);
      expect(parseCurl('curl https://a.example -d a=1').typeGiven, false);
    });

    testWidgets('a file chosen for the body keeps the type the command gave', (tester) async {
      tester.view.physicalSize = const Size(1000, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const host = MethodChannel('netsieve/host');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          host, (c) async => c.method == 'pickFile' ? {'name': 'b.json', 'mime': 'application/json', 'bytes': Uint8List.fromList([1, 0, 2])} : null);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(host, null));
      await open(tester);
      await tester.enterText(url, "curl https://a.example/x -H 'Content-Type: application/x-protobuf' --data-binary @b.bin");
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.pickFile));
      await tester.pumpAndSettle();
      await send(tester);
      expect(_core.sent.single.body, [1, 0, 2]);
      expect(_core.sent.single.headers.where((h) => h.name == 'Content-Type').map((h) => h.value), ['application/x-protobuf']);
    });

    testWidgets('a file of the command is an empty field of the form', (tester) async {
      await open(tester);
      await tester.enterText(url, "curl https://a.example/up -F t=1 -F 'f=@/tmp/a.png'");
      await tester.pumpAndSettle();
      expect(find.text(t.formNoFile), findsOneWidget);
      expect(find.textContaining('/tmp/a.png'), findsOneWidget);
      await send(tester);
      final r = _core.sent.single;
      final f = multipartFields(r.body, r.headers.singleWhere((h) => h.name == 'Content-Type').value)!;
      expect([for (final x in f) x.name], ['t', 'f']);
    });
  });
}
