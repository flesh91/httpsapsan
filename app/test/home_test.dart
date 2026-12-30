import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/src/rust/api.dart' show FlowBatch;
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show Int64List;
import 'package:netsieve/app_trust.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/format.dart';
import 'package:netsieve/host.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/root.dart';
import 'package:netsieve/screens/apps.dart';
import 'package:netsieve/screens/dashboard.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/brand.dart';
import 'package:netsieve/widgets/pip_view.dart';
import 'package:netsieve/widgets/common.dart';
import 'package:netsieve/widgets/held.dart';
import 'package:netsieve/widgets/steady_list.dart';

/// The overview and the bottom navigation, on made-up flows: no core and no Android host.

const _app = AppInfo(uid: 10123, package: 'com.example.shop', label: 'Shop');

FlowSummary _flow(
  int id, {
  String method = 'GET',
  String host = 'api.example.com',
  String path = '/v1/items',
  int? status = 200,
  String protocol = 'HTTP/2',
  int ageMs = 5000,
  AppInfo app = _app,
  bool pinned = false,
  String? error,
  bool open = false,
}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return FlowSummary(
    id: id,
    startedMs: now - ageMs,
    protocol: protocol,
    scheme: 'https',
    method: method,
    host: host,
    port: 443,
    path: path,
    status: status,
    contentType: 'application/json',
    requestSize: 1000,
    responseSize: 4096,
    durationMs: 120,
    state: error != null ? 'error' : (open ? 'active' : 'done'),
    error: error,
    app: app,
    pinned: pinned,
  );
}

/// Two decrypted requests to one host and a tunnel to another: 2 hosts, 1 of them metadata only.
List<FlowSummary> _sample() => [
  _flow(1, path: '/v1/items'),
  _flow(2, method: 'POST', path: '/v1/cart', status: 201),
  _flow(3, method: '', host: 'pinned.example.net', path: '', status: null, protocol: 'TLS tunnel', ageMs: 120 * 1000),
];

/// The host caches its app list as a future: one made in an earlier test's fake clock never
/// completes in this one, so each test asks for a fresh list.
void _freshApps() => Host.listApps(refresh: true);

Future<void> _pumpHome(
  WidgetTester tester, {
  Brightness brightness = Brightness.dark,
  double textScale = 1,
  Size size = const Size(412, 900),
}) async {
  _freshApps();
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: appTheme(brightness),
      home: const HomeScreen(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
  await tester.pump();
}

/// The vertical list shown now (the traffic has a horizontal one of quick filters above it).
ScrollableState _list(WidgetTester tester) => tester
    .stateList<ScrollableState>(find.byType(Scrollable))
    .firstWhere((s) => s.position.axis == Axis.vertical && s.position.maxScrollExtent > 0);

Finder _vertical() => find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;

/// Types into the search of the section shown now, which opens from the header.
Future<void> _search(WidgetTester tester, String text) async {
  if (find.byType(TextField).evaluate().isEmpty) {
    await tester.tap(find.byKey(const ValueKey('search-button')));
    await tester.pump();
  }
  await tester.enterText(find.byType(TextField), text);
}

/// Lets a slide between sections end.
Future<void> _slide(WidgetTester tester) async {
  // The frame that starts the slide, its end, and the frame where the section left goes offstage.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

/// The home screen waits for the core's certificate in a loop; it ends once the screen is gone.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // The host answers nothing: no installed apps, no icons.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async => call.method == 'listApps' ? <Object>[] : null,
    );
    setLanguage('en');
    capture.settings.firstRunDone = true;
    capture.settings.onlyApps = [];
    capture.settings.captureWholePhone = false;
    capture.settings.decryptTls = true;
    capture.root = RootState.absent;
    capture.running = false;
    capture.restarting = false;
    capture.runningSince = null;
    capture.ca = null;
    capture.trust = (user: false, system: false);
    capture.debugSetFlows([]);
    capture.interceptOn = false;
    capture.interceptState = null;
    capture.heldCount = 0;
    capture.showAllTraffic();
    capture.showAllHosts();
    capture.analyticsFilter.reset();
    debugResetHomeTab();
  });

  testWidgets('the brand is of one size in every section, and the desktop bar as wide as the cards', (tester) async {
    addTearDown(() {
      capture.mocksActive = false;
      capture.desktop = null;
    });
    capture.settings.onlyApps = ['com.example.shop'];
    capture.debugSetFlows(_sample());
    for (final (width, mocks, intercept) in [(420.0, true, false), (420.0, true, true), (384.0, true, true), (360.0, true, true), (360.0, false, false)]) {
      capture.mocksActive = mocks;
      capture.interceptOn = intercept;
      capture.desktop = const DesktopInfo(generation: 1, port: 8899, lan: true, waitingWifi: false, autoOff: false, code: '000000', failedLogins: 0, sessions: 0);
      await _pumpHome(tester, size: Size(width, 900));
      await tester.runAsync(() => precacheImage(tester.widget<Image>(find.descendant(of: find.byType(BrandTitle), matching: find.byType(Image)).first).image, tester.element(find.byType(BrandTitle).first)));
      await tester.pump();
      final sizes = <String, double>{};
      for (final tab in ['overview', 'traffic', 'hosts', 'analytics']) {
        await tester.tap(find.byKey(ValueKey('nav-$tab')));
        await _slide(tester);
        sizes[tab] = tester.getRect(find.descendant(of: find.byType(BrandTitle), matching: find.byType(RichText)).first).width;
        // The desktop mode's line is on the Overview alone.
        expect(find.byKey(const ValueKey('desktop-bar')).hitTestable(), tab == 'overview' ? findsOneWidget : findsNothing);
        if (tab == 'overview') {
          final card = tester.getRect(find.byKey(const ValueKey('capture-card')));
          final bar = tester.getRect(find.byKey(const ValueKey('desktop-bar')));
          expect((bar.left, bar.right), (card.left, card.right));
          // As far from the header above it as from the card under it.
          expect(bar.top - tester.getRect(find.byType(AppBar).first).bottom, moreOrLessEquals(card.top - bar.bottom, epsilon: 1));
        }
      }
      expect(sizes.values.every((w) => (w - sizes['traffic']!).abs() < 0.5), isTrue, reason: 'at $width, mocks $mocks, intercept $intercept: $sizes');
      expect(tester.takeException(), isNull);
      await _unmount(tester);
    }
    capture.interceptOn = false;
  });

  testWidgets('an app swiped away closes its space; Undo opens it again, not at once', (tester) async {
    const b = 'com.example.bank', c = 'com.example.chat';
    capture.settings.onlyApps = ['com.example.shop', b, c];
    capture.debugSaveSettings = () async {};
    addTearDown(() => capture.debugSaveSettings = null);
    await _pumpHome(tester);
    final row = find.byKey(const ValueKey('app-$b'));
    final height = tester.getSize(row).height;
    double next() => tester.getTopLeft(find.byKey(const ValueKey('app-$c'))).dy;
    final at = next();
    await tester.drag(row, const Offset(-600, 0));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(row, findsNothing);
    expect(next(), moreOrLessEquals(at - height - 1, epsilon: 0.5));
    await tester.tap(find.text(t.undo));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(next(), inExclusiveRange(at - height, at));
    await tester.pump(const Duration(milliseconds: 300));
    expect(next(), moreOrLessEquals(at, epsilon: 0.5));
    // The restart waits for Undo to go: its timer ends.
    await tester.pump(const Duration(seconds: 5));
    await _unmount(tester);
  });

  testWidgets('with nothing picked the overview explains, and the floating "Add apps" opens the picker', (tester) async {
    await _pumpHome(tester);
    expect(find.byKey(const ValueKey('add-apps-hero')), findsOneWidget);
    expect(find.text(t.emptyOverviewTitle), findsOneWidget);
    expect(find.text(t.start), findsNothing);
    expect(find.text(t.capturedRequests), findsNothing);
    // One way to the picker: the same floating button as on every section.
    expect(find.descendant(of: find.byType(CaptureFab), matching: find.text(t.addAppsShort)), findsOneWidget);
    await tester.tap(find.text(t.addAppsShort));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('whole-phone-choice')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('with apps picked an empty section leaves the next step to the Start button', (tester) async {
    capture.settings.onlyApps = ['com.example.shop'];
    await _pumpHome(tester);
    for (final (tab, title) in [
      ('nav-traffic', t.emptyTrafficTitle),
      ('nav-hosts', t.emptyHostsTitle),
      ('nav-analytics', t.emptyAnalyticsTitle),
    ]) {
      await tester.tap(find.byKey(ValueKey(tab)));
      await tester.pumpAndSettle();
      final empty = tester.widget<EmptyState>(find.byType(EmptyState));
      expect(empty.title, title);
      expect(empty.hint, isNull);
    }
    await _unmount(tester);
  });

  testWidgets('the icon and the title of the empty sections stay at one height in every language', (tester) async {
    for (final lang in appLanguages) {
      setLanguage(lang);
      for (final scale in [1.0, 2.0]) {
        capture.settings.onlyApps = ['com.example.shop'];
        debugResetHomeTab();
        await _pumpHome(tester, textScale: scale, size: const Size(360, 780));
        final tops = <(double, double)>{};
        for (final tab in ['nav-traffic', 'nav-hosts', 'nav-analytics']) {
          await tester.tap(find.byKey(ValueKey(tab)));
          await tester.pumpAndSettle();
          final empty = find.byType(EmptyState);
          final title = tester.widget<EmptyState>(empty).title;
          tops.add((
            tester.getTopLeft(find.descendant(of: empty, matching: find.byType(Icon))).dy,
            tester.getTopLeft(find.descendant(of: empty, matching: find.text(title))).dy,
          ));
          expect(tester.takeException(), isNull);
        }
        expect(tops, hasLength(1), reason: '$lang, text x$scale: $tops');
        await _unmount(tester);
      }
    }
  });

  testWidgets('with apps picked the overview lists them, with Start floating under them', (tester) async {
    capture.settings.onlyApps = ['com.example.shop'];
    await _pumpHome(tester);
    final section = find.byKey(const ValueKey('capture-card'));
    expect(find.descendant(of: section, matching: find.text(t.appsToCapture)), findsOneWidget);
    // No installed apps in a test: the package stands for the name.
    expect(find.descendant(of: section, matching: find.byKey(const ValueKey('app-com.example.shop'))), findsOneWidget);
    expect(find.descendant(of: section, matching: find.text(t.addApp)), findsOneWidget);
    // No status line and no "Change": the list is right here.
    expect(find.text(t.notCapturingTitle), findsNothing);
    expect(find.text(t.change), findsNothing);
    // Start floats, as on the traffic.
    expect(find.descendant(of: find.byType(CaptureFab), matching: find.text(t.start)), findsOneWidget);
    expect(find.text(t.start), findsOneWidget);
    expect(find.text(t.selectApps), findsNothing);
    // The dashed card opens the picker.
    await tester.tap(find.byKey(const ValueKey('add-app-card')));
    await tester.pumpAndSettle();
    expect(find.byType(AppsScreen), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('every picked app has its own card on the overview', (tester) async {
    capture.settings.onlyApps = ['a.one', 'b.two', 'c.three', 'd.four', 'e.five'];
    await _pumpHome(tester);
    for (final p in capture.settings.onlyApps) {
      await tester.scrollUntilVisible(find.byKey(ValueKey('app-$p')), 100, scrollable: _vertical());
      expect(find.byKey(ValueKey('app-$p')), findsOneWidget);
    }
    await _unmount(tester);
  });

  testWidgets('the end of the overview list scrolls clear of the floating Start', (tester) async {
    capture.settings.onlyApps = [for (var i = 0; i < 12; i++) 'app.number$i'];
    await _pumpHome(tester, textScale: 2, size: const Size(360, 760));
    final hint = find.byKey(const ValueKey('film-row'));
    await tester.scrollUntilVisible(hint, 200, scrollable: _vertical());
    _list(tester).position.jumpTo(_list(tester).position.maxScrollExtent);
    await tester.pump();
    expect(tester.getRect(hint).bottom, lessThanOrEqualTo(tester.getRect(find.byType(CaptureFab)).top));
    await _unmount(tester);
  });

  testWidgets('removing the last app on the overview during capture asks first', (tester) async {
    capture.running = true;
    capture.runningSince = DateTime.now();
    capture.settings.onlyApps = ['com.example.shop'];
    await _pumpHome(tester);
    await tester.drag(find.byKey(const ValueKey('app-com.example.shop')), const Offset(-600, 0));
    // Not pumpAndSettle: the running Stop button pulses without end.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(t.lastAppTitle), findsOneWidget);
    await tester.tap(find.text(t.cancel));
    await tester.pump(const Duration(seconds: 1));
    expect(capture.settings.onlyApps, ['com.example.shop']);
    expect(find.byKey(const ValueKey('app-com.example.shop')), findsOneWidget);
    capture.running = false;
    await _unmount(tester);
  });

  // The choice must go with the stop, with Undo, and not stay for a second swipe.
  for (final wholePhone in [false, true]) {
    testWidgets('stopping from the overview by removing the last ${wholePhone ? 'whole phone' : 'app'} removes it', (tester) async {
      capture.debugSaveSettings = () async {};
      capture.debugStopCore = () async {};
      addTearDown(() {
        capture.debugSaveSettings = null;
        capture.debugStopCore = null;
      });
      capture.running = true;
      capture.runningSince = DateTime.now();
      if (wholePhone) {
        capture.settings.captureWholePhone = true;
      } else {
        capture.settings.onlyApps = ['com.example.shop'];
      }
      final key = ValueKey(wholePhone ? 'whole-phone' : 'app-com.example.shop');
      await _pumpHome(tester);
      expect(find.byKey(const ValueKey('capture-card')), findsOneWidget);
      await tester.drag(find.byKey(key), const Offset(-600, 0));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(t.lastAppTitle), findsOneWidget);
      await tester.tap(find.text(t.stopCapture));
      await tester.pump(const Duration(seconds: 1));
      expect(capture.running, isFalse);
      expect(capture.settings.onlyApps, isEmpty);
      expect(capture.settings.captureWholePhone, isFalse);
      expect(find.byKey(key), findsNothing);
      expect(find.text(t.undo), findsOneWidget);
      // The restart scheduled by the removal finds capture stopped and does nothing.
      await tester.pump(const Duration(seconds: 5));
      await _unmount(tester);
    });
  }

  for (final wholePhone in [false, true]) {
    testWidgets('Start and Stop move nothing on the overview, ${wholePhone ? 'the whole phone' : 'picked apps'}', (tester) async {
      addTearDown(() {
        setLanguage('en');
        capture.running = false;
      });
      capture.root = RootState.granted;
      if (wholePhone) {
        capture.settings.captureWholePhone = true;
      } else {
        capture.settings.onlyApps = ['com.example.shop', 'com.example.bank'];
      }
      capture.debugSetFlows(_sample());
      for (final lang in appLanguages) {
        for (final scale in [1.0, 1.5]) {
          setLanguage(lang);
          await _pumpHome(tester, textScale: scale, size: const Size(360, 2400));
          List<Rect> places() => [
                for (final key in ['capture-card', if (wholePhone) 'whole-phone' else 'app-com.example.bank', 'add-app-card', 'intercept-row', 'tile-requests', 'tile-hosts'])
                  tester.getRect(find.byKey(ValueKey(key))),
              ];
          final before = places();
          for (final starting in [true, false]) {
            capture.running = true;
            capture.runningSince = DateTime.now();
            capture.showAllTraffic();
            await tester.pump(const Duration(milliseconds: 300));
            expect(find.text(t.capturingTitle), findsOneWidget);
            expect(places(), before, reason: '$lang $scale starting $starting');
          }
          capture.running = false;
          capture.runningSince = null;
          capture.showAllTraffic();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text(t.appsToCapture), findsOneWidget);
          expect(places(), before, reason: '$lang $scale stopped');
          await _unmount(tester);
        }
      }
    });
  }

  testWidgets('a home screen built anew comes back to the section that was left', (tester) async {
    capture.settings.onlyApps = ['com.example.shop'];
    capture.debugSetFlows(_sample());
    Future<void> anew() async {
      await _unmount(tester);
      await _pumpHome(tester);
    }

    await _pumpHome(tester);
    await anew();
    expect(find.byKey(const ValueKey('capture-card')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nav-hosts')));
    await _slide(tester);
    await anew();
    expect(find.text('/v1/cart'), findsNothing);
    expect(find.text('api.example.com'), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('a restart with a new app list keeps the running overview', (tester) async {
    capture.running = false;
    capture.restarting = true;
    capture.runningSince = null;
    capture.settings.onlyApps = ['com.example.shop'];
    await _pumpHome(tester);
    expect(find.byKey(const ValueKey('capture-card')), findsOneWidget);
    expect(find.text(t.capturingTitle), findsOneWidget);
    expect(find.text(t.stop), findsOneWidget);
    capture.restarting = false;
    await _unmount(tester);
  });

  testWidgets('the whole phone is a card on the overview', (tester) async {
    capture.settings.captureWholePhone = true;
    await _pumpHome(tester);
    final section = find.byKey(const ValueKey('capture-card'));
    expect(find.descendant(of: section, matching: find.byKey(const ValueKey('whole-phone'))), findsOneWidget);
    expect(find.descendant(of: section, matching: find.text(t.wholePhoneTitle)), findsOneWidget);
    expect(find.text(t.start), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('the certificate line shows only when there is no certificate', (tester) async {
    capture.settings.onlyApps = ['com.example.shop'];
    capture.ca = CaInfo(pem: '', der: Uint8List(0), commonName: 'HttpSapsan CA', subjectHash: 'abcd1234');
    for (final (user, system, text) in [
      (false, false, t.certStateMissing),
      (true, false, null),
      (true, true, null),
    ]) {
      capture.trust = (user: user, system: system);
      await _pumpHome(tester);
      if (text == null) {
        expect(find.byKey(const ValueKey('cert-line')), findsNothing);
      } else {
        expect(find.descendant(of: find.byKey(const ValueKey('cert-line')), matching: find.text(text)), findsOneWidget);
      }
      await _unmount(tester);
    }
  });

  testWidgets('a private DNS provider is told in one line that leads to the network settings', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (call) async {
      calls.add(call.method);
      return call.method == 'listApps' ? <Object>[] : call.method == 'privateDns' ? 'dns.example' : null;
    });
    addTearDown(() {
      capture.privateDns = false;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), null);
    });
    capture.settings.onlyApps = ['com.example.shop'];
    await _pumpHome(tester);
    final line = find.byKey(const ValueKey('private-dns-line'));
    expect(line, findsNothing);
    await tester.runAsync(capture.refreshPrivateDns);
    await tester.pump();
    expect(find.descendant(of: line, matching: find.text(t.privateDnsNote)), findsOneWidget);
    await tester.tap(line);
    await tester.pump();
    expect(calls, contains('openNetworkSettings'));
    await _unmount(tester);
  });

  testWidgets('on the traffic the floating button leads to the picker while nothing is picked', (tester) async {
    capture.debugSetFlows(_sample());
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('nav-traffic')));
    // The floating button scales in.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(t.start), findsNothing);
    expect(find.text(t.pickScopeHint), findsNothing); // there are flows: the list, not the empty text
    await tester.tap(find.text(t.addAppsShort));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('whole-phone-choice')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('the picker lists what is installed now, each time it opens or the app comes back', (tester) async {
    Map<String, Object> app(String label) =>
        {'package': 'com.example.${label.toLowerCase()}', 'label': label, 'uid': 10123, 'system': false, 'launchable': true, 'debuggable': false};
    var installed = [app('Shop')];
    var fails = false;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (call) async {
      if (call.method != 'listApps') return null;
      if (fails) throw PlatformException(code: 'no');
      return [...installed];
    });
    addTearDown(() {
      Host.knownApps = null;
      messenger.setMockMethodCallHandler(
        const MethodChannel('netsieve/host'),
        (call) async => call.method == 'listApps' ? <Object>[] : null,
      );
    });
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(Brightness.light),
      home: Builder(builder: (c) => TextButton(onPressed: () => openAppPicker(c), child: const Text('open'))),
    ));
    Future<void> open() async {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> close() async {
      await tester.tap(find.byKey(const ValueKey('apps-done')));
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.text('Shop'), findsOneWidget);
    await close();

    // Installed while our app was open.
    installed = [app('Shop'), app('Bank')];
    await open();
    expect(find.text('Bank'), findsOneWidget);

    // One more installed and one removed while the picker itself is open.
    installed = [app('Bank'), app('Taxi')];
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(find.text('Taxi'), findsOneWidget);
    expect(find.text('Shop'), findsNothing);
    await close();

    // The phone does not answer: the last list stays, and the next opening asks again.
    fails = true;
    await open();
    expect(find.text('Taxi'), findsOneWidget);
    await close();
    fails = false;
    installed = [app('Pizza')];
    await open();
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Taxi'), findsNothing);
    await close();
  });

  testWidgets('the picker picks and unpicks apps with a tap and stays open until Done', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async => call.method == 'listApps'
          ? <Object>[
              {'package': 'com.example.shop', 'label': 'Shop', 'uid': 10123, 'system': false, 'launchable': true, 'debuggable': false},
              {'package': 'com.example.bank', 'label': 'Bank', 'uid': 10124, 'system': false, 'launchable': true, 'debuggable': false},
            ]
          : null,
    );
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('netsieve/host'),
          (call) async => call.method == 'listApps' ? <Object>[] : null,
        ));
    capture.debugSaveSettings = () async {};
    addTearDown(() => capture.debugSaveSettings = null);
    capture.settings.onlyApps = ['com.example.shop'];
    _freshApps();
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(Brightness.light),
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () => Navigator.of(c).push(MaterialPageRoute(builder: (_) => const AppsScreen())),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bank'));
    await tester.pumpAndSettle();
    expect(capture.settings.onlyApps, ['com.example.shop', 'com.example.bank']);
    expect(find.byType(AppsScreen), findsOneWidget); // still open for more
    await tester.tap(find.text('Shop'));
    await tester.pumpAndSettle();
    expect(capture.settings.onlyApps, ['com.example.bank']);
    expect(find.text(t.appRemoved('Shop')), findsOneWidget);
    await tester.tap(find.text('Shop'));
    await tester.pumpAndSettle();
    expect(capture.settings.onlyApps, ['com.example.bank', 'com.example.shop']);
    await tester.tap(find.byKey(const ValueKey('apps-done')));
    await tester.pumpAndSettle();
    expect(find.byType(AppsScreen), findsNothing);
    await tester.pump(const Duration(seconds: 5)); // the restart timer of the unpick
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('choosing the whole phone over picked apps asks first', (tester) async {
    capture.settings.onlyApps = ['com.example.shop'];
    _freshApps();
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: const AppsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('whole-phone-choice')));
    await tester.pumpAndSettle();
    expect(find.text(t.wholePhoneConfirmTitle), findsOneWidget);
    expect(find.text(t.wholePhoneConfirmText(1)), findsOneWidget);
    await tester.tap(find.text(t.cancel));
    await tester.pumpAndSettle();
    expect(capture.settings.onlyApps, ['com.example.shop']);
    expect(capture.settings.captureWholePhone, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('removing the whole phone during capture asks to stop', (tester) async {
    capture.running = true;
    capture.settings.captureWholePhone = true;
    _freshApps();
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: const ScopeAppsScreen()));
    await tester.pumpAndSettle();
    expect(find.text(t.wholePhoneTitle), findsOneWidget);
    expect(find.text(t.wholePhoneNote), findsOneWidget);
    await tester.drag(find.byKey(const ValueKey('whole-phone')), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text(t.lastAppTitle), findsOneWidget);
    await tester.tap(find.text(t.cancel));
    await tester.pumpAndSettle();
    expect(capture.settings.captureWholePhone, isTrue);
    expect(find.byKey(const ValueKey('whole-phone')), findsOneWidget);
    capture.running = false;
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a start error with nothing picked leads to the picker, not to a dead Retry', (tester) async {
    capture.lastError = 'VPN permission not granted';
    addTearDown(() => capture.lastError = null);
    await _pumpHome(tester);
    final banner = find.byType(MaterialBanner);
    expect(find.descendant(of: banner, matching: find.text(t.retry)), findsNothing);
    await tester.tap(find.descendant(of: banner, matching: find.text(t.selectApps)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('whole-phone-choice')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a start error with apps picked still offers Retry', (tester) async {
    capture.lastError = 'VPN permission not granted';
    addTearDown(() => capture.lastError = null);
    capture.settings.onlyApps = ['com.example.shop'];
    await _pumpHome(tester);
    final banner = find.byType(MaterialBanner);
    expect(find.descendant(of: banner, matching: find.text(t.retry)), findsOneWidget);
    expect(find.descendant(of: banner, matching: find.text(t.selectApps)), findsNothing);
    await _unmount(tester);
  });

  test('Start without picked apps or the whole phone starts nothing', () async {
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (
      call,
    ) async {
      calls.add(call.method);
      return null;
    });
    await capture.start();
    expect(capture.running, isFalse);
    expect(capture.busy, isFalse);
    expect(calls, isEmpty);
  });

  testWidgets('the overview counts the session and leaves the requests to the traffic', (tester) async {
    capture.ca = CaInfo(pem: '', der: Uint8List(0), commonName: 'HttpSapsan CA', subjectHash: 'abcd1234');
    capture.trust = (user: true, system: false);
    capture.running = true;
    capture.debugSetFlows(_sample());
    await _pumpHome(tester);

    expect(find.byKey(const ValueKey('waiting-traffic')), findsNothing);
    expect(find.text(t.capturedRequests), findsOneWidget);
    // Requests and hosts.
    expect(find.descendant(of: find.byKey(const ValueKey('tile-requests')), matching: find.text('3')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('tile-hosts')), matching: find.text('2')), findsOneWidget);
    expect(find.text(t.hostsSplit(1, 1)), findsOneWidget);
    // Two requests in the last minute; the tunnel is two minutes old.
    expect(find.text(t.perMinute(2)), findsOneWidget);
    // A certificate that only some apps trust is no news here.
    expect(find.byKey(const ValueKey('cert-line')), findsNothing);
    // The tunnel shows metadata only, with the user-store reason.
    expect(find.byKey(const ValueKey('metadata-note')), findsOneWidget);
    expect(find.byType(FlowRow), findsNothing);
    capture.running = false;
    await _unmount(tester);
  });

  testWidgets('the numbers of two tiles in a row stand on one line, whatever is around them', (tester) async {
    addTearDown(() => setLanguage('en'));
    capture.settings.onlyApps = ['com.example.shop'];
    capture.debugSetFlows(_sample());
    for (final lang in appLanguages) {
      for (final scale in [1.0, 1.5]) {
        setLanguage(lang);
        await _pumpHome(tester, textScale: scale, size: const Size(360, 2400));
        for (final (a, b) in [('3', '2'), (formatSize(3000), formatSize(3 * 4096))]) {
          Rect box(String v) => tester.getRect(find.ancestor(of: find.text(v), matching: find.byType(FittedBox)).first);
          expect(box(a).top, moreOrLessEquals(box(b).top, epsilon: 0.1), reason: '$lang $scale $a');
          expect(box(a).height, moreOrLessEquals(box(b).height, epsilon: 0.1), reason: '$lang $scale $a');
        }
        await _unmount(tester);
      }
    }
  });

  test('a path breaks between words, in a long code anywhere, never in a short part or in %5D', () {
    String cut(String path) => breakable(path).replaceAll('\u200B', '|');
    expect(cut('/api/v3/public-service/catalog'), '/api/v3/public-|service/catalog');
    expect(cut('/shop.ai.v1.ShopAISuggestionsService/Get'), '/shop.|ai.|v1.|Shop|AI|Suggestions|Service/Get');
    expect(cut('?filter%5B0%5D=a&b'), '?filter%5B0%5D=a&b');
    expect(cut('/${'a' * 17}'), '/${List.filled(17, 'a').join('|')}');
    for (final odd in ['', '/', '//', '/🙂${'🙂' * 20}', '/%E2%82%AC${'x' * 30}']) {
      expect(breakable(odd).replaceAll('\u200B', ''), odd);
    }
  });

  testWidgets('a long part of a path starts on the line of its slash', (tester) async {
    capture.settings.onlyApps = ['com.example.shop'];
    capture.debugSetFlows([
      _flow(1, method: 'POST', path: '/shop.ai.v1.ShopAISuggestionsService/GetSuggestions', status: null),
      _flow(2, path: '/${'0123456789abcdef' * 5}'),
    ]);
    await _pumpHome(tester, size: const Size(700, 900));
    await tester.tap(find.byKey(const ValueKey('nav-traffic')));
    await _slide(tester);
    for (final e in find.descendant(of: find.byType(FlowRow), matching: find.byType(RichText)).evaluate()) {
      final box = e.renderObject! as RenderParagraph;
      final text = box.text.toPlainText();
      if (!text.startsWith('/')) continue;
      final first = box.getPositionForOffset(Offset(box.size.width, 2)).offset;
      expect(text.substring(0, first).replaceAll('\u200B', '').length, greaterThan(8), reason: text);
    }
    await _unmount(tester);
  });

  testWidgets('the head and the name take the colours of the warm theme and of Dracula, and only of them', (tester) async {
    for (final look in Look.values) {
      await tester.pumpWidget(MaterialApp(key: ValueKey(look), theme: lookTheme(look), home: Scaffold(appBar: AppBar(title: const BrandTitle()))));
      await tester.pump();
      expect(find.descendant(of: find.byType(BrandTitle), matching: find.byType(ColorFiltered)), look.ownBrand ? findsOneWidget : findsNothing);
      final name = tester.widget<Text>(find.descendant(of: find.byType(BrandTitle), matching: find.byType(Text)).first);
      final sapsan = (name.textSpan! as TextSpan).children!.last as TextSpan;
      expect(sapsan.style!.color, look.ownBrand ? lookTheme(look).colorScheme.primary : brandBlue);
      // The floating window has the same head.
      await tester.pumpWidget(MaterialApp(theme: lookTheme(look), home: const PipView(flows: [], live: false)));
      await tester.pump();
      expect(find.descendant(of: find.byType(PipView), matching: find.byType(ColorFiltered)), look.ownBrand ? findsOneWidget : findsNothing);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('scrolled, the filters of the traffic and of the hosts stay, and the page runs under both bars', (tester) async {
    capture.settings.onlyApps = ['com.example.shop'];
    capture.debugSetFlows([for (var i = 1; i <= 30; i++) _flow(i)]);
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('nav-traffic')));
    await _slide(tester);
    final list = find.ancestor(of: find.byType(FlowRow).first, matching: find.byType(SteadyList)).first;
    expect(tester.getRect(list), Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio);
    final before = tester.getTopLeft(find.text(t.allShort)).dy;
    await tester.drag(list, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(t.allShort)).dy, before - kToolbarHeight);
    expect(tester.getBottomLeft(find.byKey(const ValueKey('search-button')).first).dy, lessThanOrEqualTo(0));
    await tester.tap(find.byKey(const ValueKey('nav-hosts')));
    await _slide(tester);
    // One row, whatever does not fit is to the right.
    final rows = {for (final e in find.descendant(of: find.byType(QuickChips), matching: find.textContaining('(')).evaluate()) tester.getCenter(find.byWidget(e.widget)).dy};
    expect(rows, hasLength(1));
    await _unmount(tester);
  });

  testWidgets('the first card keeps its distance from the quick filters', (tester) async {
    capture.settings.onlyApps = ['com.example.shop'];
    capture.debugSetFlows(_sample());
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('nav-traffic')));
    await _slide(tester);
    final chip = tester.getRect(find.ancestor(of: find.text(t.allShort), matching: find.byType(InkWell)).first);
    final bar = tester.getRect(find.ancestor(of: find.byKey(const ValueKey('search-button')), matching: find.byType(AppBar)).first);
    final card = tester.getRect(find.descendant(of: find.byType(FlowRow).first, matching: find.byType(InkWell)).first);
    // The row has the same room over the chips and under them; the list adds its own.
    expect(card.top - chip.bottom, moreOrLessEquals(chip.top - bar.bottom + 12, epsilon: 0.6));
    // The cards scrolled away run on under the header, to the edge of the screen.
    expect(tester.getRect(find.ancestor(of: find.byType(FlowRow).first, matching: find.byType(SteadyList)).first).top, 0);
    await _unmount(tester);
  });

  testWidgets('without root a row tells only of an app that will not be decrypted', (tester) async {
    addTearDown(capture.forecasts.clear);
    capture.settings.onlyApps = ['com.example.shop', 'com.example.bank'];
    capture.forecasts['com.example.shop'] = parseForecast('yes');
    capture.forecasts['com.example.bank'] = parseForecast('no');
    await _pumpHome(tester);
    Finder texts(String app) => find.descendant(of: find.byKey(ValueKey('app-$app')), matching: find.byType(Text));
    expect(texts('com.example.shop'), findsOneWidget);
    expect(texts('com.example.bank'), findsNWidgets(2));
    expect(find.descendant(of: find.byKey(const ValueKey('app-com.example.bank')), matching: find.text(t.tunnelledBadge)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('app-com.example.bank')));
    await tester.pumpAndSettle();
    expect(find.text(t.trustNoText), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('the bottom navigation switches sections and keeps their state', (tester) async {
    capture.debugSetFlows([
      for (var i = 1; i <= 60; i++) _flow(i, path: '/v1/items/$i'),
      _flow(61, method: '', host: 'pinned.example.net', path: '', status: null, protocol: 'TLS tunnel'),
    ]);
    await _pumpHome(tester);

    // Traffic: the list, scrolled down.
    await tester.tap(find.byKey(const ValueKey('nav-traffic')));
    await _slide(tester);
    expect(find.text('/v1/items/60'), findsOneWidget);
    _list(tester).position.jumpTo(1500);
    await tester.pump();
    final offset = _list(tester).position.pixels;
    expect(offset, greaterThan(0));

    // Hosts: a section of its own, no grouping switch on the traffic.
    await tester.tap(find.byKey(const ValueKey('nav-hosts')));
    await _slide(tester);
    expect(find.text('api.example.com'), findsOneWidget);
    expect(find.text('pinned.example.net'), findsOneWidget);

    // Back to the traffic: where it was.
    await tester.tap(find.byKey(const ValueKey('nav-traffic')));
    await _slide(tester);
    expect(_list(tester).position.pixels, offset);

    // Analytics renders as a section.
    await tester.tap(find.byKey(const ValueKey('nav-analytics')));
    await _slide(tester);
    expect(find.text(t.minutes15), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('the overview leads to the traffic and to the hosts shown as metadata only', (tester) async {
    capture.settings.onlyApps = ['com.example.shop'];
    capture.debugSetFlows(_sample());
    await _pumpHome(tester);

    await tester.ensureVisible(find.byKey(const ValueKey('metadata-note')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('metadata-note')));
    await _slide(tester);
    // Hosts, filtered to the tunnelled one.
    expect(find.text('pinned.example.net'), findsOneWidget);
    expect(find.text('api.example.com'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('nav-overview')));
    await _slide(tester);
    final requests = find.byKey(const ValueKey('tile-requests'));
    await tester.ensureVisible(requests);
    await tester.pump();
    await tester.tap(requests);
    // Past the slide and the floating button's entry.
    await _slide(tester);
    await tester.pump(const Duration(milliseconds: 500));
    // The traffic, with Start floating over it.
    expect(find.text('/v1/cart'), findsOneWidget);
    expect(find.text(t.start), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a running capture shows its title, timer and scope, with Stop floating', (tester) async {
    capture.running = true;
    capture.runningSince = DateTime.now().subtract(const Duration(minutes: 14, seconds: 32));
    capture.settings.onlyApps = ['com.example.shop'];
    capture.debugSetFlows(_sample());
    await _pumpHome(tester);
    final card = find.byKey(const ValueKey('capture-card'));
    expect(find.descendant(of: card, matching: find.text(t.capturingTitle)), findsOneWidget);
    expect(find.descendant(of: card, matching: find.textContaining(RegExp(r'^00:14:3\d$'))), findsOneWidget);
    // The apps as compact cards, still removed by a swipe and added from the dashed card.
    expect(find.descendant(of: card, matching: find.byKey(const ValueKey('app-com.example.shop'))), findsOneWidget);
    expect(find.descendant(of: card, matching: find.byKey(const ValueKey('add-app-card'))), findsOneWidget);
    // Stop floats at the bottom, not in the card.
    expect(find.descendant(of: card, matching: find.text(t.stop)), findsNothing);
    expect(find.descendant(of: find.byType(CaptureFab), matching: find.text(t.stop)), findsOneWidget);
    // No mode line or state badge any more.
    expect(find.text('VPN + MITM'), findsNothing);
    expect(find.text(t.notCapturingTitle), findsNothing);
    capture.running = false;
    await _unmount(tester);
  });

  testWidgets('held requests: two on the overview under the capture card, all of them on top of the traffic', (tester) async {
    capture.running = true;
    capture.runningSince = DateTime.now();
    capture.settings.onlyApps = ['com.example.shop'];
    capture.debugSetFlows(_sample());
    capture.interceptOn = true;
    final now = DateTime.now().millisecondsSinceEpoch;
    HeldItem held(int hid, String path) => HeldItem(
          hid: hid,
          flowId: hid + 10,
          method: 'POST',
          url: 'https://api.example.com$path',
          host: 'api.example.com',
          app: _app,
          createdMs: now,
          deadlineMs: now + 8000,
          autoAction: AutoAction.forward,
          bodySize: 0,
          protocol: 'HTTP/2',
        );
    capture.heldCount = 3;
    capture.interceptState = InterceptState(
      enabled: true,
      generation: 1,
      serverNowMs: now,
      held: [held(1, '/v1/pay'), held(2, '/v1/refund'), held(3, '/v1/limits')],
      observed: true,
      phoneObserving: true,
      webObserving: false,
    );
    await _pumpHome(tester);
    final section = find.byKey(const ValueKey('held-section'));
    expect(section, findsOneWidget);
    expect(find.descendant(of: section, matching: find.text(t.heldSection(3))), findsOneWidget);
    expect(find.descendant(of: section, matching: find.byType(HeldRow)), findsNWidgets(2));
    await tester.tap(find.descendant(of: section, matching: find.text(t.viewAll('3'))));
    await _slide(tester);
    await tester.pump(const Duration(milliseconds: 500));
    // The traffic: every held request on top, with "Let all through".
    expect(find.byType(HeldRow), findsNWidgets(3));
    expect(find.text('/v1/limits'), findsOneWidget);
    expect(find.byKey(const ValueKey('held-release-all')), findsOneWidget);
    capture.running = false;
    capture.interceptOn = false;
    capture.interceptState = null;
    capture.heldCount = 0;
    await _unmount(tester);
  });

  testWidgets('a running capture with no requests yet says it waits', (tester) async {
    capture.running = true;
    capture.runningSince = DateTime.now();
    capture.settings.onlyApps = ['com.example.shop'];
    await _pumpHome(tester);
    expect(find.byKey(const ValueKey('waiting-traffic')), findsOneWidget);
    expect(find.text(t.waitingTitle), findsOneWidget);
    expect(find.text(t.capturedRequests), findsNothing);
    capture.running = false;
    await _unmount(tester);
  });

  testWidgets('adding an app from the overview stays on the overview', (tester) async {
    capture.debugSaveSettings = () async {};
    addTearDown(() => capture.debugSaveSettings = null);
    await _pumpHome(tester);
    await tester.tap(find.text(t.addAppsShort));
    await tester.pumpAndSettle();
    // The picker's own add, as a tap on an app does it.
    await capture.addScopeApp('com.example.shop');
    Navigator.of(tester.element(find.byType(AppsScreen))).pop('Shop');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('capture-card')), findsOneWidget);
    await _unmount(tester);
  });

  test('the pace counts the last minute of a running capture only', () {
    final now = DateTime.now();
    final flows = [_flow(1, ageMs: 5000), _flow(2, ageMs: 59 * 1000), _flow(3, ageMs: 61 * 1000)];
    expect(requestsLastMinute(flows, running: true, now: now), 2);
    expect(requestsLastMinute(flows, running: true, now: now.add(const Duration(seconds: 56))), 0);
    expect(requestsLastMinute(flows, running: false, now: now), 0);
  });

  testWidgets('the pace tile follows the clock without new flows', (tester) async {
    capture.running = true;
    capture.debugSetFlows([_flow(1, ageMs: 5000)]);
    await _pumpHome(tester);
    expect(find.text(t.perMinute(1)), findsOneWidget);
    // Changed with no notification from the capture (the wall clock of a test does not move):
    // the tile still picks it up on its own tick.
    capture.running = false;
    await tester.pump(const Duration(seconds: 6));
    expect(find.text(t.perMinute(0)), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('with decryption off the metadata note says why', (tester) async {
    capture.running = true;
    capture.settings.decryptTls = false;
    capture.debugSetFlows(_sample());
    await _pumpHome(tester);
    expect(find.text(t.capturingTitle), findsOneWidget);
    expect(find.text(t.metadataOnlyNote(1, decrypt: false, ca: CertNotice.missing)), findsOneWidget);
    capture.running = false;
    await _unmount(tester);
  });

  testWidgets('plain TCP is not counted as metadata only for a certificate reason', (tester) async {
    capture.debugSetFlows([_flow(1), _flow(2, method: '', host: 'mqtt.example.org', path: '', status: null, protocol: 'TCP')]);
    await _pumpHome(tester);
    expect(find.text(t.hostsSplit(1, 0)), findsOneWidget);
    expect(find.byKey(const ValueKey('metadata-note')), findsNothing);
    await _unmount(tester);
  });

  testWidgets('a host whose server failed is not put down to the certificate', (tester) async {
    FlowSummary tls(int id, String host, [String? error]) =>
        _flow(id, method: '', host: host, path: '', status: null, protocol: error == null ? 'TLS tunnel' : 'TLS', error: error);
    const reset = 'Cannot reach the server: Connection reset by peer (os error 104)';
    capture.running = true;
    capture.debugSetFlows([_flow(1), tls(2, 'ads.example.net', reset), tls(3, 'slow.example.net', 'Connect timeout')]);
    await _pumpHome(tester);
    expect(find.text(t.hostsSplit(1, 0)), findsOneWidget);
    expect(find.byKey(const ValueKey('metadata-note')), findsNothing);
    // One that failed once and went through undecrypted another time is counted, and so is a refusal.
    capture.debugSetFlows([
      _flow(1),
      tls(2, 'ads.example.net', reset),
      tls(3, 'bank.example.net', reset),
      tls(4, 'bank.example.net'),
      tls(5, 'shop.example.net', '$certRejectionPrefix (received fatal alert: UnknownCA).'),
    ]);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(t.hostsSplit(1, 2)), findsOneWidget);
    // Hosts shows the same two under the same words, and the third with its errors.
    await tester.tap(find.byKey(const ValueKey('metadata-note')));
    await _slide(tester);
    expect(find.text(t.tunnelledHostsN(2)), findsOneWidget);
    expect(find.text('bank.example.net'), findsOneWidget);
    expect(find.text('ads.example.net'), findsNothing);
    await tester.tap(find.text(t.allHostsN(4)));
    await tester.pump(const Duration(seconds: 1));
    final failed = find.ancestor(of: find.text('ads.example.net'), matching: find.byType(Card));
    expect(find.descendant(of: failed, matching: find.text('${t.fErrors}: 100%')), findsOneWidget);
    expect(find.descendant(of: failed, matching: find.text(t.tunnelledBadge)), findsNothing);
    expect(find.descendant(of: failed, matching: find.byIcon(Icons.lock_open_rounded)), findsNothing);
    capture.running = false;
    await _unmount(tester);
  });

  test('a server that does not answer is no metadata, whatever the next attempt comes to', () {
    FlowSummary tls(int id, {String? error, bool open = false, int ageMs = 3000}) =>
        _flow(id, method: '', path: '', status: null, protocol: 'TLS tunnel', error: error, open: open, ageMs: ageMs);
    bool counted(List<FlowSummary> flows) => groupByHost(flows).single.encryptedOnly;
    final dead = tls(1, error: 'Connect timeout', ageMs: 60000);
    expect(counted([dead]), isFalse);
    expect(counted([dead, tls(2, open: true)]), isFalse, reason: 'the next attempt says nothing yet');
    expect(counted([dead, tls(2, open: true, ageMs: 20000)]), isTrue, reason: 'open for longer than an attempt lasts');
    expect(counted([dead, tls(2)]), isTrue, reason: 'it went through');
    expect(counted([tls(1, open: true)]), isTrue);
  });

  testWidgets('the counter of requests shows the whole session on the traffic, without its filters', (tester) async {
    capture.debugSetFlows([for (var i = 1; i <= 1200; i++) _flow(i, path: '/v1/items/$i'), _flow(1201, method: 'POST', path: '/v1/cart')]);
    // Left on the traffic: a quick filter and a search.
    capture.filter.methods.add('POST');
    capture.setQuery('cart');
    await _pumpHome(tester);
    final requests = find.byKey(const ValueKey('tile-requests'));
    expect(find.descendant(of: requests, matching: find.text('1,201')), findsOneWidget);
    await tester.tap(requests);
    await _slide(tester);
    expect(capture.trafficFiltered, isFalse);
    expect(capture.visible.length, 1201);
    // The search field closed with the search.
    expect(find.byType(TextField), findsNothing);
    expect(find.text('/v1/items/1200'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('the traffic opens with the search kept in the capture', (tester) async {
    capture.debugSetFlows(_sample());
    // As after picture-in-picture: the screen is new, the search is not.
    capture.setQuery('cart');
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('nav-traffic')));
    await _slide(tester);
    expect(find.widgetWithText(TextField, 'cart'), findsOneWidget);
    expect(find.text('/v1/cart'), findsOneWidget);
    expect(find.text('/v1/items'), findsNothing);
    await _unmount(tester);
  });

  testWidgets('analytics counts the session, not the traffic search', (tester) async {
    capture.debugSetFlows(_sample());
    capture.setQuery('nothing matches this');
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('nav-analytics')));
    await _slide(tester);
    expect(find.text(t.noDataInWindow), findsNothing);
    await _unmount(tester);
  });

  testWidgets('analytics: the busiest endpoints under the chart, and only the statuses there are', (tester) async {
    capture.debugSetFlows([..._sample(), _flow(4, path: '/v1/gone', status: 404)]);
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('nav-analytics')));
    await _slide(tester);
    expect(tester.getTopLeft(find.text(t.topEndpoints)).dy, lessThan(tester.getTopLeft(find.text(t.statusDistribution)).dy));
    expect(find.text(t.status2xx), findsOneWidget);
    expect(find.text('2 (50.0%)'), findsOneWidget);
    expect(find.text(t.status4xx), findsOneWidget);
    expect(find.text(t.status3xx), findsNothing);
    expect(find.text(t.status5xx), findsNothing);
    expect(find.text(t.statusErrors), findsNothing);
    // Half the bar is 2xx, a quarter 4xx; the rest is the tunnel, which has no status.
    double part(String cls) => tester.getSize(find.byKey(ValueKey('status-part-$cls'))).width;
    expect(part('2xx') / part('4xx'), moreOrLessEquals(2, epsilon: 0.05));
    await _unmount(tester);
  });

  testWidgets('analytics of tunnels alone has no statuses', (tester) async {
    capture.debugSetFlows([_flow(1, method: '', host: 'pinned.example.net', path: '', status: null, protocol: 'TLS tunnel')]);
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('nav-analytics')));
    await _slide(tester);
    expect(find.text(t.requestsOverTime), findsOneWidget);
    expect(find.text(t.statusDistribution), findsNothing);
    await _unmount(tester);
  });

  testWidgets('the quick filters offer the methods the session has', (tester) async {
    capture.debugSetFlows(_sample());
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('nav-traffic')));
    await _slide(tester);
    // A chip and the request's own pill.
    expect(find.text('POST'), findsNWidgets(2));
    expect(find.text('4xx/5xx'), findsOneWidget);
    for (final m in ['PUT', 'PATCH', 'DELETE']) {
      expect(find.text(m), findsNothing);
    }
    // A method sent in lower case is the same to the filter, so it has its chip.
    capture.debugSetFlows([_flow(1, method: 'patch')]);
    await tester.pump();
    expect(find.text('PATCH'), findsOneWidget);
    // Whatever the method, the usual ones first; a tunnel has none.
    capture.debugSetFlows([
      _flow(1, method: 'PROPFIND'),
      _flow(2, method: 'OPTIONS'),
      _flow(3, method: 'HEAD'),
      _flow(4, method: '', host: 'pinned.example.net', path: '', status: null, protocol: 'TLS tunnel'),
    ]);
    await tester.pump();
    final bar = find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.horizontal);
    List<String?> chips() => [for (final e in find.descendant(of: bar, matching: find.byType(Text)).evaluate()) (e.widget as Text).data];
    expect(chips(), [t.allShort, 'HEAD', 'OPTIONS', 'PROPFIND', '4xx/5xx']);
    await tester.tap(find.descendant(of: bar, matching: find.text('HEAD')));
    await tester.pump();
    expect(find.byType(FlowRow), findsOneWidget);
    // The chip says it already: no second bar for it.
    expect(bar, findsOneWidget);
    await tester.tap(find.descendant(of: bar, matching: find.text('HEAD')));
    await tester.pump();
    expect(find.byType(FlowRow), findsNWidgets(4));
    // One picked stays while it filters, even with its requests gone.
    capture.filter.methods.add('PUT');
    capture.filterChanged();
    await tester.pump();
    expect(find.text('PUT'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a long host has the room the duration leaves', (tester) async {
    const host = 'api.a-rather-long-name.example.com';
    capture.debugSetFlows([_flow(1, host: host, path: '/v1/items')]);
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('nav-traffic')));
    await _slide(tester);
    final row = tester.getRect(find.byType(FlowRow));
    final duration = tester.getRect(find.descendant(of: find.byType(FlowRow), matching: find.text(formatDuration(120))));
    // The duration ends the line, at the card's padding, whatever its length.
    expect(row.right - duration.right, moreOrLessEquals(22, epsilon: 2));
    // And the host with the time reaches up to it.
    final time = tester.getRect(find.textContaining(RegExp(r'^\d\d:\d\d:\d\d$')));
    expect(duration.left - time.right, moreOrLessEquals(8, epsilon: 2));
    await _unmount(tester);
  });

  group('sliding between sections', () {
    final overview = find.byType(DashboardTab);
    // Private to the home screen: found by name. Offstage once it slid away, as hidden sections are.
    final traffic = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_TrafficTab');
    // Free space on the overview with nothing picked, away from its big "+".
    const free = Offset(206, 120);

    testWidgets('a swipe on free space drags the section with the finger and slides on to the next', (tester) async {
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      // The next section is built only once it is dragged in.
      expect(traffic, findsNothing);

      final gesture = await tester.startGesture(free);
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(-20, 0));
        await tester.pump();
      }
      // Both on screen, side by side, where the finger put them.
      expect(tester.getTopLeft(overview).dx, moreOrLessEquals(-120));
      expect(tester.getTopLeft(traffic).dx, moreOrLessEquals(412.0 - 120));

      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      // On its way: further than the finger left it, not there yet.
      final x = tester.getTopLeft(traffic).dx;
      expect(x, lessThan(412 - 160));
      expect(x, greaterThan(0));

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(tester.getTopLeft(traffic).dx, 0);
      // The overview went offstage, its tickers off.
      expect(overview, findsNothing);
      expect(find.byType(DashboardTab, skipOffstage: false), findsOneWidget);
      expect(TickerMode.valuesOf(tester.element(find.byType(DashboardTab, skipOffstage: false))).enabled, isFalse);
      await _unmount(tester);
    });

    testWidgets('a short fling still goes on to the next section', (tester) async {
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      await tester.flingFrom(free, const Offset(-60, 0), 1500);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(overview, findsNothing);
      expect(tester.getTopLeft(traffic).dx, 0);
      await _unmount(tester);
    });

    testWidgets('a short, slow swipe springs back', (tester) async {
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      await tester.timedDragFrom(free, const Offset(-70, 0), const Duration(milliseconds: 700));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(tester.getTopLeft(overview).dx, 0);
      // Dragged in, so built, but back offstage.
      expect(traffic, findsNothing);
      expect(find.text(t.capturedRequests), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('past the first section a swipe only gives a little, and comes back', (tester) async {
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      final gesture = await tester.startGesture(free);
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(30, 0));
        await tester.pump();
      }
      final x = tester.getTopLeft(overview).dx;
      expect(x, greaterThan(0));
      expect(x, lessThan(412 * 0.07));
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(tester.getTopLeft(overview).dx, 0);
      await _unmount(tester);
    });

    testWidgets('a swipe that starts at the screen\'s edge is left to the system', (tester) async {
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      await tester.timedDragFrom(const Offset(405, 120), const Offset(-300, 0), const Duration(milliseconds: 300));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(overview).dx, 0);
      expect(traffic, findsNothing);
      await _unmount(tester);
    });

    testWidgets('a swipe on a card that swipes away moves the card, not the section', (tester) async {
      capture.running = true;
      capture.runningSince = DateTime.now();
      capture.settings.onlyApps = ['com.example.shop'];
      await _pumpHome(tester);
      await tester.drag(find.byKey(const ValueKey('app-com.example.shop')), const Offset(-600, 0));
      await tester.pump(const Duration(seconds: 1));
      // The card's own question, and the overview where it was.
      expect(find.text(t.lastAppTitle), findsOneWidget);
      expect(tester.getTopLeft(overview).dx, 0);
      expect(find.byWidgetPredicate((w) => w.runtimeType.toString() == '_TrafficTab', skipOffstage: false), findsNothing);
      await tester.tap(find.text(t.cancel));
      await tester.pump(const Duration(seconds: 1));
      capture.running = false;
      await _unmount(tester);
    });

    testWidgets('a section keeps its scroll when it slides away and back', (tester) async {
      capture.debugSetFlows([for (var i = 1; i <= 60; i++) _flow(i, path: '/v1/items/$i')]);
      await _pumpHome(tester);
      await tester.timedDragFrom(free, const Offset(-250, 0), const Duration(milliseconds: 300));
      await _slide(tester);
      expect(overview, findsNothing);
      _list(tester).position.jumpTo(1500);
      await tester.pump();
      final offset = _list(tester).position.pixels;
      expect(offset, greaterThan(0));

      // Back to the overview from the bottom navigation, which slides too.
      await tester.tap(find.byKey(const ValueKey('nav-overview')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getTopLeft(overview).dx, inExclusiveRange(-412, 0));
      await _slide(tester);
      expect(tester.getTopLeft(overview).dx, 0);
      expect(traffic, findsNothing);

      // And swiped to the traffic again: where it was.
      await tester.timedDragFrom(free, const Offset(-250, 0), const Duration(milliseconds: 300));
      await _slide(tester);
      expect(_list(tester).position.pixels, offset);
      await _unmount(tester);
    });

    testWidgets('a second swipe caught on the way goes on to the section after', (tester) async {
      final hosts = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_HostsTab');
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      await tester.flingFrom(free, const Offset(-60, 0), 1500);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getTopLeft(traffic).dx, inExclusiveRange(0, 412));

      final gesture = await tester.startGesture(free);
      for (var i = 0; i < 12; i++) {
        await gesture.moveBy(const Offset(-25, 0));
        await tester.pump();
      }
      // Past the traffic the hosts come in, still with the finger.
      final x = tester.getTopLeft(traffic).dx;
      expect(x, lessThan(0));
      expect(tester.getTopLeft(hosts).dx, moreOrLessEquals(x + 412));

      // A turn of the finger moves them back at once.
      for (var i = 0; i < 4; i++) {
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
      }
      expect(tester.getTopLeft(traffic).dx, moreOrLessEquals(x + 80));

      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-25, 0));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(tester.getTopLeft(hosts).dx, 0);
      expect(traffic, findsNothing);
      // The bottom navigation follows: the hosts are the section picked.
      expect(find.descendant(of: find.byKey(const ValueKey('nav-hosts')), matching: find.byIcon(Icons.dns)), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the bottom navigation during a slide turns it from where it is', (tester) async {
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      await tester.flingFrom(free, const Offset(-60, 0), 1500);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final x = tester.getTopLeft(traffic).dx;
      expect(x, inExclusiveRange(0, 412));

      await tester.tap(find.byKey(const ValueKey('nav-overview')));
      await tester.pump();
      // No jump to where the slide was headed: the traffic goes back from where it stood.
      expect(tester.getTopLeft(traffic).dx, inInclusiveRange(x - 1, x + 60));
      expect(tester.getTopLeft(overview).dx, moreOrLessEquals(tester.getTopLeft(traffic).dx - 412));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getTopLeft(traffic).dx, greaterThan(x));

      await _slide(tester);
      expect(tester.getTopLeft(overview).dx, 0);
      expect(traffic, findsNothing);
      await _unmount(tester);
    });

    testWidgets('a swipe that catches the overview giving back goes on from where it is', (tester) async {
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      var gesture = await tester.startGesture(free);
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(30, 0));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final x = tester.getTopLeft(overview).dx;
      expect(x, greaterThan(1));

      gesture = await tester.startGesture(free);
      await gesture.moveBy(const Offset(-20, 0));
      await tester.pump();
      // Still giving, a little less: not thrown back to where it stands at rest.
      final caught = tester.getTopLeft(overview).dx;
      expect(caught, inExclusiveRange(0, x));
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(tester.getTopLeft(overview).dx, 0);
      await _unmount(tester);
    });

    testWidgets('a swipe that catches a spring back needs no more than a fresh one', (tester) async {
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      var gesture = await tester.startGesture(free);
      for (var i = 0; i < 3; i++) {
        await gesture.moveBy(const Offset(-20, 0));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getTopLeft(overview).dx, inExclusiveRange(-60, 0));

      // 30% of the width: as much as turns a fresh swipe to the next section.
      gesture = await tester.startGesture(free);
      for (var i = 0; i < 5; i++) {
        await gesture.moveBy(const Offset(-25, 0));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(overview, findsNothing);
      expect(tester.getTopLeft(traffic).dx, 0);
      await _unmount(tester);
    });

    testWidgets('a frame of a slide repaints the sections, not the bottom navigation', (tester) async {
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      // The first repaint boundary above the overview's place on the row.
      RenderObject? boundary = tester.renderObject(find.ancestor(of: overview, matching: find.byType(FractionalTranslation)).first);
      do {
        boundary = boundary!.parent;
      } while (boundary != null && !boundary.isRepaintBoundary);
      expect(boundary, isNotNull);
      var nav = tester.renderObject(find.byKey(const ValueKey('nav-overview'))) as RenderObject?;
      while (nav != null && nav != boundary) {
        nav = nav.parent;
      }
      expect(nav, isNull);
      await _unmount(tester);
    });

    testWidgets('the bottom navigation slides straight to a far section', (tester) async {
      capture.debugSetFlows(_sample());
      await _pumpHome(tester);
      await tester.tap(find.byKey(const ValueKey('nav-analytics')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Analytics comes in from the right, beside the overview, without the sections between.
      expect(tester.getTopLeft(overview).dx, inExclusiveRange(-412, 0));
      expect(find.byWidgetPredicate((w) => w.runtimeType.toString() == '_TrafficTab', skipOffstage: false), findsNothing);
      expect(find.text(t.minutes15), findsOneWidget);
      await _slide(tester);
      expect(overview, findsNothing);
      expect(find.text(t.minutes15), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('Back', () {
    late List<String> calls;
    late int exits;
    var pipWorks = true;

    void watch(WidgetTester tester) {
      calls = [];
      exits = 0;
      pipWorks = true;
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (call) async {
        if (call.method == 'toast') calls.add('toast ${call.arguments}');
        if (call.method == 'enterPip' || call.method == 'toBackground') calls.add(call.method);
        return switch (call.method) {
          'listApps' => <Object>[],
          'enterPip' => pipWorks,
          _ => null,
        };
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    }

    Future<void> back(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pump();
    }

    for (final tab in HomeTab.values) {
      testWidgets('in ${tab.name}: the first says so and stays there, the second leaves', (tester) async {
        watch(tester);
        capture.debugSetFlows(_sample());
        await _pumpHome(tester);
        await tester.tap(find.byKey(ValueKey('nav-${tab.name}')));
        await _slide(tester);
        final page = find.byWidgetPredicate((w) => w.runtimeType.toString() == switch (tab) {
          HomeTab.overview => 'DashboardTab',
          HomeTab.traffic => '_TrafficTab',
          HomeTab.hosts => '_HostsTab',
          HomeTab.analytics => 'AnalyticsScreen',
        });
        expect(page, findsOneWidget);
        await back(tester);
        await _slide(tester);
        expect(calls, ['toast ${t.exitAgain}']);
        expect(exits, 0);
        expect(page, findsOneWidget);
        await back(tester);
        expect(exits, 1);
        expect(calls, hasLength(1));
        await _unmount(tester);
      });
    }

    testWidgets('a second one too late only says so again', (tester) async {
      watch(tester);
      await _pumpHome(tester);
      await back(tester);
      await tester.pump(const Duration(milliseconds: 2100));
      await back(tester);
      expect(exits, 0);
      expect(calls, ['toast ${t.exitAgain}', 'toast ${t.exitAgain}']);
      await _unmount(tester);
    });

    /// Capture runs, or restarts with a new list of apps: Stop shows either way.
    void capturing({required bool floating, bool restarting = false}) {
      final was = capture.settings.floating;
      addTearDown(() => capture.settings.floating = was);
      capture.settings.floating = floating;
      capture.settings.onlyApps = ['com.example.shop'];
      capture.running = !restarting;
      capture.restarting = restarting;
      capture.debugSetFlows(_sample());
    }

    for (final tab in HomeTab.values) {
      testWidgets('during capture one is enough in ${tab.name}: the app shrinks into the window', (tester) async {
        watch(tester);
        capturing(floating: true);
        await _pumpHome(tester);
        await tester.tap(find.byKey(ValueKey('nav-${tab.name}')));
        await _slide(tester);
        await back(tester);
        expect(calls, ['enterPip']);
        // Back in the app one is enough again.
        await back(tester);
        expect(calls, ['enterPip', 'enterPip']);
        expect(exits, 0);
        await _unmount(tester);
      });
    }

    testWidgets('one is enough while capture restarts too', (tester) async {
      watch(tester);
      capturing(floating: true, restarting: true);
      await _pumpHome(tester);
      await back(tester);
      expect(calls, ['enterPip']);
      expect(exits, 0);
      await _unmount(tester);
    });

    testWidgets('during capture without the window the first says so, the second goes to the background', (tester) async {
      watch(tester);
      capturing(floating: true);
      pipWorks = false;
      await _pumpHome(tester);
      await back(tester);
      expect(calls, ['enterPip', 'toast ${t.exitAgain}']);
      await back(tester);
      expect(calls.skip(2), ['enterPip', 'toBackground']);
      expect(exits, 0);
      await _unmount(tester);
    });

    testWidgets('during capture with the window off in Settings it takes two', (tester) async {
      watch(tester);
      capturing(floating: false);
      await _pumpHome(tester);
      await back(tester);
      expect(calls, ['toast ${t.exitAgain}']);
      expect(exits, 0);
      await back(tester);
      expect(exits, 1);
      expect(calls, hasLength(1));
      await _unmount(tester);
    });

    testWidgets('once capture stops it takes two again', (tester) async {
      watch(tester);
      capturing(floating: true);
      await _pumpHome(tester);
      await back(tester);
      expect(calls, ['enterPip']);
      capture.running = false;
      capture.debugSetFlows(_sample());
      await tester.pump();
      await back(tester);
      expect(calls.skip(1), ['toast ${t.exitAgain}']);
      await back(tester);
      expect(exits, 1);
      await _unmount(tester);
    });
  });

  testWidgets('"Only this host" from a request filters the traffic', (tester) async {
    capture.settings.onlyApps = ['com.example.shop'];
    capture.debugSetFlows(_sample());
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('nav-traffic')));
    await tester.pumpAndSettle();
    expect(find.text('pinned.example.net'), findsOneWidget);
    await tester.longPress(find.text('/v1/cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.onlyThisHost));
    await tester.pumpAndSettle();
    expect(capture.filter.hosts, {'api.example.com'});
    expect(capture.hostFilter.active, 0);
    // The traffic, with Start floating over it.
    expect(find.text(t.start), findsOneWidget);
    expect(find.text('pinned.example.net'), findsNothing);
    // The filter window names the host and takes it off.
    await tester.tap(find.byTooltip(t.filters).first);
    await tester.pumpAndSettle();
    final chip = find.descendant(of: find.byType(BottomSheet), matching: find.widgetWithText(InputChip, 'api.example.com'));
    await tester.scrollUntilVisible(chip, 120, scrollable: find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).first);
    await tester.tap(find.descendant(of: chip, matching: find.byTooltip('Delete')));
    await tester.pump();
    expect(find.text(t.scopeEmpty), findsOneWidget);
    await tester.tap(find.text(t.apply));
    await tester.pumpAndSettle();
    expect(capture.filter.active, 0);
    await _unmount(tester);
  });

  group('the filters and the apps to capture', () {
    const shop = 'com.example.shop', bank = 'com.example.bank';
    const bankApp = AppInfo(uid: 10200, package: bank, label: 'Bank');
    setUp(() {
      capture.debugSaveSettings = () async {};
      capture.running = false;
      capture.settings.onlyApps = [shop, bank];
      capture.debugSetFlows([
        _flow(1, host: 'api.example.com'),
        _flow(2, host: 'cdn.example.net'),
        _flow(3, host: 'cdn.example.net', app: bankApp),
        _flow(4, host: 'api.bank.example', app: bankApp),
      ]);
    });
    void choose(List<String> hosts) {
      capture.settings
        ..scopeHosts = hosts
        ..scopeOnly = true;
      capture.filter
        ..scope = hosts
        ..onlyScope = true;
    }

    tearDown(() {
      capture.debugSaveSettings = null;
      capture.settings
        ..scopeHosts = []
        ..scopeOnly = false;
      capture.filter
        ..reset()
        ..scope = const [];
      capture.hostFilter.reset();
      capture.analyticsFilter.reset();
    });

    test('an app taken off takes its hosts and itself off every filter, and Undo puts them back', () async {
      choose(['api.example.com']);
      capture.filter.hosts.add('api.example.com');
      capture.filter.apps.addAll([shop, bank]);
      capture.hostFilter.apps.add(shop);
      capture.analyticsFilter.hosts.addAll(['api.example.com', 'api.bank.example']);
      await capture.removeScopeApp(shop);
      expect(capture.settings.scopeHosts, isEmpty);
      expect(capture.settings.scopeOnly, isFalse, reason: 'the other app is recorded in full');
      expect(capture.filter.onlyScope, isFalse);
      expect(capture.filter.hosts, isEmpty);
      expect(capture.filter.apps, {bank});
      expect(capture.hostFilter.active, 0);
      expect(capture.analyticsFilter.hosts, {'api.bank.example'});
      await capture.restoreScopeApp(shop, 0);
      expect(capture.settings.onlyApps, [shop, bank]);
      expect(capture.settings.scopeHosts, ['api.example.com']);
      expect(capture.settings.scopeOnly, isTrue);
      expect(capture.filter.scope, ['api.example.com']);
      expect(capture.filter.onlyScope, isTrue);
      expect(capture.filter.apps, {shop, bank});
      expect(capture.hostFilter.apps, {shop});
    });

    test('a host another app uses too stays, also with the requests cleared', () async {
      choose(['api.example.com', 'cdn.example.net']);
      capture.debugOnBatch(FlowBatch(cleared: true, removed: Int64List(0), flows: const [], heldCount: 0, heldGeneration: 0, savedRevision: 0, stepsRevision: 0));
      await capture.removeScopeApp(shop);
      expect(capture.settings.scopeHosts, ['cdn.example.net']);
      expect(capture.settings.scopeOnly, isTrue);
      await capture.removeScopeApp(bank);
      expect(capture.settings.scopeHosts, isEmpty);
      expect(capture.settings.scopeOnly, isFalse);
    });

    test('an app picked again after its Undo is gone comes without the old filters', () async {
      choose(['api.example.com']);
      final token = capture.hideAppFlows(shop);
      capture.debugDeleteFlows = (_) async {};
      addTearDown(() => capture.debugDeleteFlows = null);
      await capture.removeScopeApp(shop);
      await capture.deleteAppFlows(shop, token);
      await capture.restoreScopeApp(shop, 0);
      expect(capture.settings.scopeHosts, isEmpty);
    });

    test('the whole phone taken off takes every selected host, and Undo puts them back', () async {
      capture.settings.chooseWholePhone();
      choose(['api.example.com']);
      final undo = await capture.removeWholePhone();
      expect(capture.settings.hasScope, isFalse);
      expect(capture.settings.scopeOnly, isFalse);
      expect(capture.settings.scopeHosts, isEmpty);
      await undo();
      expect(capture.settings.scopeHosts, ['api.example.com']);
      expect(capture.settings.scopeOnly, isTrue);
    });

    test('opened anew, the app forgets the selected hosts, unless capture went on without it', () async {
      choose(['api.example.com']);
      capture.running = true;
      await capture.forgetSelectedHosts();
      expect(capture.settings.scopeHosts, ['api.example.com']);
      capture.running = false;
      await capture.forgetSelectedHosts();
      expect(capture.settings.scopeHosts, isEmpty);
      expect(capture.settings.scopeOnly, isFalse);
      expect(capture.filter.onlyScope, isFalse);
    });
  });

  testWidgets('removing the last app during capture asks first', (tester) async {
    capture.running = true;
    capture.settings.onlyApps = ['com.example.shop'];
    _freshApps();
    await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: const ScopeAppsScreen()));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const ValueKey('app-com.example.shop')), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text(t.lastAppTitle), findsOneWidget);
    // Stop or keep the app: going on with every app of the device is no longer offered.
    expect(find.text(t.stopCapture), findsOneWidget);
    await tester.tap(find.text(t.cancel));
    await tester.pumpAndSettle();
    // Kept: capture does not go on with every app of the device.
    expect(capture.settings.onlyApps, ['com.example.shop']);
    expect(find.byKey(const ValueKey('app-com.example.shop')), findsOneWidget);
    capture.running = false;
    await tester.pumpWidget(const SizedBox());
  });

  for (final brightness in Brightness.values) {
    for (final lang in ['uk', 'en']) {
      for (final whole in [false, true]) {
        testWidgets('360 dp, text at 200%, $lang, ${brightness.name}${whole ? ', whole phone' : ''}: nothing overflows', (tester) async {
          setLanguage(lang);
          capture.ca = CaInfo(pem: '', der: Uint8List(0), commonName: 'HttpSapsan CA', subjectHash: 'abcd1234');
          if (whole) {
            capture.settings.captureWholePhone = true;
            capture.root = RootState.granted;
          } else {
            capture.settings.onlyApps = ['com.example.shop', 'org.example.a.very.long.package.name.that.goes.on'];
            capture.root = RootState.granted;
          }
          capture.running = true;
          capture.runningSince = DateTime.now();
          capture.debugSetFlows([..._sample(), for (var i = 10; i < 1500; i++) _flow(i, path: '/v1/items/$i')]);
          await _pumpHome(tester, brightness: brightness, textScale: 2, size: const Size(360, 760));
          // Down the whole overview.
          for (var i = 0; i < 8; i++) {
            _list(tester).position.jumpTo(_list(tester).position.pixels + 300);
            await tester.pump();
          }
          for (final tab in ['traffic', 'hosts', 'analytics']) {
            await tester.tap(find.byKey(ValueKey('nav-$tab')));
            await _slide(tester);
          }
          expect(tester.takeException(), isNull);
          capture.running = false;
          await _unmount(tester);
        });
      }
    }
  }

  for (final brightness in Brightness.values) {
    for (final lang in ['uk', 'en']) {
      for (final scope in ['none', 'apps', 'whole']) {
        testWidgets('360 dp, text at 200%, $lang, ${brightness.name}, before Start, scope $scope: the card does not overflow', (tester) async {
          setLanguage(lang);
          capture.ca = CaInfo(pem: '', der: Uint8List(0), commonName: 'HttpSapsan CA', subjectHash: 'abcd1234');
          if (scope == 'apps') {
            capture.settings.onlyApps = ['com.example.shop', 'org.example.a.very.long.package.name.that.goes.on', 'c.three', 'd.four'];
            capture.root = RootState.granted;
          }
          capture.settings.captureWholePhone = scope == 'whole';
          if (scope == 'whole') {
            capture.root = RootState.granted;
          }
          await _pumpHome(tester, brightness: brightness, textScale: 2, size: const Size(360, 760));
          expect(scope == 'none' ? find.text(t.certInstall) : find.byKey(const ValueKey('cert-line')), findsOneWidget);
          expect(tester.takeException(), isNull);
          await _unmount(tester);
        });
      }
    }
  }

  testWidgets('360 dp, text at 200%, uk: the picker and the scope screen do not overflow', (tester) async {
    setLanguage('uk');
    tester.view.physicalSize = const Size(360, 760) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Widget app(Widget home) => MaterialApp(
      theme: appTheme(Brightness.dark),
      home: home,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
    );
    capture.settings.captureWholePhone = true;
    _freshApps();
    await tester.pumpWidget(app(const AppsScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(app(const ScopeAppsScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  group('the Hosts section', () {
    const other = AppInfo(uid: 10200, package: 'com.example.other', label: 'Other');

    // Four hosts of two apps; the WebSocket host has only a pinned request.
    List<FlowSummary> sample() => [
      _flow(1),
      _flow(2, method: 'POST', path: '/v1/cart', status: 500),
      _flow(3, method: '', host: 'pinned.example.net', path: '', status: null, protocol: 'TLS tunnel'),
      _flow(4, host: 'cdn.other.org', path: '/a.png', status: 404, protocol: 'HTTP/1.1', app: other),
      _flow(5, host: 'ws.other.org', path: '/socket', status: 101, protocol: 'WebSocket', app: other, pinned: true),
    ];

    late List<List<int>> deleted;
    late int cleared;

    setUp(() {
      deleted = [];
      cleared = 0;
      capture.debugDeleteFlows = (ids) async => deleted.add(ids);
      // As the core does: every request but the pinned ones goes, and the batch says so.
      capture.debugClearFlows = () async {
        cleared++;
        capture.debugSetFlows([for (final f in capture.all) if (f.pinned) f]);
      };
      capture.debugSaveSettings = () async {};
      capture.debugStopCore = () async {};
    });

    tearDown(() {
      capture.debugDeleteFlows = null;
      capture.debugClearFlows = null;
      capture.debugSaveSettings = null;
      capture.debugStopCore = null;
    });

    Future<void> openHosts(WidgetTester tester, {double textScale = 1, Size size = const Size(412, 900), Brightness brightness = Brightness.dark}) async {
      await _pumpHome(tester, textScale: textScale, size: size, brightness: brightness);
      await tester.tap(find.byKey(const ValueKey('nav-hosts')));
      await _slide(tester);
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    List<String> shownHosts() => [
      for (final h in ['api.example.com', 'pinned.example.net', 'cdn.other.org', 'ws.other.org'])
        if (find.text(h).evaluate().isNotEmpty) h,
    ];

    // The card slides away, then its space closes: frame by frame, so onDismissed runs.
    Future<void> swipeAway(WidgetTester tester, String key) async {
      await tester.drag(find.byKey(ValueKey(key)), const Offset(-600, 0));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    IconButton deleteButton(WidgetTester tester) => tester.widget<IconButton>(find.byKey(const ValueKey('hosts-delete')));

    test('the filter matches a host by any of its apps, status classes and protocols', () {
      final groups = {for (final g in groupByHost(sample())) g.host: g};
      final f = HostFilter();
      expect(groups.values.every(f.matches), isTrue);
      f.apps.add('com.example.other');
      expect([for (final g in groups.values) if (f.matches(g)) g.host]..sort(), ['cdn.other.org', 'ws.other.org']);
      f
        ..reset()
        ..status.addAll({'5xx', '4xx'});
      expect([for (final g in groups.values) if (f.matches(g)) g.host]..sort(), ['api.example.com', 'cdn.other.org']);
      f.protocols.add('HTTP/2');
      expect([for (final g in groups.values) if (f.matches(g)) g.host], ['api.example.com']);
      f
        ..reset()
        ..protocols.add('TLS tunnel');
      expect([for (final g in groups.values) if (f.matches(g)) g.host], ['pinned.example.net']);
      expect(f.active, 1);
    });

    testWidgets('the filter sheet narrows the hosts, with a count on its button, and works with the search', (tester) async {
      capture.debugSetFlows(sample());
      await openHosts(tester);
      expect(shownHosts(), hasLength(4));

      await tester.tap(find.byKey(const ValueKey('hosts-filter')));
      await settle(tester);
      expect(find.text(t.hostsFilters), findsOneWidget);
      // Protocols are the session's, by their shown names.
      expect(find.text(t.protocolName('TLS tunnel')), findsOneWidget);
      expect(find.text('WebSocket'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('host-filter-app-com.example.other')));
      await tester.pump();
      await tester.tap(find.text(t.apply));
      await settle(tester);
      expect(shownHosts(), ['cdn.other.org', 'ws.other.org']);
      expect(capture.hostFilter.apps, {'com.example.other'});
      // The section's own: the traffic and Analytics stay as they were.
      expect(capture.filter.active, 0);
      expect(capture.analyticsFilter.active, 0);
      expect(capture.visible, hasLength(capture.all.length));
      final badge = find.ancestor(of: find.byKey(const ValueKey('hosts-filter')), matching: find.byType(Badge));
      expect(tester.widget<Badge>(badge).isLabelVisible, isTrue);
      expect(find.descendant(of: badge, matching: find.text('1')), findsOneWidget);

      // A status class too: hosts with a 4xx.
      await tester.tap(find.byKey(const ValueKey('hosts-filter')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('host-filter-status-4xx')));
      await tester.pump();
      await tester.tap(find.text(t.apply));
      await settle(tester);
      expect(shownHosts(), ['cdn.other.org']);
      expect(find.descendant(of: badge, matching: find.text('2')), findsOneWidget);

      // Reset in the sheet, then a search: the search alone narrows.
      await tester.tap(find.byKey(const ValueKey('hosts-filter')));
      await settle(tester);
      await tester.tap(find.text(t.resetFilters).last);
      await settle(tester);
      expect(find.text(t.apply), findsNothing);
      expect(shownHosts(), hasLength(4));
      expect(tester.widget<Badge>(badge).isLabelVisible, isFalse);
      await _search(tester, 'example');
      await tester.pump();
      expect(shownHosts(), ['api.example.com', 'pinned.example.net']);
      // And the chips with it: metadata only.
      await tester.ensureVisible(find.text(t.tunnelledHostsN(1)));
      await tester.pump();
      await tester.tap(find.text(t.tunnelledHostsN(1)));
      await tester.pump();
      expect(shownHosts(), ['pinned.example.net']);
      await _unmount(tester);
    });

    testWidgets('why hosts are metadata only is said once above the list, by where the certificate is', (tester) async {
      final trust = capture.trust;
      addTearDown(() => capture.trust = trust);
      capture.debugSetFlows([
        _flow(1, path: '/v1/items'),
        for (var i = 2; i < 5; i++) _flow(i, method: '', host: 'video$i.example.net', path: '', status: null, protocol: 'TLS tunnel'),
      ]);
      capture.trust = (user: true, system: false);
      await openHosts(tester);
      expect(find.text(t.hostTunnelText), findsOneWidget);
      // Expected without root, so the badge is plain, not a failure's.
      final badges = tester.widgetList<Pill>(find.widgetWithText(Pill, t.tunnelledBadge));
      expect(badges, hasLength(3));
      expect(badges.every((b) => b.tone == null), isTrue);
      // Beside the decrypted ones there is nothing to explain.
      await tester.tap(find.text(t.decryptedHostsN(1)));
      await tester.pump();
      expect(find.text(t.hostTunnelText), findsNothing);
      await _unmount(tester);

      capture.trust = (user: false, system: false);
      await openHosts(tester);
      expect(find.text(t.hostRejectedText(CertNotice.missing)), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a host card says what failed, and its arrow unfolds the endpoints', (tester) async {
      capture.debugSetFlows([
        for (var i = 1; i <= 300; i++) _flow(i, path: '/v1/items'),
        _flow(301, path: '/v1/gone', status: 404),
        _flow(302, host: 'cdn.other.org', path: '/a.png'),
      ]);
      await openHosts(tester);
      // A rare failure is there; success has no chip.
      expect(find.text('4xx: <1%'), findsOneWidget);
      expect(find.textContaining('2xx'), findsNothing);
      expect(find.text('/v1/gone'), findsNothing);
      final arrow = find.byKey(const ValueKey('endpoints-api.example.com'));
      expect(tester.widget<IconButton>(arrow).tooltip, t.endpointsShort);
      await tester.tap(arrow);
      await tester.pump();
      expect(find.text('/v1/gone'), findsOneWidget);
      expect(tester.widget<IconButton>(arrow).tooltip, t.hideShort);
      await tester.tap(arrow);
      await tester.pump();
      expect(find.text('/v1/gone'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('the traffic filters by app and protocol in its own window, apart from the hosts', (tester) async {
      capture.debugSetFlows(sample());
      await openHosts(tester);
      await tester.tap(find.byKey(const ValueKey('nav-traffic')));
      await settle(tester);
      Future<void> pick(Finder chip) async {
        await tester.tap(find.byTooltip(t.filters).first);
        await settle(tester);
        await tester.scrollUntilVisible(chip, 120, scrollable: find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).first);
        await tester.tap(chip);
        await tester.pump();
        await tester.tap(find.text(t.apply));
        await settle(tester);
      }

      // By its icon: "Other" is a content type too.
      await pick(find.ancestor(of: find.byWidgetPredicate((w) => w is AppIcon && w.package == 'com.example.other'), matching: find.byType(FilterChip)));
      expect(capture.filter.apps, {'com.example.other'});
      expect(capture.visible.map((f) => f.app?.package).toSet(), {'com.example.other'});
      await pick(find.widgetWithText(FilterChip, 'WebSocket'));
      expect(capture.visible.map((f) => f.protocol).toSet(), {'WebSocket'});
      expect(capture.hostFilter.active, 0);
      expect(capture.analyticsFilter.active, 0);
      // Each has a chip over the list that takes it off.
      expect(find.widgetWithText(InputChip, 'WebSocket'), findsOneWidget);
      await tester.tap(find.text(t.resetFilters));
      await tester.pump();
      expect(capture.filter.active, 0);
      await tester.tap(find.byKey(const ValueKey('nav-hosts')));
      await settle(tester);
      expect(shownHosts(), hasLength(4));
      await _unmount(tester);
    });

    testWidgets('the delete button with a search deletes the hosts shown, pinned requests stay', (tester) async {
      capture.debugSetFlows(sample());
      await openHosts(tester);
      await _search(tester, 'other');
      await tester.pump();
      expect(shownHosts(), ['cdn.other.org', 'ws.other.org']);
      await tester.tap(find.byKey(const ValueKey('hosts-delete')));
      await settle(tester);
      expect(find.text(t.deleteShownHostsTitle), findsOneWidget);
      // The WebSocket host has only a pinned request: it stays, so one host goes.
      expect(find.text(t.deleteHostsText(1, 1, 1)), findsOneWidget);
      // Cancel keeps everything.
      await tester.tap(find.text(t.cancel));
      await settle(tester);
      expect(deleted, isEmpty);
      await tester.tap(find.byKey(const ValueKey('hosts-delete')));
      await settle(tester);
      await tester.tap(find.text(t.delete));
      await settle(tester);
      expect(deleted, [
        [4],
      ]);
      expect(cleared, 0);
      expect([for (final f in capture.all) f.id.toInt()], [1, 2, 3, 5]);
      // Only the pinned request is left of the hosts shown: nothing more to delete.
      expect(shownHosts(), ['ws.other.org']);
      expect(deleteButton(tester).onPressed, isNull);
      await _unmount(tester);
    });

    testWidgets('the delete button with a filter deletes the hosts it leaves', (tester) async {
      capture.debugSetFlows(sample());
      capture.hostFilter.protocols.add('HTTP/2');
      await openHosts(tester);
      expect(shownHosts(), ['api.example.com']);
      await tester.tap(find.byKey(const ValueKey('hosts-delete')));
      await settle(tester);
      expect(find.text(t.deleteHostsText(1, 2, 0)), findsOneWidget);
      await tester.tap(find.text(t.delete));
      await settle(tester);
      expect(deleted.single..sort(), [1, 2]);
      expect([for (final f in capture.all) f.id.toInt()], [3, 4, 5]);
      await _unmount(tester);
    });

    testWidgets('the delete button without a search, chip or filter clears everything after a question', (tester) async {
      capture.debugSetFlows(sample());
      await openHosts(tester);
      await tester.tap(find.byKey(const ValueKey('hosts-delete')));
      await settle(tester);
      expect(find.text(t.clearAllTitle), findsOneWidget);
      expect(find.text(t.deleteHostsText(3, 4, 1)), findsOneWidget);
      await tester.tap(find.text(t.clear));
      await settle(tester);
      expect(cleared, 1);
      expect(deleted, isEmpty);
      expect([for (final f in capture.all) f.id.toInt()], [5]);
      await _unmount(tester);
    });

    testWidgets('the delete button takes the requests it counted, not ones arriving while it asks', (tester) async {
      capture.debugSetFlows(sample());
      await openHosts(tester);
      await _search(tester, 'other');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('hosts-delete')));
      await settle(tester);
      expect(find.text(t.deleteHostsText(1, 1, 1)), findsOneWidget);
      // A new request to a host shown comes in while the question is open.
      const other = AppInfo(uid: 10200, package: 'com.example.other', label: 'Other');
      capture.debugSetFlows([...sample(), _flow(7, host: 'cdn.other.org', path: '/b.png', app: other)]);
      await tester.pump();
      await tester.tap(find.text(t.delete));
      await settle(tester);
      expect(deleted, [
        [4],
      ]);
      expect([for (final f in capture.all) f.id.toInt()], [1, 2, 3, 5, 7]);
      await _unmount(tester);
    });

    testWidgets('the delete button leaves the requests of an app whose Undo is still offered', (tester) async {
      capture.debugSetFlows([...sample(), _flow(6, path: '/v1/other', app: other)]);
      // The shop was taken out of the capture list; its snack bar still offers Undo.
      final token = capture.hideAppFlows('com.example.shop');
      await openHosts(tester);
      // With a search: only the other app's request on the host goes.
      await _search(tester, 'api');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('hosts-delete')));
      await settle(tester);
      expect(find.text(t.deleteHostsText(1, 1, 0)), findsOneWidget);
      await tester.tap(find.text(t.delete));
      await settle(tester);
      expect(deleted, [
        [6],
      ]);
      // Without anything narrowing: no core Clear, only what is shown goes.
      await _search(tester, '');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('hosts-delete')));
      await settle(tester);
      expect(find.text(t.clearAllTitle), findsOneWidget);
      expect(find.text(t.deleteHostsText(1, 1, 1)), findsOneWidget);
      await tester.tap(find.text(t.clear));
      await settle(tester);
      expect(cleared, 0);
      expect(deleted.last, [4]);
      // Undo still brings the shop's requests back.
      capture.restoreAppFlows('com.example.shop');
      expect([for (final f in capture.sessionFlows) f.id.toInt()], [1, 2, 3, 5]);
      await capture.deleteAppFlows('com.example.shop', token);
      expect(deleted, hasLength(2));
      await _unmount(tester);
    });

    testWidgets('the search opens from the header, as on the traffic, and closing it shows every host again', (tester) async {
      capture.debugSetFlows(sample());
      await openHosts(tester);
      final all = shownHosts();
      expect(find.byType(TextField), findsNothing);
      await _search(tester, 'cdn');
      await tester.pump();
      expect(capture.hostQuery, 'cdn');
      expect(shownHosts().length, lessThan(all.length));
      await _unmount(tester);
      // Kept while the screen is rebuilt: the field is open with it.
      await openHosts(tester);
      expect(find.widgetWithText(TextField, 'cdn'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('search-button')));
      await tester.pump();
      expect(find.byType(TextField), findsNothing);
      expect(capture.hostQuery, isEmpty);
      expect(shownHosts(), all);
      await _unmount(tester);
    });

    testWidgets('the delete button is off while no host is shown', (tester) async {
      capture.debugSetFlows(sample());
      await openHosts(tester);
      expect(deleteButton(tester).onPressed, isNotNull);
      await _search(tester, 'nothing.like.this');
      await tester.pump();
      expect(shownHosts(), isEmpty);
      expect(deleteButton(tester).onPressed, isNull);
      await _unmount(tester);
      // No requests at all: off too.
      capture.debugSetFlows([]);
      capture.showAllHosts();
      await openHosts(tester);
      expect(deleteButton(tester).onPressed, isNull);
      await _unmount(tester);
    });

    testWidgets('the overview opens the hosts without a search or filter left in them', (tester) async {
      capture.settings.onlyApps = ['com.example.shop'];
      capture.debugSetFlows(sample());
      capture.hostFilter.apps.add('com.example.other');
      capture.setHostQuery('cdn');
      await _pumpHome(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('metadata-note')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('metadata-note')));
      await _slide(tester);
      expect(capture.hostQuery, isEmpty);
      expect(capture.hostFilter.active, 0);
      expect(shownHosts(), ['pinned.example.net']);
      await _unmount(tester);
    });

    testWidgets('removing an app hides its requests, Undo brings them back, and they go once the snack bar does', (tester) async {
      capture.settings.onlyApps = ['com.example.shop', 'com.example.other'];
      capture.debugSetFlows([...sample(), _flow(6, path: '/v1/kept', pinned: true)]);
      _freshApps();
      await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: const ScopeAppsScreen()));
      await tester.pumpAndSettle();
      List<int> session() => [for (final f in capture.sessionFlows) f.id.toInt()];

      await swipeAway(tester, 'app-com.example.shop');
      // Its three unpinned requests are hidden; the pinned one stays in sight.
      expect(find.text(t.appRemovedWithFlows('com.example.shop', 3)), findsOneWidget);
      expect(session(), [4, 5, 6]);
      expect(capture.sessionHostGroups.map((g) => g.host), isNot(contains('pinned.example.net')));
      expect(capture.settings.onlyApps, ['com.example.other']);

      await tester.tap(find.text(t.undo));
      await tester.pump(const Duration(seconds: 1));
      expect(capture.settings.onlyApps, ['com.example.shop', 'com.example.other']);
      expect(session(), [1, 2, 3, 4, 5, 6]);
      await tester.pump(const Duration(seconds: 6));
      expect(deleted, isEmpty);

      // Again, and this time the snack bar goes by itself: the requests are deleted.
      await swipeAway(tester, 'app-com.example.shop');
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(t.undo), findsNothing);
      expect(deleted.single..sort(), [1, 2, 3]);
      expect([for (final f in capture.all) f.id.toInt()], [4, 5, 6]);
      expect(capture.settings.onlyApps, ['com.example.other']);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('an app removed, picked again and removed again keeps its requests for the second Undo', (tester) async {
      capture.settings.onlyApps = ['com.example.shop', 'com.example.other'];
      capture.debugSetFlows(sample());
      _freshApps();
      await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: const ScopeAppsScreen()));
      await tester.pumpAndSettle();
      List<int> session() => [for (final f in capture.sessionFlows) f.id.toInt()];

      await swipeAway(tester, 'app-com.example.shop');
      expect(session(), [4, 5]);
      // Picked again while the first snack bar is still up.
      await capture.addScopeApp('com.example.shop');
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(session(), [1, 2, 3, 4, 5]);
      // Removed again: the first snack bar closes and must not delete anything.
      await swipeAway(tester, 'app-com.example.shop');
      await tester.pump(const Duration(milliseconds: 500));
      expect(deleted, isEmpty);
      expect(session(), [4, 5]);
      await tester.tap(find.text(t.undo));
      await tester.pump(const Duration(seconds: 1));
      expect(session(), [1, 2, 3, 4, 5]);
      await tester.pump(const Duration(seconds: 7));
      expect(deleted, isEmpty);
      expect(capture.all, hasLength(5));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('an app without requests is removed with the usual words', (tester) async {
      capture.settings.onlyApps = ['com.example.shop', 'com.example.idle'];
      capture.debugSetFlows(sample());
      _freshApps();
      await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: const ScopeAppsScreen()));
      await tester.pumpAndSettle();
      await swipeAway(tester, 'app-com.example.idle');
      expect(find.text(t.appRemoved('com.example.idle')), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
      expect(deleted, isEmpty);
      expect(capture.all, hasLength(5));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('stopping by removing the last app on the overview takes its requests too, with Undo', (tester) async {
      capture.running = true;
      capture.runningSince = DateTime.now();
      capture.settings.onlyApps = ['com.example.shop'];
      capture.debugSetFlows(sample());
      await _pumpHome(tester);
      await tester.drag(find.byKey(const ValueKey('app-com.example.shop')), const Offset(-600, 0));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text(t.stopCapture));
      // The snack bar slides in over a few frames.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(capture.running, isFalse);
      expect(find.text(t.appRemovedWithFlows('com.example.shop', 3)), findsOneWidget);
      expect([for (final f in capture.sessionFlows) f.id.toInt()], [4, 5]);
      await tester.tap(find.text(t.undo));
      await tester.pump(const Duration(seconds: 1));
      expect(capture.settings.onlyApps, ['com.example.shop']);
      expect(capture.sessionFlows, hasLength(5));
      await tester.pump(const Duration(seconds: 6));
      expect(deleted, isEmpty);
      await _unmount(tester);
    });

    testWidgets('removing the whole phone deletes no requests', (tester) async {
      capture.settings.captureWholePhone = true;
      capture.debugSetFlows(sample());
      _freshApps();
      await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: const ScopeAppsScreen()));
      await tester.pumpAndSettle();
      await swipeAway(tester, 'whole-phone');
      expect(capture.sessionFlows, hasLength(5));
      await tester.pump(const Duration(seconds: 7));
      expect(deleted, isEmpty);
      expect(capture.all, hasLength(5));
      await tester.pumpWidget(const SizedBox());
    });

    for (final brightness in Brightness.values) {
      for (final lang in ['uk', 'en']) {
        testWidgets('360 dp, text at 200%, $lang, ${brightness.name}: the filter sheet and the delete question do not overflow', (tester) async {
          setLanguage(lang);
          const long = AppInfo(uid: 10300, package: 'org.example.a.very.long.package.name.that.goes.on', label: 'An app with a very long name indeed');
          capture.debugSetFlows([...sample(), _flow(7, host: 'long.example.org', app: long)]);
          capture.hostFilter.status.add('2xx');
          await openHosts(tester, textScale: 2, size: const Size(360, 760), brightness: brightness);
          expect(tester.takeException(), isNull);
          await tester.tap(find.byKey(const ValueKey('hosts-filter')));
          await settle(tester);
          expect(tester.takeException(), isNull);
          await tester.tap(find.text(t.apply));
          await settle(tester);
          await tester.tap(find.byKey(const ValueKey('hosts-delete')));
          await settle(tester);
          expect(find.text(t.deleteShownHostsTitle), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(find.text(t.cancel));
          await settle(tester);
          await _unmount(tester);
        });
      }
    }
  });
}
