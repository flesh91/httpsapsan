import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show Int64List;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/dashboard.dart';
import 'package:netsieve/screens/flow_detail.dart';
import 'package:netsieve/screens/steps.dart';
import 'package:netsieve/screens/steps_report.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/steps.dart';
import 'package:netsieve/theme.dart';

/// Steps: the switch and Android's question, the card on the overview, the list and the pictures.
/// The core and the host are fakes.

class _Core implements RustLibApi {
  List<StepInfo> steps = const [];
  final asked = <(int, bool)>[];

  @override
  Future<List<StepInfo>> crateApiStepsList() async => steps;

  @override
  Future<Uint8List?> crateApiStepPicture({required int step, required bool after}) async {
    asked.add((step, after));
    // A picture of one pixel.
    return base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
  }

  /// Its request, for the screen of one.
  FlowDetail? flow;
  final deleted = <List<int>>[];
  final reports = <(ReportRequest, String)>[];

  @override
  Future<FlowDetail?> crateApiGetFlow({required int id}) async => flow;

  @override
  Future<BodyView?> crateApiGetBody({required int id, required bool response, required bool decode}) async => null;

  @override
  Future<void> crateApiStepsDelete({required Int64List ids}) async => deleted.add([for (final id in ids) id.toInt()]);

  @override
  Future<void> crateApiStepsReport({required ReportRequest report, required String path}) async => reports.add((report, path));

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

final _core = _Core();

/// What the host was asked, and what it answers.
final _calls = <String>[];
bool? _allowed = true;
final _covers = <List<Object?>>[];
int _sdk = 36;
int _vpn = 5;

const _taken = StepPicture(state: PictureState.taken, width: 576, height: 1280);
StepPicture _none(PictureState state) => StepPicture(state: state, width: 0, height: 0);

StepInfo _step(int id, List<int> flows, {List<int> background = const [], StepPicture before = _taken, StepPicture after = _taken}) => StepInfo(
  id: id,
  startedMs: DateTime(2026, 12, 29, 9, 47, id).millisecondsSinceEpoch,
  flows: Int64List.fromList(flows),
  background: Int64List.fromList(background),
  before: before,
  after: after,
);

FlowSummary _flow(int id, String path) => FlowSummary(
  id: id,
  startedMs: 1000 + id,
  protocol: 'HTTP/2',
  scheme: 'https',
  method: 'GET',
  host: 'api.example.com',
  port: 443,
  path: path,
  status: 200,
  requestSize: 0,
  responseSize: 10,
  durationMs: 5,
  state: 'done',
  app: const AppInfo(uid: 10001, package: 'com.example.shop', label: 'Shop'),
  pinned: false,
);

Widget _app(Widget home, [Brightness look = Brightness.dark]) => MaterialApp(theme: appTheme(look), home: home);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _core);

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('netsieve/host'), (call) async {
      _calls.add(call.method);
      return switch (call.method) {
        'sdkInt' => _sdk,
        'startFilm' => _allowed,
        'prepareVpn' => true,
        'startVpn' => _vpn,
        'dnsServer' => '1.1.1.1',
        'listApps' => <Object>[],
        'version' => '1.5.0',
        'appVersion' => '3.2',
        'phone' => 'Samsung SM-A266B, Android 16',
        'reportFile' => '/cache/report/${(call.arguments as Map)['name']}',
        'saveReport' => 'Download/HttpSapsan/steps.html',
        'paintPicture' => () {
          _covers.add((call.arguments as Map)['covers'] as List<Object?>);
          return (call.arguments as Map)['picture'];
        }(),
        _ => null,
      };
    });
    _calls.clear();
    _covers.clear();
    _core.asked.clear();
    _core.deleted.clear();
    _core.reports.clear();
    _core.flow = null;
    _allowed = true;
    _sdk = 36;
    _vpn = 5;
    setLanguage('en');
    // Settings are not written.
    capture.debugSaveSettings = () async {};
    imageCache.clear();
  });

  tearDown(() async {
    await steps.want(false, capturing: false);
    steps.debugSet(const []);
    capture.running = false;
    capture.settings = AppSettings();
    capture.debugSetFlows(const []);
  });

  Widget row() => _app(Scaffold(body: ListenableBuilder(listenable: capture, builder: (_, _) => const FilmCardRow())));
  final toggle = find.byKey(const ValueKey('film-card-switch'));
  bool on(WidgetTester tester) => tester.widget<Switch>(toggle).value;

  testWidgets('the first time it is said what the pictures are for; Android is asked with Start, not before', (tester) async {
    await tester.pumpWidget(row());
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text(t.filmText), findsOneWidget);
    expect(find.text(t.filmOneApp), findsOneWidget);
    // Closed without a yes: still off, and said again the next time.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(on(tester), isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('film-continue')));
    await tester.pumpAndSettle();
    expect(on(tester), isTrue);
    expect(_calls, isNot(contains('startFilm')));
    await steps.captureStarted();
    expect(_calls.where((c) => c == 'startFilm'), hasLength(1));
    // Not twice.
    await steps.captureStarted();
    expect(_calls.where((c) => c == 'startFilm'), hasLength(1));
    // Stop ends it; the switch stays for the next Start, and nothing is explained again.
    await steps.captureStopped();
    await tester.pump();
    expect(_calls.last, 'stopFilm');
    expect(on(tester), isTrue);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text(t.filmText), findsNothing);
    expect(on(tester), isTrue);
  });

  testWidgets('before Android 14 the whole screen is filmed, and that is said', (tester) async {
    _sdk = 33;
    await tester.pumpWidget(row());
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text(t.filmWhole), findsOneWidget);
    expect(find.text(t.filmOneApp), findsNothing);
  });

  testWidgets('a no to Android turns the switch off; a filming that ends by itself is told of', (tester) async {
    capture.running = true;
    capture.settings.filmExplained = true;
    _allowed = false;
    await tester.pumpWidget(row());
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(_calls, contains('startFilm'));
    expect(on(tester), isFalse);
    expect(find.text(t.filmEnded), findsNothing);
    _allowed = true;
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(on(tester), isTrue);
    steps.filmStopped();
    await tester.pump();
    expect(on(tester), isFalse);
    expect(find.text(t.filmEnded), findsOneWidget);
    // Turned on again Android asks again.
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(_calls.where((c) => c == 'startFilm'), hasLength(3));
    expect(find.text(t.filmEnded), findsNothing);
  });

  test('a new app list goes on with the filming; with no capture left it ends', () async {
    capture.debugStopCore = () async {};
    addTearDown(() => capture.debugStopCore = null);
    int times(String call) => _calls.where((c) => c == call).length;
    capture.settings.onlyApps = ['com.example.shop'];
    await steps.want(true, capturing: false);
    await capture.start();
    await pumpEventQueue();
    expect(steps.filming, isTrue);
    capture.settings.onlyApps = ['com.example.shop', 'com.example.bank'];
    await capture.restartIfRunning();
    await pumpEventQueue();
    expect((times('startVpn'), times('startFilm'), times('stopFilm')), (2, 1, 0));
    expect(steps.filming, isTrue);
    // The capture does not come back.
    _vpn = -1;
    capture.settings.onlyApps = ['com.example.bank'];
    await capture.restartIfRunning();
    await pumpEventQueue();
    expect((capture.running, steps.filming, times('stopFilm')), (false, false, 1));
  });

  testWidgets('the card on the overview comes with the first step and opens the one that is tapped', (tester) async {
    capture.debugSetFlows([for (var i = 1; i <= 9; i++) _flow(i, '/items/$i')]);
    await tester.pumpWidget(_app(DashboardTab(onOpenTraffic: () {}, onOpenHosts: (_) {})));
    await tester.pump();
    expect(find.byKey(const ValueKey('steps-card')), findsNothing);
    _core.steps = [for (var i = 1; i <= 9; i++) _step(i, [i])];
    await steps.refresh(1);
    await tester.pump();
    expect(find.byKey(const ValueKey('steps-card')), findsOneWidget);
    // The newest first.
    final pictures = find.byType(StepPictureBox);
    expect(tester.widget<StepPictureBox>(pictures.first).step.id, 9);
    await tester.tap(pictures.at(2));
    await tester.pumpAndSettle();
    // Step 7 is at the top, the newer ones over it.
    expect(tester.getTopLeft(find.text(t.stepN(7))).dy, lessThan(140));
    expect(find.text(t.stepN(9)), findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(find.text(t.stepN(9)), findsOneWidget);
  });

  testWidgets('a step has its pictures, its requests and why a picture is missing', (tester) async {
    capture.debugSetFlows([for (var i = 1; i <= 9; i++) _flow(i, '/items/$i')]);
    steps.debugSet([
      _step(1, [1, 2, 3, 4, 5, 6], background: [7, 8], after: _none(PictureState.protected)),
      // Its request left the list meanwhile.
      _step(2, [9, 99], before: _none(PictureState.hidden), after: _none(PictureState.awaited)),
    ]);
    tester.view.physicalSize = const Size(1080, 3400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const StepsScreen()));
    await tester.pump();
    expect(find.text(t.pictureProtected), findsOneWidget);
    expect(find.text(t.pictureHidden), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(t.stepRequestsN(6)), findsOneWidget);
    expect(find.text(t.stepRequestsN(1)), findsOneWidget);
    // Four of them, the rest and the background on a tap.
    expect(find.text('/items/4'), findsOneWidget);
    expect(find.text('/items/5'), findsNothing);
    await tester.tap(find.text(t.stepMoreN(4)));
    await tester.pump();
    for (var i = 1; i <= 8; i++) {
      expect(find.text('/items/$i'), findsOneWidget);
    }
    await tester.tap(find.text('/items/3'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<FlowDetailScreen>(find.byType(FlowDetailScreen)).id, 3);
  });

  testWidgets('the pictures open over the whole screen, only those there are', (tester) async {
    capture.debugSetFlows([_flow(1, '/a')]);
    steps.debugSet([_step(1, [1])]);
    await tester.pumpWidget(_app(const StepsScreen(), Brightness.light));
    await tester.pump();
    expect(_core.asked, unorderedEquals([(1, false), (1, true)]));
    await tester.tap(find.byType(StepPictureBox).last);
    await tester.pumpAndSettle();
    expect(find.text('${t.stepN(1)} · ${t.stepAfter}'), findsOneWidget);
    // The clock is seen on the black.
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    await tester.drag(find.byType(PageView), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.text('${t.stepN(1)} · ${t.stepBefore}'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    // One that is not there does not open.
    steps.debugSet([_step(2, [1], after: _none(PictureState.stopped))]);
    await tester.pump();
    await tester.tap(find.byType(StepPictureBox).last);
    await tester.pumpAndSettle();
    expect(find.byType(StepPicturesScreen), findsNothing);
  });

  testWidgets('without steps it says how to get some', (tester) async {
    await tester.pumpWidget(_app(const StepsScreen()));
    expect(find.text(t.stepsEmptyTitle), findsOneWidget);
    expect(find.text(t.stepsEmptyText), findsOneWidget);
  });

  test('resumed from the floating window the capture goes on without the pictures, and that is said', () async {
    capture.settings.filmExplained = true;
    _allowed = null;
    await steps.want(true, capturing: true);
    expect((steps.wanted, steps.filming, steps.ended), (false, false, true));
  });

  testWidgets('a request shows the screen of its moment and leads to its step', (tester) async {
    capture.debugSetFlows([_flow(1, '/a'), _flow(2, '/b'), _flow(3, '/c')]);
    steps.debugSet([_step(1, [1]), _step(2, [2], background: [3])]);
    FlowDetail detail(int id) => FlowDetail(
      summary: _flow(id, '/a'),
      url: 'https://api.example.com/a',
      httpVersion: 'HTTP/2',
      clientAddr: '10.0.0.2:40000',
      serverAddr: '93.184.216.34:443',
      requestHeaders: const [],
      responseHeaders: const [],
      wsMessages: const [],
      requestBodyTruncated: false,
      responseBodyTruncated: false,
    );
    Future<void> open(int id) async {
      _core.flow = detail(id);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(FlowDetailScreen(key: ValueKey(id), id: id)));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text(t.request));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    // One of the background too.
    await open(3);
    expect(find.text(t.stepOnScreen), findsOneWidget);
    expect(find.byType(StepPictureBox), findsNWidgets(2));
    await tester.tap(find.text(t.stepN(2)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<StepsScreen>(find.byType(StepsScreen)).first, 2);
    await open(9);
    expect(find.text(t.stepOnScreen), findsNothing);
  });

  testWidgets('a swipe deletes a step once its Undo is over', (tester) async {
    capture.debugSetFlows([_flow(1, '/a'), _flow(2, '/b')]);
    steps.debugSet([_step(1, [1]), _step(2, [2])]);
    await tester.pumpWidget(_app(const StepsScreen()));
    await tester.pump();
    Future<void> swipe(String path) async {
      await tester.drag(find.text(path), const Offset(-600, 0));
      await tester.pumpAndSettle();
    }

    await swipe('/b');
    expect(find.text('/b'), findsNothing);
    expect(steps.list.map((s) => s.id), [1]);
    await tester.tap(find.text(t.undo));
    await tester.pumpAndSettle();
    expect(find.text('/b'), findsOneWidget);
    expect(_core.deleted, isEmpty);
    await swipe('/b');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(_core.deleted, [[2]]);
    // The core says so later: it does not come back meanwhile.
    _core.steps = [_step(1, [1]), _step(2, [2])];
    await steps.refresh(100);
    expect(steps.list.map((s) => s.id), [1]);
    _core.steps = [_step(1, [1])];
    await steps.refresh(101);
    expect(steps.list.map((s) => s.id), [1]);
  });

  testWidgets('steps are picked, deleted together after a question, or go into a report', (tester) async {
    capture.debugSetFlows([for (var i = 1; i <= 3; i++) _flow(i, '/items/$i')]);
    steps.debugSet([for (var i = 1; i <= 3; i++) _step(i, [i])]);
    tester.view.physicalSize = const Size(1080, 3400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const StepsScreen()));
    await tester.pump();
    await tester.longPress(find.text('/items/3'));
    await tester.pump();
    expect(find.text(t.stepsSelectedN(1)), findsOneWidget);
    // A tap picks now, it opens nothing.
    await tester.tapAt(tester.getCenter(find.byType(StepPictureBox).at(2)));
    await tester.pumpAndSettle();
    expect(find.text(t.stepsSelectedN(2)), findsOneWidget);
    expect(find.byType(StepPicturesScreen), findsNothing);
    await tester.tapAt(tester.getCenter(find.text('/items/3')));
    await tester.pump();
    expect(find.text(t.stepsSelectedN(1)), findsOneWidget);
    await tester.tap(find.byTooltip(t.report));
    await tester.pumpAndSettle();
    expect(tester.widget<StepsReportScreen>(find.byType(StepsReportScreen)).ids, {2});
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(t.stepsSelectAll));
    await tester.pump();
    await tester.tap(find.byTooltip(t.delete));
    await tester.pumpAndSettle();
    expect(find.text(t.stepsDeleteTitle(3)), findsOneWidget);
    await tester.tap(find.text(t.cancel));
    await tester.pumpAndSettle();
    expect(_core.deleted, isEmpty);
    await tester.tap(find.byTooltip(t.delete));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.delete));
    await tester.pumpAndSettle();
    expect(_core.deleted, [[1, 2, 3]]);
    expect(find.text(t.stepsEmptyTitle), findsOneWidget);
    // Nothing to pick or to report any more.
    expect(find.byTooltip(t.report), findsNothing);
  });

  testWidgets('Back ends the picking first', (tester) async {
    capture.debugSetFlows([_flow(1, '/a')]);
    steps.debugSet([_step(1, [1])]);
    await tester.pumpWidget(_app(const StepsScreen()));
    await tester.pump();
    await tester.tap(find.byTooltip(t.choose));
    await tester.pump();
    expect(find.text(t.stepsSelectedN(0)), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text(t.steps), findsOneWidget);
  });

  testWidgets('a report has the pictures as they were left: painted over, taken out, with what is asked for', (tester) async {
    capture.debugSetFlows([_flow(1, '/a'), _flow(2, '/b')]);
    steps.debugSet([_step(1, [1], before: _none(PictureState.protected)), _step(2, [2], background: [1])]);
    tester.view.physicalSize = const Size(1080, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const StepsReportScreen(ids: {1, 2}), Brightness.light));
    await tester.pump();
    expect(find.text(t.pictureProtected), findsOneWidget);
    expect(find.text(t.reportHideOn), findsOneWidget);
    // The first is painted over: from a tenth of the picture to its half.
    await tester.tap(find.byTooltip(t.reportPaint).first);
    await tester.pumpAndSettle();
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    final picture = tester.getRect(find.descendant(of: find.byKey(const ValueKey('paint')), matching: find.byType(Image)));
    Offset at(double x, double y) => picture.topLeft + Offset(picture.width * x, picture.height * y);
    Future<void> draw(Offset from, Offset to) async {
      final finger = await tester.startGesture(from);
      await finger.moveTo(to);
      await finger.up();
      await tester.pump();
    }

    await draw(at(0.1, 0.1), at(0.5, 0.5));
    // Past the edge it ends at the edge; one too many is taken back; a touch is none.
    await draw(at(0.9, 0.9), at(1.5, 1.5));
    await draw(at(0.2, 0.6), at(0.4, 0.7));
    await tester.tap(find.byTooltip(t.undo));
    await tester.tapAt(at(0.5, 0.5));
    await tester.pump();
    // Two fingers zoom.
    final a = await tester.startGesture(at(0.4, 0.4), pointer: 21), b = await tester.startGesture(at(0.6, 0.6), pointer: 22);
    await a.moveTo(at(0.35, 0.35));
    await b.moveTo(at(0.65, 0.65));
    await a.up();
    await b.up();
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_covers, hasLength(1));
    for (final (i, want) in [0.1, 0.1, 0.5, 0.5, 0.9, 0.9, 1.0, 1.0].indexed) {
      expect(_covers.single[i], closeTo(want, 0.01));
    }
    // The next is taken out, the last too and put back.
    await tester.tap(find.byTooltip(t.reportTakeOut).at(1));
    await tester.pump();
    await tester.tap(find.byTooltip(t.reportTakeOut).at(1));
    await tester.pump();
    expect(find.text(t.reportTakenOut), findsNWidgets(2));
    await tester.tap(find.byTooltip(t.reportPutBack).last);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('report-save')));
    await tester.pumpAndSettle();
    expect(find.text(t.savedTo('Download/HttpSapsan/steps.html')), findsOneWidget);
    final (report, path) = _core.reports.single;
    expect(path, matches(RegExp(r'^/cache/report/httpsapsan-steps-[-0-9T]+\.html$')));
    expect(report.title, 'Shop');
    expect(report.about.take(3), ['Shop 3.2 · com.example.shop', 'Samsung SM-A266B, Android 16', 'HttpSapsan 1.5.0']);
    expect(report.about.last, startsWith('2026-12-29, UTC'));
    expect((report.showSecrets, report.bodies), (false, true));
    expect(report.notes, [t.reportNoteHidden, t.reportNoteTime]);
    expect(report.words.cut, contains('{size}'));
    expect(report.words.messages, 'Messages');
    final [one, two] = report.steps;
    expect((one.title, one.time, two.title, two.background), (t.stepN(1), '09:47:01', t.stepN(2), t.stepBackgroundN(1)));
    expect((one.before.instead, one.before.painted), (t.pictureProtected, null));
    expect((one.after.instead, one.after.painted != null), (null, true));
    expect((two.before.instead, two.before.painted), (t.reportTakenOut, null));
    expect((two.after.instead, two.after.painted), (null, null));
    // Shared instead, with the tokens and without the bodies: said so.
    await tester.tap(find.byKey(const ValueKey('report-hide')));
    await tester.tap(find.byKey(const ValueKey('report-bodies')));
    await tester.pump();
    expect(find.text(t.reportHideOff), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('report-share')));
    await tester.pumpAndSettle();
    expect(_calls.last, 'shareReport');
    final again = _core.reports.last.$1;
    expect((again.showSecrets, again.bodies), (true, false));
    expect(again.notes, [t.reportNoteTime]);
  });

  testWidgets('a picture nobody looked at is not in the report', (tester) async {
    capture.debugSetFlows([_flow(1, '/a')]);
    steps.debugSet([_step(1, [1], after: _none(PictureState.awaited))]);
    tester.view.physicalSize = const Size(1080, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const StepsReportScreen(ids: {1})));
    await tester.pump();
    // It comes as the button is pressed.
    steps.debugSet([_step(1, [1])]);
    await tester.tap(find.byKey(const ValueKey('report-save')));
    await tester.pump(const Duration(seconds: 1));
    final step = _core.reports.single.$1.steps.single;
    expect((step.before.instead, step.after.instead), (null, t.reportTakenOut));
  });
}
