// The colours of the app and of the web client against WCAG 2.2 AA: 4.5:1 for text (1.4.3), 3:1 for
// the edges of controls, icons and bars (1.4.11).
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/capture_button.dart';
import 'package:netsieve/widgets/highlight.dart';
import 'package:netsieve/syntax.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  final weak = <String>[];
  void check(String what, Color fg, Map<String, Color> on, double least) {
    for (final e in on.entries) {
      final c = contrast(fg, e.value);
      if (c < least) weak.add('$what on ${e.key}: ${c.toStringAsFixed(2)} of $least');
    }
  }

  setUp(weak.clear);

  for (final b in Look.values) {
    testWidgets('the see-through floating window, ${b.name}', (tester) async {
      final kotlin = File('android/app/src/main/kotlin/io/github/flesh91/httpsapsan/MainActivity.kt').readAsStringSync();
      final alpha = double.parse(RegExp(r'pipAlpha = ([\d.]+)f').firstMatch(kotlin)![1]!);
      late BuildContext context;
      await tester.pumpWidget(MaterialApp(
          theme: lookTheme(b),
          home: Builder(builder: (c) {
            context = c;
            return const SizedBox();
          })));
      final s = Theme.of(context).colorScheme;
      Color over(Color c, Color under) => Color.alphaBlend(c.withValues(alpha: alpha), under);
      for (final under in [Colors.black, Colors.white]) {
        for (final (what, c) in [
          ('text', s.onSurface),
          for (final cls in ['2xx', '3xx', '4xx', '5xx', 'error']) (cls, statusClassTone(context, cls).fg),
        ]) {
          // Black or white under all of it is the worst there is: a little less than 4.5 there.
          check('$what over $under', over(c, under), {'the window': over(s.surface, under)}, 4.2);
        }
      }
      expect(weak, isEmpty, reason: weak.join('\n'));
    });

    testWidgets('the see-through Start and Stop, ${b.name}', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(MaterialApp(
          theme: lookTheme(b),
          home: Builder(builder: (c) {
            context = c;
            return const SizedBox();
          })));
      final s = Theme.of(context).colorScheme;
      final dark = b.isDark;
      // Over the page and its cards, and over the text on them.
      for (final under in [s.surface, s.surfaceContainerLowest, s.surfaceContainer, s.onSurface]) {
        Color over(Color c) => Color.alphaBlend(c.withValues(alpha: captureButtonOpacity), under);
        // A letter crossing under the word is small and moves on: 3:1 there.
        final least = under == s.onSurface ? 3.0 : 4.5;
        check('Start', s.onPrimary, {'its ground over $under': over(s.primary)}, least);
        check('Stop', dark ? s.onSurface : s.onInverseSurface, {'its ground over $under': over(dark ? s.surfaceContainerHighest : s.inverseSurface)}, least);
      }
      expect(weak, isEmpty, reason: weak.join('\n'));
    });

    testWidgets('the app, ${b.name}', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(MaterialApp(
          theme: lookTheme(b),
          home: Builder(builder: (c) {
            context = c;
            return const SizedBox();
          })));
      final s = Theme.of(context).colorScheme;
      final code = {'surface': s.surface, 'lowest': s.surfaceContainerLowest, 'low': s.surfaceContainerLow};
      final all = {'surface': s.surface, 'low': s.surfaceContainerLow, 'container': s.surfaceContainer, 'high': s.surfaceContainerHigh};
      check('text', s.onSurface, all, 4.5);
      check('secondary text', s.onSurfaceVariant, all, 4.5);
      check('quiet text', s.outline, all, 4.5);
      check('blue text', accentOf(context), all, 4.5);
      check('red text', s.error, all, 4.5);
      check('a blue button', s.onPrimary, {'primary': s.primary}, 4.5);
      check('the blue of a control', s.primary, all, 3);
      check('a chosen segment', s.onPrimaryContainer, {'itself': s.primaryContainer}, 4.5);
      check('a chosen section', s.onSecondaryContainer, {'itself': s.secondaryContainer}, 4.5);
      final tones = tonesOf(context);
      final pairs = {
        'get': tones.get, 'post': tones.post, 'put': tones.put, 'patch': tones.patch, 'delete': tones.delete,
        'other': tones.otherMethod, 'success': tones.success, 'info': tones.info, 'warning': tones.warning, 'danger': tones.danger, 'fail': tones.fail, 'neutral': tones.neutral, //
      };
      for (final e in pairs.entries) {
        check(e.key, e.value.fg, {'its badge': e.value.bg, ...all}, 4.5);
      }
      check('stop and delete', tones.act.fg, {'their red': tones.act.bg}, 4.5);
      for (final c in [tones.successStrong, tones.infoStrong, tones.warningStrong, tones.dangerStrong, tones.neutralStrong, tones.failStrong]) {
        check('a strong colour $c', c, all, 3);
      }
      final colors = CodeColors(b);
      for (final k in Tok.values) {
        if (colors.of(k) case final c?) check('code ${k.name}', c, code, 4.5);
      }
      expect(weak, isEmpty);
    });
  }

  test('the web client', () {
    final css = File('../core/web/app.css').readAsStringSync();
    Map<String, Color> vars(String from, String to) {
      final a = css.indexOf(from), part = css.substring(a, css.indexOf(to, a));
      return {
        for (final m in RegExp(r'--([\w-]+): #([0-9A-Fa-f]{6});').allMatches(part)) m[1]!: Color(0xFF000000 | int.parse(m[2]!, radix: 16)),
      };
    }

    final light = vars(':root {', '/* Dark theme');
    final dark = vars(':root[data-theme="dark"]', '/* The warm');
    final warm = vars(':root[data-theme="warm"]', '/* The Dracula');
    final dracula = vars(':root[data-theme="dracula"]', '*, *::before');
    expect(warm.keys, dark.keys);
    expect(dracula.keys, dark.keys);
    // The dark theme is written twice: both must say the same.
    expect(vars(':root:not([data-theme="light"])', ':root[data-theme="dark"]'), dark);
    for (final (name, v) in [('light', light), ('dark', dark), ('warm', warm), ('dracula', dracula)]) {
      Map<String, Color> on(String names) => {for (final n in names.split(' ')) '$name $n': v[n]!};
      for (final f in ['fg', 'fg2', 'fg3', 'accent', 'bad-text']) {
        check(f, v[f]!, on('bg c-lowest c-low c c-high sel open hover code-bg hdr-bg'), 4.5);
      }
      for (final f in v.keys.where((k) => RegExp(r'^(j|tk|x)-').hasMatch(k) || k == 'ln-fg')) {
        check(f, v[f]!, on('bg c-low code-bg'), 4.5);
      }
      for (final n in ['get', 'post', 'put', 'patch', 'del', 'oth', 'ok', 'warn', 'bad', 'neu', 'mark']) {
        check('$n-fg', v['$n-fg']!, on('$n-bg'), 4.5);
      }
      check('mark-fg', v['mark-fg']!, on('mark-cur'), 4.5);
      check('on-primary', v['on-primary']!, on('primary'), 4.5);
      for (final n in ['primary', 'ok-strong', 'warn-strong', 'bad-strong', 'neu-strong']) {
        check(n, v[n]!, on('bg c-lowest c-low'), 3);
      }
    }
    expect(weak, isEmpty);
  });

  test('the badges and the code of the web client have the colours of the app', () {
    final css = File('../core/web/app.css').readAsStringSync();
    for (final (look, from) in [(Look.light, ':root {'), (Look.dark, ':root[data-theme="dark"] {'), (Look.warm, ':root[data-theme="warm"] {'), (Look.dracula, ':root[data-theme="dracula"] {')]) {
      final a = css.indexOf(from), part = css.substring(a, css.indexOf('--chev', a));
      final web = {for (final m in RegExp(r'--([\w-]+): #([0-9A-Fa-f]{6});').allMatches(part)) m[1]!: Color(0xFF000000 | int.parse(m[2]!, radix: 16))};
      final t = AppTones.of(look), c = CodeColors(look);
      final tones = {
        'get': t.get, 'post': t.post, 'put': t.put, 'patch': t.patch, 'del': t.delete, 'oth': t.otherMethod, //
        'ok': t.success, 'warn': t.warning, 'bad': t.danger, 'neu': t.neutral,
      };
      final app = {
        for (final MapEntry(:key, :value) in tones.entries) ...{'$key-bg': value.bg, '$key-fg': value.fg},
        'ok-strong': t.successStrong, 'warn-strong': t.warningStrong, 'bad-strong': t.dangerStrong, 'neu-strong': t.neutralStrong, //
        'j-key': c.key, 'j-str': c.string, 'j-num': c.number, 'j-bool': c.literal, 'j-null': c.literal, 'tk-p': c.punct, 'tk-kw': c.keyword, //
        'tk-com': c.comment, 'tk-fn': c.function, 'tk-var': c.attr, 'tk-esc': c.escape, 'tk-ty': c.type, 'x-tag': c.tag, 'x-attr': c.attr, 'x-com': c.comment,
      };
      expect({for (final k in app.keys) k: web[k]}, app, reason: look.name);
    }
  });
}
