import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/format.dart';
import 'package:netsieve/l10n.dart';

void main() {
  tearDown(() => t = T.of('en'));

  test('English keeps the decimal point and short units', () {
    t = T.of('en');
    expect(formatSize(512), '512 B');
    expect(formatSize(1536), '1.5 KB');
    expect(formatSize(3 * 1024 * 1024), '3.0 MB');
    expect(formatDuration(250), '250 ms');
    expect(formatDuration(1500), '1.5 s');
  });

  test('other languages use a decimal comma and their own units', () {
    t = T.of('fr');
    expect(formatSize(1536), '1,5 ko');
    expect(formatSize(10 * 1024 * 1024), '10,0 Mo');
    t = T.of('uk');
    expect(formatSize(1536), '1,5 КБ');
    expect(formatDuration(250), '250 мс');
    expect(formatDuration(1500), '1,5 с');
    t = T.of('ru');
    expect(formatSize(512), '512 Б');
    t = T.of('de');
    expect(formatDuration(1500), '1,5 s');
    t = T.of('pt-BR');
    expect(formatSize(1536), '1,5 KB');
    t = T.of('tr');
    expect(formatDuration(1500), '1,5 sn');
  });

  test('a decimal comma does not look like the thousands separator', () {
    for (final lang in ['de', 'es', 'pt-BR', 'tr', 'id']) {
      t = T.of(lang);
      expect(t.decimal(1234.5, 1), '1.234,5', reason: lang);
      expect(formatSize(1536), startsWith('1,5 '), reason: lang);
    }
  });
}
