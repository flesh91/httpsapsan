import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/host.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';

/// Start and Stop leave the section as it is, and the button follows the capture.

class _Core implements RustLibApi {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _Core());

  var allowed = true;
  Completer<Object?>? apps;
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async => switch (call.method) {
        'prepareVpn' => allowed,
        'startVpn' => 5,
        'dnsServer' => '192.0.2.1',
        'listApps' => apps == null ? <Object>[] : await apps!.future,
        'appLabel' => 'Shop',
        _ => null,
      },
    );
    setLanguage('en');
    debugResetHomeTab();
    capture.debugSaveSettings = () async {};
    capture.debugStopCore = () async {};
    capture.settings = AppSettings(onlyApps: ['com.example.shop'], firstRunDone: true);
    capture.running = false;
    capture.lastError = null;
    capture.ca = CaInfo(pem: 'x', der: Uint8List(0), commonName: 'c', subjectHash: 'h');
  });
  tearDown(() {
    capture.debugSaveSettings = null;
    capture.debugStopCore = null;
  });

  // The section shown has its icon filled; the traffic has one icon for both.
  HomeTab section() => [
        for (final (tab, icon) in [(HomeTab.overview, Icons.dashboard), (HomeTab.hosts, Icons.dns), (HomeTab.analytics, Icons.bar_chart)])
          if (find.byIcon(icon).evaluate().isNotEmpty) tab,
      ].firstOrNull ?? HomeTab.traffic;
  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(of: find.byType(CaptureFab), matching: find.text(label)));
    // Not pumpAndSettle: the running screen keeps moving.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('over the keyboard there is no Start: it covered the buttons there', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: const HomeScreen()));
    await tester.pump();
    expect(find.text(t.start), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    expect(find.text(t.start), findsNothing);
    tester.view.resetViewInsets();
    await tester.pump();
    expect(find.text(t.start), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a picked app has its name before the list of all apps is there', (tester) async {
    apps = Completer<Object?>();
    Host.knownApps = null;
    unawaited(Host.listApps(refresh: true));
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: const HomeScreen()));
    await tester.pump();
    await tester.pump();
    expect(find.text('Shop'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    apps!.complete(<Object>[]);
    apps = null;
  });

  testWidgets('Start and Stop leave the section, and the button changes with them', (tester) async {
    allowed = true;
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: const HomeScreen()));
    await tester.pump();
    expect(section(), HomeTab.overview);
    await press(tester, t.start);
    expect(capture.running, isTrue);
    expect(section(), HomeTab.overview);
    // The button is not const: it once stayed on its first label.
    await press(tester, t.stop);
    expect(capture.running, isFalse);
    expect(section(), HomeTab.overview);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a VPN that was not allowed keeps the section', (tester) async {
    allowed = false;
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: const HomeScreen()));
    await tester.pump();
    await press(tester, t.start);
    expect(capture.running, isFalse);
    expect(section(), HomeTab.overview);
    await tester.pumpWidget(const SizedBox());
  });
}
