import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/root.dart';
import 'package:netsieve/screens/settings.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';

/// Settings: a short first screen, the rare switches and the hosts each a tap away.

/// The core's automatic list: what an app refused, until it is forgotten.
class _Core implements RustLibApi {
  List<String> auto = [];
  @override
  Future<List<String>> crateApiAutoBypassedHosts() async => [...auto];
  @override
  Future<void> crateApiForgetAutoBypass({String? host, String? package}) async => host == null ? auto.clear() : auto.remove(host);
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  final core = _Core();
  RustLib.initMock(api: core);

  setUp(() {
    setLanguage('en');
    core.auto = [];
    capture.settings = AppSettings();
    capture.debugSaveSettings = () async {};
    capture.root = RootState.granted;
  });
  tearDown(() {
    capture.settings = AppSettings();
    capture.debugSaveSettings = null;
    capture.root = RootState.absent;
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: const SettingsScreen()));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    // Further down the list than what is built.
    await tester.scrollUntilVisible(find.byKey(ValueKey(key)), 100, scrollable: find.byType(Scrollable).first);
    // Not at the top edge, where the header is over it.
    await Scrollable.ensureVisible(tester.element(find.byKey(ValueKey(key))), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('the theme picked is the one of the app, and stays picked', (tester) async {
    addTearDown(() => themeChoice.value = ThemeChoice.system);
    await tester.pumpWidget(ValueListenableBuilder(
      valueListenable: themeChoice,
      builder: (_, choice, _) =>
          MaterialApp(theme: appTheme(Brightness.light), darkTheme: lookTheme(choice.whenDark), themeMode: choice.mode, home: const SettingsScreen()),
    ));
    await tester.pumpAndSettle();
    Look look() => Theme.of(tester.element(find.byKey(const ValueKey('settings-theme')))).look;
    expect(look(), Look.light);
    for (final (name, want) in [('warm', Look.warm), ('dracula', Look.dracula), ('dark', Look.dark), ('light', Look.light)]) {
      await tester.tap(find.descendant(of: find.byKey(const ValueKey('settings-theme')), matching: find.byType(PopupMenuButton<String>)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.themeName(name)).last);
      await tester.pumpAndSettle();
      expect(capture.settings.theme, name);
      // What applying the settings does.
      themeChoice.value = ThemeChoice.of(capture.settings.theme);
      await tester.pumpAndSettle();
      expect(look(), want);
      expect(AppSettings.fromJson(capture.settings.toJson()).theme, name);
    }
    expect(ThemeChoice.of('not a theme'), ThemeChoice.system);
  });

  testWidgets('accepting any server certificate is named on the first screen while it is on', (tester) async {
    await pump(tester);
    expect(find.text(t.insecureOn), findsNothing);
    await tap(tester, 'settings-advanced');
    await tap(tester, 'settings-insecure');
    expect(capture.settings.upstreamInsecure, isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(t.insecureOn), findsOneWidget);
  });

  testWidgets('requests are kept unless turned off, and the core is told', (tester) async {
    await pump(tester);
    expect(capture.settings.keepHistory, isTrue);
    expect(capture.settings.toCore().keepHistory, isTrue);
    await tap(tester, 'settings-history');
    expect(capture.settings.keepHistory, isFalse);
    expect(capture.settings.toCore().keepHistory, isFalse);
    expect(AppSettings.fromJson(capture.settings.toJson()).keepHistory, isFalse);
    // Settings saved before the switch was there.
    expect(AppSettings.fromJson({}).keepHistory, isTrue);
  });

  testWidgets('the blur is on until turned off, and stays off', (tester) async {
    await pump(tester);
    expect(AppSettings.fromJson({}).blur, isTrue);
    await tap(tester, 'settings-blur');
    expect(capture.settings.blur, isFalse);
    expect(AppSettings.fromJson(capture.settings.toJson()).blur, isFalse);
    await tap(tester, 'settings-blur');
    expect(capture.settings.blur, isTrue);
  });

  testWidgets('what decryption off means is said only while it is off', (tester) async {
    await pump(tester);
    expect(find.text(t.decryptHttpsText), findsNothing);
    await tester.tap(find.text(t.decryptHttps));
    await tester.pumpAndSettle();
    expect(capture.settings.decryptTls, isFalse);
    expect(find.text(t.decryptHttpsText), findsOneWidget);
  });

  testWidgets('the hosts without decryption: listed, automatic, and the counts after a change', (tester) async {
    core.auto = ['a.example.com', 'b.example.com'];
    capture.settings.bypassHosts = ['*.bank.example'];
    await pump(tester);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('settings-hosts')), 100, scrollable: find.byType(Scrollable).first);
    expect(find.text(t.undecryptedHostsCounts(1, 2)), findsOneWidget);
    await tap(tester, 'settings-hosts');
    expect(find.text('*.bank.example'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '*.bank.example\n\n pay.example.com ');
    expect(capture.settings.bypassHosts, ['*.bank.example', 'pay.example.com']);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'a.example.com'), matching: find.byIcon(Icons.close)));
    await tester.pumpAndSettle();
    expect(core.auto, ['b.example.com']);
    expect(find.text('a.example.com'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(t.undecryptedHostsCounts(2, 1)), findsOneWidget);
    // All forgotten: the automatic part goes with its last host.
    await tap(tester, 'settings-hosts');
    await tester.tap(find.text(t.resetAll));
    await tester.pumpAndSettle();
    expect(core.auto, isEmpty);
    expect(find.text(t.resetAll), findsNothing);
  });

  testWidgets('decisions in notifications: what it does, or why it cannot now', (tester) async {
    var shown = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (call) async {
      return switch (call.method) { 'holdNotificationsShown' => shown, 'notificationsAllowed' => true, _ => null };
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), null));
    await pump(tester);
    expect(find.text(t.holdNotifyText), findsOneWidget);
    await tap(tester, 'settings-hold-notify');
    expect(capture.settings.holdNotify, isTrue);
    expect(AppSettings.fromJson(capture.settings.toJson()).holdNotify, isTrue);
    expect(find.text(t.holdNotifyBlocked), findsNothing);
    await tap(tester, 'settings-hold-notify');
    expect(capture.settings.holdNotify, isFalse);
    shown = false;
    await tap(tester, 'settings-hold-notify');
    // Without the floating window there is nothing to fall back to, and it does not say so.
    expect(find.text('${t.holdNotifyBlocked} ${t.holdNotifyBlockedFloating}'), findsOneWidget);
    await capture.updateSettings((s) => s.floating = false);
    await tester.pumpAndSettle();
    expect(find.text(t.holdNotifyBlocked), findsOneWidget);
    expect(find.text(t.openSettings), findsOneWidget);
    await tap(tester, 'settings-hold-notify');
    expect(find.text(t.openSettings), findsNothing);
  });

  testWidgets('of an address pasted among the hosts the host is taken, and what is no host is named', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: const UndecryptedHostsScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'https://bank.example.com/login\n*.a.com, b.com:443\nне-хост');
    await tester.pumpAndSettle();
    expect(capture.settings.bypassHosts, ['bank.example.com', '*.a.com', 'b.com']);
    expect(find.text(t.hostInvalid('не-хост')), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'bank.example.com');
    await tester.pumpAndSettle();
    expect(find.textContaining('не-хост'), findsNothing);
  });

  test('the look told to the web page: the phone decides only when the theme is its own', () {
    expect(ThemeChoice.system.now(Brightness.light), Look.light);
    expect(ThemeChoice.system.now(Brightness.dark), Look.dark);
    for (final phone in Brightness.values) {
      expect(ThemeChoice.light.now(phone), Look.light);
      expect(ThemeChoice.dark.now(phone), Look.dark);
      expect(ThemeChoice.warm.now(phone), Look.warm);
      expect(ThemeChoice.dracula.now(phone), Look.dracula);
    }
    // The names are the web page's: another one it would ignore.
    expect(Look.values.map((l) => l.name), unorderedEquals(['light', 'dark', 'warm', 'dracula']));
  });
}
