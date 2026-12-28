import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/mock.dart';
import 'package:netsieve/root.dart';
import 'package:netsieve/screens/cert_wizard.dart';
import 'package:netsieve/screens/certificate.dart';
import 'package:netsieve/screens/collections.dart';
import 'package:netsieve/screens/settings.dart';
import 'package:netsieve/screens/welcome.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';

/// The build for Google Play knows nothing of root. Run with
/// `flutter test --flavor play test/play_test.dart`; without the flavor these are skipped.
class _Core implements RustLibApi {
  @override
  dynamic noSuchMethod(Invocation i) => switch (i.memberName) {
        #crateApiNoteCaTrust => Future<bool>.value(false),
        #crateApiAutoBypassedHosts => Future<List<String>>.value([]),
        #crateApiCollectionsRevision => BigInt.one,
        #crateApiCollectionsList => Future<List<CollectionInfo>>.value([]),
        _ => Future<void>.value(),
      };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _Core());
  const skip = rootBuild;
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
    // Even if something told the app it has root: this build has no use for it.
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

  void nothingOfRoot() {
    expect(find.textContaining(RegExp(r'\b(root|magisk|kernelsu|pinning.bypass)\b', caseSensitive: false)), findsNothing);
    expect(find.byIcon(Icons.admin_panel_settings_outlined), findsNothing);
    expect(calls.where((c) => c.toLowerCase().contains(RegExp('root|systemca|module'))), isEmpty);
  }

  testWidgets('settings', (tester) async {
    capture.updates.version = '1.2.0';
    addTearDown(() => capture.updates.version = null);
    await show(tester, const SettingsScreen());
    expect(find.text(t.decryptHttps), findsOneWidget);
    // Google Play allows no links to donations.
    expect(supportUrl, isNull);
    nothingOfRoot();
    // Google Play brings the new versions itself. The place of the switch is above the licenses.
    await tester.scrollUntilVisible(find.text(t.licences), 200, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const ValueKey('settings-updates')), findsNothing);
    expect(find.text(t.versionTitle('1.2.0')), findsOneWidget);
    expect(find.text(t.updates), findsNothing);
    await tester.tap(find.byKey(const ValueKey('settings-version')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('updates-title')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await show(tester, const AdvancedSettingsScreen());
    expect(find.text(t.autoBypass), findsOneWidget);
    nothingOfRoot();
  }, skip: skip);

  testWidgets('the certificate is installed by hand, and only so', (tester) async {
    await show(tester, const CertificateScreen());
    expect(find.text('Security › Install a certificate'), findsOneWidget);
    expect(find.textContaining(t.systemStore), findsNothing);
    nothingOfRoot();
    // A new one: the text says to remove the old one, without a word of root.
    await tester.tap(find.text(t.newCert));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(t.newCertText), findsOneWidget);
    nothingOfRoot();
  }, skip: skip);

  testWidgets('a certificate somebody else put in the system store is shown as trusted', (tester) async {
    trust = {'user': false, 'system': true};
    capture.trust = (user: false, system: true);
    addTearDown(() => capture.trust = (user: false, system: false));
    await show(tester, const CertificateScreen());
    expect(find.text('${t.systemStore}: ${t.trusted(true)}'), findsOneWidget);
    expect(find.text(t.caUserDone), findsOneWidget);
    nothingOfRoot();
  }, skip: skip);

  testWidgets('collections', (tester) async {
    await show(tester, const CollectionsScreen());
    expect(find.text(t.collEmptyText), findsOneWidget);
    expect(find.text(t.collImport), findsOneWidget);
    nothingOfRoot();
    await tester.pumpWidget(const SizedBox());
  }, skip: skip);

  testWidgets('the certificate wizard goes by hand only, even on a rooted phone', (tester) async {
    await show(tester, const CertWizard());
    expect(find.text(t.certNext), findsOneWidget);
    expect(find.text(t.certByRoot), findsNothing);
    nothingOfRoot();
  }, skip: skip);

  testWidgets('the welcome', (tester) async {
    await show(tester, const WelcomeScreen());
    expect(find.text(t.welcomeMetaText), findsOneWidget);
    nothingOfRoot();
  }, skip: skip);

  test('root is not asked for', () async {
    await capture.requestRoot();
    expect(calls, isEmpty);
  }, skip: skip);

  test('a rule for HttpSapsan itself warns by the name of this build', () {
    expect(
      mockRuleWarnings(apps: ['io.github.flesh91.httpsapsan.play'], capturedApps: [], bypassed: []),
      [t.mockWarnOwnApp],
    );
  }, skip: skip);
}
