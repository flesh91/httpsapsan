import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/desktop.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/theme.dart';

void main() {
  final hex = List.generate(32, (i) => (i * 7 + 3).toRadixString(16).padLeft(2, '0')).join();

  Future<void> show(WidgetTester tester, DesktopInfo d) async {
    capture.settings = AppSettings(desktopMode: true, desktopWifi: d.lan);
    capture.desktop = d;
    addTearDown(() {
      capture.desktop = null;
      capture.settings = AppSettings();
    });
    // A narrow phone.
    tester.view.physicalSize = const Size(320, 1400) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: const DesktopScreen()));
    await tester.pump();
  }

  DesktopInfo info({required bool lan, String? fingerprint}) => DesktopInfo(
      generation: 1, port: 8899, lan: lan, address: lan ? '192.168.1.23' : '127.0.0.1', fingerprint: fingerprint,
      waitingWifi: false, autoOff: false, code: '123456', failedLogins: 0, sessions: 0);

  testWidgets('over Wi-Fi: an https address and the fingerprint, whole and in lines', (tester) async {
    await show(tester, info(lan: true, fingerprint: hex));
    expect(find.text('https://192.168.1.23:8899'), findsOneWidget);
    final shown = tester.widget<SelectableText>(find.byKey(const Key('fingerprint'))).data!;
    expect(shown.replaceAll(RegExp(r'\s'), ''), hex);
    expect(shown.split('\n').map((l) => l.split(' ').length), [4, 4, 4, 4]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('over USB: plain http on localhost, no fingerprint', (tester) async {
    await show(tester, info(lan: false));
    expect(find.text('http://localhost:8899'), findsOneWidget);
    expect(find.text(t.desktopFingerprint), findsNothing);
  });

  for (final wifi in [false, true]) {
    testWidgets('no server${wifi ? ' over Wi-Fi' : ''}: why, and a way to try again, but no steps to connect', (tester) async {
      capture.settings = AppSettings(desktopMode: true, desktopWifi: wifi);
      capture.desktopError = 'address in use';
      addTearDown(() {
        capture.desktopError = null;
        capture.settings = AppSettings();
      });
      await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: const DesktopScreen()));
      await tester.pump();
      expect(find.text(t.desktopFailed('address in use')), findsOneWidget);
      expect(find.text(t.retry), findsOneWidget);
      expect(find.text(t.desktopUsbTitle), findsNothing);
      expect(find.text(t.desktopWifiNote), findsNothing);
      expect(find.text('http://localhost:8899'), findsNothing);
    });
  }
}
