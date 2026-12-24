import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/common.dart';
import 'package:netsieve/widgets/kv_value.dart';

const jwt = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIn0.'
    'SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c';

Widget table(List<(String, String)> rows, {bool secrets = true, bool allSecret = false, double width = 420, double scale = 1,
        Brightness brightness = Brightness.light}) =>
    MaterialApp(
      theme: appTheme(brightness),
      home: MediaQuery(
        data: MediaQueryData(size: Size(width, 900), textScaler: TextScaler.linear(scale)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: width,
              child: KeyValueTable(rows: rows, code: true, secrets: secrets, allSecret: allSecret),
            ),
          ),
        ),
      ),
    );

/// Everything the table draws as text, joined.
String shownText(WidgetTester tester) {
  final parts = <String>[];
  for (final w in tester.widgetList(find.byWidgetPredicate((w) => w is Text || w is SelectableText || w is RichText))) {
    if (w is Text) parts.add(w.data ?? w.textSpan?.toPlainText() ?? '');
    if (w is SelectableText) parts.add(w.data ?? w.textSpan?.toPlainText() ?? '');
    if (w is RichText) parts.add(w.text.toPlainText());
  }
  return parts.join('\n');
}

void main() {
  setUp(() => t = T(false));

  group('secret detection', () {
    test('by header name, any case', () {
      for (final n in ['Authorization', 'proxy-authorization', 'Cookie', 'SET-COOKIE', 'x-api-key', 'X-Auth-Token']) {
        expect(isSecretName(n), isTrue, reason: n);
      }
    });
    test('by a part of the name', () {
      for (final n in ['access_token', 'X-CSRF-Token', 'client_secret', 'X-Session-Id', 'password', 'apiKey', 'x-api-key-2', 'api_key']) {
        expect(isSecretName(n), isTrue, reason: n);
      }
      for (final n in ['content-type', 'user-agent', 'accept', 'host', 'x-request-id']) {
        expect(isSecretName(n), isFalse, reason: n);
      }
    });
    test('a JWT anywhere in the value', () {
      expect(looksLikeJwt(jwt), isTrue);
      expect(looksLikeJwt('id=$jwt; path=/'), isTrue);
      expect(looksLikeJwt('eyJ alone'), isFalse);
      expect(looksLikeJwt('text/html'), isFalse);
    });
    test('the mask keeps the scheme, a few characters and the length', () {
      final m = maskSecret('Bearer $jwt', auth: true);
      expect(m.scheme, 'Bearer ');
      expect(m.prefix, jwt.substring(0, 8));
      expect(m.length, 'Bearer $jwt'.length);
      expect(m.shown, 'Bearer ${jwt.substring(0, 8)}••••');
      // Short secrets show none of their characters.
      expect(maskSecret('hunter2').prefix, '');
      expect(maskSecret('0123456789abcdef').prefix, '012345');
    });
    test('a scheme only in an Authorization value, and only a known one', () {
      // Without auth a first word is part of the secret: a passphrase shows no word whole.
      for (final v in ['correct horse battery staple', 'my secret pass phrase', 'Bearer $jwt']) {
        final m = maskSecret(v);
        expect(m.scheme, '', reason: v);
        expect(m.shown, '${String.fromCharCodes(v.runes.take(v.runes.length >= 32 ? 8 : 6))}••••', reason: v);
      }
      expect(maskSecret('correct horse battery staple').shown, isNot(contains('horse')));
      expect(maskSecret('Bearer $jwt', auth: true).scheme, 'Bearer ');
      expect(maskSecret('basic dXNlcjpwYXNzd29yZA==', auth: true).scheme, 'basic ');
      expect(maskSecret('AWS4-HMAC-SHA256 Credential=AKIDEXAMPLE/20261221/us-east-1/s3/aws4_request', auth: true).scheme,
          'AWS4-HMAC-SHA256 ');
      // An unknown first word in an Authorization value is not a scheme.
      expect(maskSecret('correct horse battery staple', auth: true).scheme, '');
      expect(isAuthHeader('Proxy-Authorization'), isTrue);
      expect(isAuthHeader('x-password'), isFalse);
    });
    test('secrets in a URL: query values and JWTs in the path', () {
      final long = 'https://api.example.com/v1/items?page=2&access_token=$jwt&q=a%20b';
      expect(maskUrlSecrets(long), 'https://api.example.com/v1/items?page=2&access_token=${jwt.substring(0, 8)}••••&q=a%20b');
      expect(maskUrlSecrets('wss://host/socket?token=abc123'), 'wss://host/socket?token=••••');
      expect(maskUrlSecrets('/reset/$jwt?x=1'), '/reset/${jwt.substring(0, 8)}••••?x=1');
      expect(maskUrlSecrets('/v1/search?id=$jwt#top'), '/v1/search?id=${jwt.substring(0, 8)}••••#top');
      // A passphrase in the query shows no word whole.
      expect(maskUrlSecrets('/login?password=my%20secret%20pass%20phrase'), isNot(contains('secret%20')));
      // Nothing to hide: null, so the URL stays selectable as it was.
      expect(maskUrlSecrets('https://api.example.com/v1/items?page=2&token='), isNull);
      expect(maskUrlSecrets('https://api.example.com/'), isNull);
    });
  });

  group('counts', () {
    test('Ukrainian plurals and grouping', () {
      t = T(true);
      expect(t.chars(1), '1 символ');
      expect(t.chars(3), '3 символи');
      expect(t.chars(11), '11 символів');
      expect(t.chars(22), '22 символи');
      expect(t.chars(1234), '1\u00A0234 символи');
      expect(t.bytes(5), '5 байтів');
      expect(t.bytes(1021), '1\u00A0021 байт');
      expect(t.bytes(1234567), '1\u00A0234\u00A0567 байтів');
    });
    test('English', () {
      expect(t.chars(1), '1 character');
      expect(t.chars(1234), '1,234 characters');
      expect(t.bytes(999), '999 bytes');
    });
  });

  group('KeyValueTable', () {
    testWidgets('hides an Authorization value, shows it on request, copies it unseen', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

      await tester.pumpWidget(table([('Authorization', 'Bearer $jwt'), ('Accept', 'application/json')]));
      var text = shownText(tester);
      expect(text, isNot(contains(jwt)));
      expect(text, contains('Bearer ${jwt.substring(0, 8)}••••'));
      expect(text, contains(t.chars('Bearer $jwt'.length)));
      expect(text, contains('application/json'));
      // Only the secret row has the buttons.
      expect(find.byTooltip(t.showValue), findsOneWidget);
      expect(find.byTooltip(t.copyValue), findsOneWidget);

      await tester.tap(find.byTooltip(t.copyValue));
      await tester.pump();
      expect(copied, 'Bearer $jwt');
      expect(shownText(tester), isNot(contains(jwt)));
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.byIcon(Icons.check), findsNothing);

      await tester.tap(find.byTooltip(t.showValue));
      await tester.pump();
      expect(shownText(tester), contains('Bearer $jwt'));
      expect(find.byTooltip(t.hideValue), findsOneWidget);

      await tester.tap(find.byTooltip(t.hideValue));
      await tester.pump();
      expect(shownText(tester), isNot(contains(jwt)));
      await tester.pumpAndSettle();
    });

    testWidgets('a JWT is hidden under any name; a long press copies the row whole', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

      await tester.pumpWidget(table([('x-whatever', jwt)]));
      expect(shownText(tester), isNot(contains(jwt)));
      await tester.longPress(find.text('x-whatever'), warnIfMissed: false);
      await tester.pump();
      // The name is selectable text, which takes the long press; the row's own area does it too.
      if (copied == null) {
        await tester.longPress(find.byType(InkWell).first);
        await tester.pump();
      }
      expect(copied, 'x-whatever: $jwt');
      await tester.pumpAndSettle();
    });

    testWidgets('a password with spaces in a form field shows no word of it', (tester) async {
      await tester.pumpWidget(table([('password', 'correct horse battery staple'), ('username', 'bob')]));
      final text = shownText(tester);
      expect(text, isNot(contains('horse')));
      expect(text, contains('correc••••'));
      expect(text, contains('bob'));
    });

    testWidgets('without secrets on, nothing is hidden', (tester) async {
      await tester.pumpWidget(table([('Authorization', 'Bearer $jwt')], secrets: false));
      expect(shownText(tester), contains('Bearer $jwt'));
      expect(find.byTooltip(t.showValue), findsNothing);
    });

    testWidgets('cookies: every value hidden; Set-Cookie attributes stay visible', (tester) async {
      await tester.pumpWidget(table([('sid', 'abcdefghijklmnopqrstuvwxyz0123456789\nPath=/; HttpOnly'), ('lang', 'en'), ('empty', '')],
          allSecret: true));
      final text = shownText(tester);
      expect(text, isNot(contains('abcdefghijklmnopqrstuvwxyz0123456789')));
      expect(text, contains('abcdefgh••••'));
      expect(text, contains('Path=/; HttpOnly'));
      expect(text, isNot(contains('\nen\n')));
      // An empty value has nothing to hide.
      expect(find.byTooltip(t.showValue), findsNWidgets(2));
    });

    testWidgets('a long value is folded to three lines with a caret in its own row', (tester) async {
      final long = List.generate(60, (i) => 'word$i').join(' ');
      await tester.pumpWidget(table([('x-long', long), ('x-short', 'short')]));
      expect(find.byTooltip(t.showMore), findsOneWidget);
      final folded = tester.widget<Text>(find.text(long));
      expect(folded.maxLines, foldLines);
      // The caret adds no line of its own under the value.
      final value = tester.getRect(find.text(long)), caret = tester.getRect(find.byIcon(Icons.expand_more));
      expect(caret.top, greaterThanOrEqualTo(value.top - 1));
      expect(caret.bottom, lessThan(value.bottom));
      expect(caret.left, greaterThanOrEqualTo(value.right));

      await tester.tap(find.byTooltip(t.showMore));
      await tester.pump();
      expect(find.byTooltip(t.showLess), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is SelectableText && w.data == long), findsOneWidget);

      await tester.tap(find.byTooltip(t.showLess));
      await tester.pump();
      expect(find.byTooltip(t.showMore), findsOneWidget);

      // A folded value opens by a tap on itself too.
      await tester.tap(find.text(long));
      await tester.pump();
      expect(find.byTooltip(t.showLess), findsOneWidget);
    });

    testWidgets('a value that fits three lines is not folded', (tester) async {
      await tester.pumpWidget(table([('x-medium', 'a' * 40)], width: 600));
      expect(find.byTooltip(t.showMore), findsNothing);
    });

    testWidgets('Ukrainian, dark theme and a large font', (tester) async {
      t = T(true);
      final long = List.generate(30, (i) => 'слово$i').join(' ');
      await tester.pumpWidget(table([('Cookie', 'a=$jwt'), ('x-long', long)], width: 360, scale: 2, brightness: Brightness.dark));
      expect(tester.takeException(), isNull);
      expect(shownText(tester), contains('символ'));
      expect(find.byTooltip('Показати більше'), findsOneWidget);
      expect(find.byTooltip('Показати значення'), findsOneWidget);
    });
  });
}
