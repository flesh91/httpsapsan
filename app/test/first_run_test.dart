import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/root.dart';
import 'package:netsieve/screens/cert_wizard.dart';
import 'package:netsieve/screens/certificate.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/screens/own_app.dart';
import 'package:netsieve/screens/welcome.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/capture_button.dart';

class _Core implements RustLibApi {
  @override
  dynamic noSuchMethod(Invocation i) => switch (i.memberName) {
        #crateApiNoteCaTrust => Future<bool>.value(false),
        #crateApiForgetAutoBypass => Future<void>.value(),
        _ => super.noSuchMethod(i),
      };
}

/// What the phone answers; a test changes it.
var _trust = <String, bool>{};
var _guide = <String, Object>{};
final _calls = <String>[];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _Core());

  setUp(() {
    _trust = {'user': false, 'system': false};
    _guide = {'secure': true, 'direct': false, 'steps': ['Security', 'More', 'Install a certificate', 'CA certificate', 'Install anyway']};
    _calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async {
        _calls.add(call.method);
        return switch (call.method) {
          'listApps' => <Object>[],
          'trustState' => _trust,
          'caGuide' => _guide,
          'saveFile' => 'Download/HttpSapsan/ca.crt',
          'notificationsAllowed' || 'pipAllowed' => true,
          'prepareVpn' => false,
          _ => null,
        };
      },
    );
    setLanguage('en');
    capture.settings = AppSettings(onlyApps: ['com.example.shop']);
    capture.debugSaveSettings = () async {};
    capture.ca = CaInfo(pem: 'PEM', der: Uint8List(0), commonName: 'HttpSapsan CA AbCdEf', subjectHash: 'abcd1234');
    capture.trust = (user: false, system: false);
    capture.root = RootState.absent;
    capture.running = false;
    capture.lastError = null;
    capture.debugSetFlows([]);
    debugResetHomeTab();
  });

  Future<void> show(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(412, 1400) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: home));
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('the first start asks, then goes on to the certificate', (tester) async {
    await show(tester, const HomeScreen());
    await settle(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text(t.welcomeVpnText), findsOneWidget);
    expect(capture.settings.firstRunDone, isFalse, reason: 'closed now, it would be asked again');
    await tester.tap(find.text(t.agree));
    await settle(tester);
    expect(capture.settings.mayCapture, isTrue);
    expect(capture.settings.firstRunDone, isTrue);
    expect(find.byType(CertWizard), findsOneWidget);
    await tester.tap(find.text(t.notNow));
    await settle(tester);
    expect(find.byType(CertWizard), findsNothing);
    await close(tester);
  });

  Future<void> comeBack(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
  }

  testWidgets('no app picked and no certificate: Overview has a button that opens the wizard', (tester) async {
    capture.settings = AppSettings(firstRunDone: true, vpnAgreed: false);
    await show(tester, const HomeScreen());
    await settle(tester);
    expect(find.text(t.certState(CertNotice.missing)), findsOneWidget);
    await tester.tap(find.text(t.certInstall));
    await settle(tester);
    expect(find.byType(CertWizard), findsOneWidget);
    await close(tester);
  });

  testWidgets('the wizard by hand: save, the steps of this phone, a word if it is not there, done', (tester) async {
    await show(tester, const CertWizard());
    await settle(tester);
    expect(find.text(t.certByRoot), findsNothing, reason: 'no sign of root');
    await tester.tap(find.text(t.certNext));
    await settle(tester);
    expect(find.text(t.certSaveText), findsOneWidget);
    await tester.tap(find.text(t.savePart));
    await settle(tester);
    expect(find.text('CA certificate'), findsOneWidget);
    expect(find.text(t.certPickFile('ca.crt')), findsOneWidget);
    expect(find.text(t.certNotYet), findsNothing);
    expect(_calls, isNot(contains('openCertInstaller')), reason: 'the steps are read first');

    // The app was left for something else: not a word yet.
    await comeBack(tester);
    expect(find.text(t.certNotYet), findsNothing);

    await tester.tap(find.text(t.openSettings));
    await settle(tester);
    expect(_calls, contains('openCertInstaller'));
    await comeBack(tester);
    expect(find.text(t.certNotYet), findsOneWidget);

    _trust = {'user': true, 'system': false};
    await comeBack(tester);
    expect(find.text(t.certDone), findsOneWidget);
    expect(find.text(t.certDoneUser), findsOneWidget);
    await close(tester);
  });

  testWidgets('back in the wizard goes one step back, not out', (tester) async {
    await show(tester, const CertWizard());
    await settle(tester);
    await tester.tap(find.text(t.certNext));
    await settle(tester);
    await tester.tap(find.text(t.savePart));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text(t.certSaveText), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text(t.certWhyText), findsOneWidget);
    await close(tester);
  });

  testWidgets('the wizard with root: one press installs it', (tester) async {
    capture.root = RootState.granted;
    await show(tester, const CertWizard());
    await settle(tester);
    expect(find.text(t.certByHand), findsOneWidget);
    _trust = {'user': true, 'system': true};
    await tester.tap(find.text(t.certByRoot));
    await settle(tester);
    expect(_calls, contains('installSystemCa'));
    expect(find.text(t.certDoneSystem), findsOneWidget);
    await close(tester);
  });

  testWidgets('the wizard: a refused root is told, and by hand stays open', (tester) async {
    capture.root = RootState.denied;
    await show(tester, const CertWizard());
    await settle(tester);
    expect(find.text(t.rootDenied), findsOneWidget);
    await tester.tap(find.text(t.certByHand));
    await settle(tester);
    expect(find.text(t.certSaveText), findsOneWidget);
    expect(_calls, isNot(contains('installSystemCa')));
    await close(tester);
  });

  testWidgets('the wizard before Android 11: the system takes the certificate at once', (tester) async {
    _guide = {'secure': false, 'direct': true, 'steps': <String>[]};
    await show(tester, const CertWizard());
    await settle(tester);
    await tester.tap(find.text(t.certNext));
    await settle(tester);
    expect(find.text(t.caNeedsLock), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, t.certInstall));
    await settle(tester);
    expect(_calls, contains('openCertInstaller'));
    expect(_calls, isNot(contains('saveFile')));
    await close(tester);
  });

  testWidgets('after a no the app opens, and Start asks again before the VPN', (tester) async {
    await show(tester, const HomeScreen());
    await settle(tester);
    await tester.tap(find.text(t.notNow));
    await settle(tester);
    expect(find.byType(CertWizard), findsNothing);
    expect(capture.settings.firstRunDone, isTrue);
    expect(capture.settings.mayCapture, isFalse);

    await tester.tap(find.byType(CaptureButton));
    await settle(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await tester.tap(find.text(t.notNow));
    await settle(tester);
    expect(_calls, isNot(contains('prepareVpn')));

    await tester.tap(find.byType(CaptureButton));
    await settle(tester);
    await tester.tap(find.text(t.agree));
    await settle(tester);
    expect(_calls, contains('prepareVpn'));
    await close(tester);
  });

  test('who used the app before it asked is not asked, and a no is kept', () {
    expect(AppSettings.fromJson({'firstRunDone': true}).mayCapture, isTrue);
    expect(AppSettings.fromJson({}).mayCapture, isFalse);
    final no = AppSettings(firstRunDone: true, vpnAgreed: false);
    expect(AppSettings.fromJson(no.toJson()).mayCapture, isFalse);
  });

  testWidgets('without root the certificate is installed in two steps, by the names of this phone', (tester) async {
    await show(tester, const CertificateScreen());
    await settle(tester);
    expect(find.text('Security › More › Install a certificate › CA certificate › Install anyway'), findsOneWidget);
    expect(find.text(t.caOtherPath('CA certificate')), findsOneWidget);
    expect(find.textContaining(t.systemStore), findsNothing);
    expect(find.text(t.caNeedsLock), findsNothing);
    await tester.tap(find.text(t.savePart));
    await settle(tester);
    expect(find.text(t.savedTo('Download/HttpSapsan/ca.crt')), findsOneWidget);
    expect(_calls, isNot(contains('openCertInstaller')), reason: 'the steps must stay readable');
    await tester.tap(find.text(t.openSettings));
    await settle(tester);
    expect(_calls, contains('openCertInstaller'));

    // Back from Settings with it installed.
    _trust = {'user': true, 'system': false};
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(find.text(t.caUserDone), findsOneWidget);
    expect(find.text(t.caSave), findsNothing);
    await close(tester);
  });

  testWidgets('the last button is above the navigation bar of the system', (tester) async {
    _trust = {'user': true, 'system': false};
    capture.trust = (user: true, system: false);
    addTearDown(tester.view.reset);
    await show(tester, const CertificateScreen());
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 500);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    await settle(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
    await settle(tester);
    expect(tester.getBottomLeft(find.text(t.newCert)).dy, lessThanOrEqualTo(500 - 48));
    await close(tester);
  });

  testWidgets('saving again leaves the steps open', (tester) async {
    for (final (root, title) in [(RootState.absent, t.reinstall), (RootState.granted, t.withoutRoot)]) {
      _trust = {'user': true, 'system': false};
      capture.trust = (user: true, system: false);
      capture.root = root;
      await show(tester, CertificateScreen(key: UniqueKey()));
      await settle(tester);
      await tester.tap(find.text(title));
      await settle(tester);
      await tester.tap(find.text(t.savePart));
      await settle(tester);
      expect(find.text(t.savedTo('Download/HttpSapsan/ca.crt')), findsOneWidget, reason: title);
      await close(tester);
    }
  });

  testWidgets('root found out after the welcome opened is told', (tester) async {
    await show(tester, const WelcomeScreen());
    expect(find.textContaining(t.welcomeRootText), findsNothing);
    capture.root = RootState.present;
    capture.debugSetFlows([]);
    await tester.pump();
    expect(find.textContaining(t.welcomeRootText), findsOneWidget);
    await close(tester);
  });

  testWidgets('unknown Settings, no screen lock, an old Android', (tester) async {
    _guide = {'secure': false, 'direct': false, 'steps': <String>[]};
    await show(tester, const CertificateScreen());
    await settle(tester);
    expect(find.text(t.userInstallSteps), findsOneWidget);
    expect(find.text(t.caNeedsLock), findsOneWidget);
    await close(tester);

    _guide = {'secure': true, 'direct': true, 'steps': <String>[]};
    await show(tester, const CertificateScreen());
    await settle(tester);
    expect(find.text(t.caSave), findsNothing);
    expect(find.widgetWithText(FilledButton, t.caInstallTitle), findsOneWidget);
    await close(tester);
  });

  testWidgets('with root the root way stays first', (tester) async {
    capture.root = RootState.granted;
    await show(tester, const CertificateScreen());
    await settle(tester);
    expect(find.text(t.systemInstallTitle), findsOneWidget);
    expect(find.textContaining(t.systemStore), findsWidgets);
    expect(find.text(t.caSave), findsNothing, reason: 'folded');
    await close(tester);
  });

  testWidgets('the config for an own app is copied whole', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await show(tester, const OwnAppScreen());
    await tester.tap(find.byIcon(Icons.copy).first);
    await tester.pump();
    expect(copied, debugNetworkConfig);
    expect(copied, contains('<debug-overrides>'));
  });

  for (final lang in appLanguages) {
    testWidgets('360 dp, text at 200%, $lang: the first-start screens do not overflow', (tester) async {
      setLanguage(lang);
      addTearDown(() => setLanguage('en'));
      _guide['secure'] = false;
      for (final screen in [const WelcomeScreen(), const CertWizard(), const CertificateScreen(), const OwnAppScreen()]) {
        tester.view.physicalSize = const Size(360, 740) * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          theme: appTheme(Brightness.light),
          home: MediaQuery(data: const MediaQueryData(size: Size(360, 740), textScaler: TextScaler.linear(2)), child: screen),
        ));
        await settle(tester);
        expect(tester.takeException(), isNull);
        final scroll = find.byType(Scrollable).first;
        await tester.drag(scroll, const Offset(0, -3000));
        await settle(tester);
        expect(tester.takeException(), isNull);
      }
      await close(tester);
    });
  }
}
