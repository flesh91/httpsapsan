import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/root.dart';
import 'package:netsieve/screens/dashboard.dart';
import 'package:netsieve/screens/settings.dart';
import 'package:netsieve/screens/updates.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/updates.dart';
import 'package:netsieve/widgets/update_card.dart';

class _Core implements RustLibApi {
  @override
  dynamic noSuchMethod(Invocation i) =>
      i.memberName == #crateApiAutoBypassedHosts ? Future<List<String>>.value([]) : Future<void>.value();
}

/// The question on the overview, the news of a version, and the screen of updates.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _Core());
  final opened = <String>[], browsed = <String>[];
  late Directory dir;
  // What an earlier check found: nothing goes over the network in a test.
  Future<void> found(String latest, {String mine = '1.2.0', DateTime? checked}) async {
    File('${dir.path}/updates.json').writeAsStringSync('{"latest": "$latest", "checked": "${(checked ?? DateTime.now()).toUtc().toIso8601String()}"}');
    await capture.updates.load(dir.path, mine);
  }

  /// As in the build that is updated from GitHub, or, without [apk], as in Premium.
  void begin({Ask ask = askOverHttps, bool apk = true}) => capture.updates = UpdateChecker(ask: ask, apk: apk);

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('card');
    opened.clear();
    browsed.clear();
    begin();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (call) async {
      if (call.method == 'openUrl') {
        final (url, browser) = ((call.arguments as Map)['url'] as String, (call.arguments as Map)['browser'] as bool);
        (browser ? browsed : opened).add(url);
      }
      return null;
    });
    setLanguage('en');
    capture.settings = AppSettings();
    capture.debugSaveSettings = () async {};
    await found('1.2.0');
  });
  tearDown(() {
    capture.settings = AppSettings();
    capture.debugSaveSettings = null;
    capture.updates = UpdateChecker();
    dir.deleteSync(recursive: true);
  });

  Future<void> show(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(412, 2200) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.dark), home: home));
    await tester.pumpAndSettle();
  }

  Widget overview() => DashboardTab(onOpenTraffic: () {}, onOpenHosts: (_) {});
  final question = find.byKey(const ValueKey('update-question'));
  final news = find.byKey(const ValueKey('update-out'));

  for (final picked in [false, true]) {
    testWidgets('asks once, ${picked ? 'with apps picked' : 'on the empty overview'}; either answer ends it', (tester) async {
      if (picked) capture.settings.onlyApps = ['com.example.shop'];
      await show(tester, overview());
      expect(question, findsOneWidget);
      expect(capture.updates.allowed, isFalse, reason: 'nothing is asked before the answer');
      await tester.tap(find.byKey(const ValueKey('update-no')));
      await tester.pumpAndSettle();
      expect(question, findsNothing);
      expect((capture.settings.updateCheck, capture.updates.allowed), (false, false));
      expect(AppSettings.fromJson(capture.settings.toJson()).updateCheck, isFalse, reason: 'a no is kept');

      capture.settings.updateCheck = null;
      await show(tester, const SizedBox());
      await show(tester, overview());
      await tester.tap(find.byKey(const ValueKey('update-yes')));
      await tester.pumpAndSettle();
      expect(question, findsNothing);
      expect((capture.settings.updateCheck, capture.updates.allowed), (true, true));
      expect(news, findsNothing, reason: 'this is the latest one');
    }, skip: !updatesBuild);
  }

  /// Lets files be read and written behind the pumps, until [done].
  Future<void> until(WidgetTester tester, bool Function() done) => tester.runAsync(() async {
    for (var i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(done(), isTrue);
  });

  final title = find.byKey(const ValueKey('updates-title'));
  String titled(WidgetTester tester) => (tester.widget(title) as Text).textSpan!.toPlainText(includePlaceholders: false);
  final check = find.byKey(const ValueKey('updates-check'));
  final download = find.byKey(const ValueKey('updates-download'));
  Answer latest(String version) => (status: 302, location: '$latestRelease/'.replaceFirst('latest/', 'tag/v$version'), size: null);

  for (final apk in [true, if (!apkUpdates) false]) {
    testWidgets('a new version is told on the overview until it is closed, and in Settings after that${apk ? '' : ', of Premium'}', (tester) async {
      begin(apk: apk);
      capture.settings.updateCheck = capture.updates.allowed = true;
      await tester.runAsync(() => found('1.3.0'));
      await show(tester, overview());
      expect(find.text(t.updateOut('1.3.0')), findsOneWidget);
      expect(find.text(t.whatsNew), apk ? findsOneWidget : findsNothing);
      await tester.tap(news);
      await tester.pumpAndSettle();
      expect(titled(tester), t.updateOut('1.3.0'));
      expect(browsed, isEmpty, reason: 'only looked at');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('update-close')));
      await until(tester, () => File('${dir.path}/updates.json').readAsStringSync().contains('"closed":"1.3.0"'));
      await tester.pumpAndSettle();
      await show(tester, overview());
      expect(news, findsNothing);
      await show(tester, const SettingsScreen());
      expect(find.byKey(const ValueKey('settings-update-out')), findsOneWidget);
      await tester.tap(find.text(t.updates));
      await tester.pumpAndSettle();
      expect(titled(tester), t.updateOut('1.3.0'));
      await tester.tap(find.byKey(const ValueKey('settings-updates')));
      await tester.pumpAndSettle();
      expect((capture.settings.updateCheck, capture.updates.allowed), (false, false));
      await tester.pumpWidget(const SizedBox());
    }, skip: !updatesBuild);
  }

  testWidgets('it looks for a newer version when told to', (tester) async {
    Completer<Answer>? answer;
    final asked = <String>[];
    begin(ask: (url, want) {
      asked.add('$url');
      if (want == Want.size) return Future.value((status: 200, location: null, size: 34604433));
      return (answer = Completer<Answer>()).future;
    });
    final u = capture.updates;
    await tester.runAsync(() async {
      File('${dir.path}/updates.json').writeAsStringSync('{}');
      await u.load(dir.path, '1.2.0');
    });
    await show(tester, const SettingsScreen());
    expect(find.text('Version 1.2.0'), findsOneWidget);
    await tester.tap(find.text(t.updates));
    await tester.pumpAndSettle();
    expect(titled(tester), 'HttpSapsan 1.2.0');
    expect(find.textContaining('Checked'), findsNothing);
    expect(asked, isEmpty, reason: 'opening it asks nothing');

    Future<void> press(void Function() then) async {
      await tester.tap(check);
      await tester.pump();
      then();
      // The answer is there at once. The screen shows all the same that it looked.
      await tester.pump(const Duration(milliseconds: 500));
      expect(titled(tester), t.versionChecking);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byKey(const ValueKey('updates-latest')), findsNothing);
      expect(find.text(t.versionNoAnswer), findsNothing);
      await tester.tap(check, warnIfMissed: false);
      await until(tester, () => !u.asking);
      await tester.pump();
    }

    await press(() => answer!.completeError(const SocketException('no network')));
    expect(find.text(t.versionNoAnswer), findsOneWidget);
    // The second time nothing is learnt that was not on the screen before the press.
    for (var i = 0; i < 2; i++) {
      await press(() => answer!.complete(latest('1.2.0')));
      expect(find.text(t.versionNoAnswer), findsNothing);
      expect(titled(tester), t.versionLatest);
      expect(find.byKey(const ValueKey('updates-latest')), findsOneWidget);
      expect(find.text(t.versionCheckedNow), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    }
    // No answer now: the old one is not passed off as new.
    await press(() => answer!.completeError(const SocketException('no network')));
    expect(find.text(t.versionNoAnswer), findsOneWidget);
    expect(titled(tester), 'HttpSapsan 1.2.0');
    expect(find.byKey(const ValueKey('updates-latest')), findsNothing);
    expect(find.text(t.versionCheckedNow), findsNothing);
    expect(find.textContaining(RegExp(r'^Checked: \d')), findsOneWidget);
    await press(() => answer!.complete(latest('1.3.0')));
    expect(titled(tester), t.updateOut('1.3.0'));
    expect(find.text('You have 1.2.0 · 33 MB'), findsOneWidget);
    expect(asked, [for (var i = 0; i < 5; i++) latestRelease, '${aboutOf('1.3.0')}'], reason: 'nobody is counted for it');
    expect((capture.settings.updateCheck, u.allowed), (null, false), reason: 'and it is no agreement');
    await tester.tap(find.byKey(const ValueKey('updates-notes')));
    await tester.pumpAndSettle();
    expect(opened, ['https://github.com/flesh91/httpsapsan/releases/tag/v1.3.0']);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(t.updateOut('1.3.0')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  }, skip: !updatesBuild);

  testWidgets('one press on the overview sends the browser for the APK of the new version', (tester) async {
    capture.settings.updateCheck = capture.updates.allowed = true;
    await tester.runAsync(() => found('1.3.0'));
    await show(tester, overview());
    await tester.tap(find.byKey(const ValueKey('update-now')));
    await tester.pumpAndSettle();
    expect(browsed, ['${apkOf('1.3.0')}']);
    expect(opened, isEmpty, reason: 'the app of GitHub, if the phone has it, downloads nothing');

    // Back from the browser, the screen says what to do with the file, and the way there is open again.
    expect(titled(tester), t.updateOut('1.3.0'));
    expect(find.text(t.updateInBrowser), findsOneWidget);
    expect(find.text(t.updateStops), findsNothing);
    capture.running = true;
    addTearDown(() => capture.running = false);
    await show(tester, const UpdatesScreen());
    expect(browsed, hasLength(1), reason: 'opened from Settings it waits for the button');
    expect(find.text(t.updateStops), findsOneWidget);
    await tester.tap(download);
    await tester.pumpAndSettle();
    expect(browsed, hasLength(2));
    await tester.pumpWidget(const SizedBox());
  }, skip: !updatesBuild);

  testWidgets('"just now" gives way to the time', (tester) async {
    await tester.runAsync(() => found('1.2.0', checked: DateTime.now().subtract(const Duration(minutes: 5))));
    await show(tester, const UpdatesScreen());
    expect(find.textContaining(RegExp(r'Checked: .*\d')), findsOneWidget);
    expect(find.text(t.versionCheckedNow), findsNothing);
    await tester.pumpWidget(const SizedBox());
  }, skip: !updatesBuild);

  testWidgets('an answer of long ago is asked for again before the update', (tester) async {
    var tag = '1.4.0', offline = false;
    begin(ask: (url, want) async {
      if (offline) throw const SocketException('no network');
      return want == Want.address ? latest(tag) : (status: 200, location: null, size: 34604433);
    });
    await tester.runAsync(() => found('1.3.0', checked: DateTime.now().subtract(const Duration(days: 60))));
    await show(tester, const UpdatesScreen());
    expect(titled(tester), t.updateOut('1.3.0'));

    // No network: the browser is not sent for it either.
    offline = true;
    await tester.tap(download);
    await until(tester, () => find.text(t.versionNoAnswer).evaluate().isNotEmpty);
    expect(browsed, isEmpty);

    // A later one is out by now. Two presses are one.
    offline = false;
    await tester.tap(download);
    await tester.tap(download);
    await until(tester, () => browsed.isNotEmpty);
    await tester.pumpAndSettle();
    expect(browsed, ['${apkOf('1.4.0')}']);
    expect(find.text(t.versionNoAnswer), findsNothing);

    // Or it was taken back.
    tag = '1.2.0';
    await tester.runAsync(() => found('1.3.0', checked: DateTime.now().subtract(const Duration(days: 60))));
    await show(tester, const UpdatesScreen());
    await tester.tap(download);
    await until(tester, () => !capture.updates.asking);
    await tester.pump();
    expect(titled(tester), t.versionLatest);
    expect(browsed, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  }, skip: !updatesBuild);

  for (final gone in ['closed the screen', 'went to another app', 'shrank the app into the small window'])
  testWidgets('no browser comes up over one who $gone while GitHub was asked', (tester) async {
    addTearDown(() {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      capture.pip = false;
    });
    final answer = Completer<Answer>();
    begin(ask: (url, want) async => want == Want.address ? answer.future : (status: 200, location: null, size: 34604433));
    await tester.runAsync(() => found('1.3.0', checked: DateTime.now().subtract(const Duration(days: 60))));
    await show(tester, const UpdatesScreen());
    await tester.tap(download);
    await tester.pump();
    expect(capture.updates.asking, isTrue);
    switch (gone) {
      case 'closed the screen':
        await tester.pumpWidget(const SizedBox());
      case 'went to another app':
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      default:
        capture.pip = true;
    }
    answer.complete(latest('1.3.0'));
    await until(tester, () => !capture.updates.asking);
    await tester.pump();
    expect(browsed, isEmpty);
    await tester.pumpWidget(const SizedBox());
  }, skip: !updatesBuild);

  // Each state in every language: nothing is cut off, and the button can be reached.
  for (final (size, letters) in const [(Size(320, 640), 1.6), (Size(412, 915), 1.0), (Size(915, 412), 1.0)])
  testWidgets('the screen of updates fits in every language, ${size.width.toInt()} x ${size.height.toInt()}, letters x$letters', (tester) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    capture.running = true;
    addTearDown(() => capture.running = false);
    for (final language in appLanguages) {
      setLanguage(language);
      for (final (state, latest, apk) in [('latest', '1.2.0', true), ('asking', '1.2.0', true), ('out', '1.3.0', true), ('no answer', '1.3.0', true), if (!apkUpdates) ('premium', '1.3.0', false)]) {
        begin(apk: apk);
        await tester.runAsync(() => found(latest));
        capture.updates
          ..asking = state == 'asking'
          ..silent = state == 'no answer';
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(MaterialApp(
          theme: appTheme(Brightness.dark),
          home: MediaQuery(data: MediaQueryData(size: size, textScaler: TextScaler.linear(letters)), child: const UpdatesScreen()),
        ));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: '$language $state');
        await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -3000));
        await tester.pump(const Duration(seconds: 1));
        final button = find.byWidgetPredicate((w) => w is ButtonStyleButton && w.key != const ValueKey('updates-notes'));
        expect(button.hitTestable(), findsOneWidget, reason: '$language $state');
      }
    }
    await tester.pumpWidget(const SizedBox());
  }, skip: !updatesBuild);

  // Lying on its side, the phone shows the end of it only by scrolling.
  for (final (size, letters) in const [(Size(320, 640), 1.6), (Size(430, 760), 1.3), (Size(915, 412), 1.0), (Size(640, 360), 1.0)])
  testWidgets('fits in every language, ${size.width.toInt()} x ${size.height.toInt()}, letters x$letters', (tester) async {
    final ca = capture.ca;
    addTearDown(() => capture.ca = ca);
    // With it the empty overview has the button to install the certificate, too.
    capture.ca = CaInfo(pem: 'PEM', der: Uint8List(0), commonName: 'HttpSapsan CA', subjectHash: 'abcd1234');
    for (final language in appLanguages) {
      setLanguage(language);
      for (final latest in ['1.2.0', '1.3.0']) {
        capture.settings.updateCheck = latest == '1.2.0' ? null : true;
        capture.updates.allowed = latest != '1.2.0';
        await tester.runAsync(() => found(latest));
        // Anew, so that it stands at its top.
        await tester.pumpWidget(const SizedBox());
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          theme: appTheme(Brightness.dark),
          home: MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(letters)),
            child: overview(),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$language $latest');
        expect(find.byType(UpdateCard), findsOneWidget);
        final install = find.text(t.certInstall);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$language $latest, at its end');
        expect(install.hitTestable(), findsOneWidget, reason: '$language $latest');
      }
    }
  }, skip: !updatesBuild);
}
