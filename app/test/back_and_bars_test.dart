import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';

/// Back with an open search, the keyboard after Back, and the plate under the three buttons.

class _Core implements RustLibApi {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _Core());
  final toasts = <String>[];

  setUp(() {
    toasts.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async {
        if (call.method == 'toast') toasts.add('${call.arguments}');
        return call.method == 'listApps' ? <Object>[] : null;
      },
    );
    setLanguage('en');
    debugResetHomeTab();
    capture.debugSaveSettings = () async {};
    capture.settings = AppSettings(onlyApps: ['com.example.shop'], firstRunDone: true);
    capture.running = false;
    capture.lastError = null;
    capture.ca = CaInfo(pem: 'x', der: Uint8List(0), commonName: 'c', subjectHash: 'h');
  });
  tearDown(() => capture.debugSaveSettings = null);

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(const HttpSapsanApp());
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  setLanguage('en');
  for (final (section, query) in [(t.navTraffic, () => capture.query), (t.hosts, () => capture.hostQuery)]) {
    testWidgets('Back closes the search of $section first, then asks about leaving', (tester) async {
      await start(tester);
      await tester.tap(find.text(section).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('search-button')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'webp');
      expect(query(), 'webp');
      await back(tester);
      expect(query(), '');
      expect(find.byType(TextField), findsNothing);
      expect(toasts, isEmpty);
      await back(tester);
      expect(toasts, hasLength(1));
      await tester.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('a screen opened from the search comes back without the keyboard', (tester) async {
    await start(tester);
    await tester.tap(find.text(t.navTraffic).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('search-button')));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    Navigator.of(tester.element(find.byType(TextField).first)).push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    await back(tester);
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
    await back(tester);
  });

  testWidgets('the plate under the three buttons: on an inner screen only, and not with gestures', (tester) async {
    final plate = find.byKey(const ValueKey('buttons-plate'));
    addTearDown(tester.view.reset);
    void bar(double height) => tester.view.viewPadding = FakeViewPadding(bottom: height * tester.view.devicePixelRatio);
    bar(48);
    await start(tester);
    expect(plate, findsNothing);
    final nav = Navigator.of(tester.element(find.byType(CaptureFab)));
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    expect(plate, findsOneWidget);
    showDialog<void>(context: nav.context, builder: (_) => const AlertDialog(title: Text('?')));
    await tester.pumpAndSettle();
    expect(plate, findsNothing);
    await back(tester);
    expect(plate, findsOneWidget);
    bar(24);
    await tester.pumpAndSettle();
    expect(plate, findsNothing);
    await back(tester);
  });
}
