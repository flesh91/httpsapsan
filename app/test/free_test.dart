import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/root.dart';
import 'package:netsieve/screens/certificate.dart';
import 'package:netsieve/screens/collections.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/screens/settings.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';

/// The free build: root is for the certificate only.
class _Core implements RustLibApi {
  MockSettings mocks = MockSettings(enabled: true, rules: const []);
  @override
  dynamic noSuchMethod(Invocation i) => switch (i.memberName) {
        #crateApiNoteCaTrust => Future<bool>.value(false),
        #crateApiAutoBypassedHosts => Future<List<String>>.value([]),
        #crateApiCollectionsRevision => BigInt.one,
        #crateApiCollectionsList => Future<List<CollectionInfo>>.value([]),
        #crateApiMockGetSettings => Future<MockSettings>.value(mocks),
        #crateApiMockSetSettings => Future<MockSettings>.value(mocks = i.namedArguments[#settings] as MockSettings),
        _ => Future<void>.value(),
      };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final core = _Core();
  RustLib.initMock(api: core);
  const skip = !rootBuild;
  final calls = <String>[];
  var trust = <String, bool>{};

  setUp(() {
    trust = {'user': false, 'system': false};
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async {
        calls.add(call.method);
        return switch (call.method) {
          'rootState' || 'requestRoot' => 'granted',
          'trustState' => trust,
          'caGuide' => {'secure': true, 'direct': false, 'steps': ['Security', 'Install a certificate']},
          _ => null,
        };
      },
    );
    setLanguage('en');
    capture.settings = AppSettings();
    capture.debugSaveSettings = () async {};
    capture.ca = CaInfo(pem: 'PEM', der: Uint8List(0), commonName: 'HttpSapsan CA AbCdEf', subjectHash: 'abcd1234');
    capture.root = RootState.granted;
  });
  tearDown(() {
    capture.root = RootState.absent;
    capture.debugSaveSettings = null;
  });

  Future<void> show(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(412, 3000) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: home));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  testWidgets('settings', (tester) async {
    capture.updates.version = '1.2.0';
    addTearDown(() => capture.updates.version = null);
    await show(tester, const SettingsScreen());
    expect(find.text(t.decryptHttps), findsOneWidget);
    expect(find.text(t.desktopMode), findsOneWidget);
    final support = find.byKey(const ValueKey('settings-support'));
    await tester.scrollUntilVisible(support, 200, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const ValueKey('settings-version')), findsOneWidget);
    expect((apkUpdates, capture.updates.apk), (true, true));
    await tester.tap(support);
    await tester.pump();
    expect(calls, contains('openUrl'));
    await tester.pumpWidget(const SizedBox());
    await show(tester, const AdvancedSettingsScreen());
    expect(find.text(t.autoBypass), findsOneWidget);
  }, skip: skip);

  testWidgets('with root the certificate goes to the system store', (tester) async {
    await show(tester, const CertificateScreen());
    expect(find.text(t.installNow), findsOneWidget);
    expect(find.text(t.saveModuleShort), findsOneWidget);
  }, skip: skip);

  testWidgets('the overview and its menu', (tester) async {
    capture.settings = AppSettings(onlyApps: ['com.example.shop'], firstRunDone: true);
    await show(tester, const HomeScreen());
    await tester.tap(find.byIcon(Icons.more_vert).last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(t.newRequest), findsOneWidget);
    expect(find.text(t.exportHar), findsOneWidget);
    expect(find.text(t.interceptRulesMenu), findsOneWidget);
    expect(find.text(t.mocksMenu), findsOneWidget);
    await tester.tap(find.text(t.collections));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CollectionsScreen), findsOneWidget);
    expect(find.text(t.collEmptyText), findsOneWidget);
  }, skip: skip);

}
