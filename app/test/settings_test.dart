import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/src/rust/frb_generated.dart';

/// The settings file survives a change made while the app still starts, and a kill mid-write.

class _Core implements RustLibApi {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _Core());
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('netsieve/host'),
    (call) async => null,
  );

  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('netsieve-settings');
    File('${dir.path}/settings.json').writeAsStringSync(jsonEncode(
      (AppSettings()
            ..onlyApps = ['com.bank.app']
            ..keepHistory = false)
          .toJson(),
    ));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Map<String, dynamic> saved() => jsonDecode(File('${dir.path}/settings.json').readAsStringSync()) as Map<String, dynamic>;

  test('a change made before the settings are read keeps the saved ones', () async {
    final c = CaptureController();
    // What the first run check does when it wins the race with init().
    final early = c.updateSettings((s) => s.firstRunDone = true);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(saved()['firstRunDone'], isFalse, reason: 'nothing is written yet');
    await c.loadSettings(dir.path);
    await early;
    expect(saved()['firstRunDone'], isTrue);
    expect(saved()['onlyApps'], ['com.bank.app']);
    expect(saved()['keepHistory'], isFalse);
  });

  test('changes made at once are all written, and no temporary file is left', () async {
    final c = CaptureController();
    await c.loadSettings(dir.path);
    await Future.wait([
      for (var i = 0; i < 20; i++) c.updateSettings((s) => s.addApp('com.app$i')),
    ]);
    expect((saved()['onlyApps'] as List).length, 21);
    expect(dir.listSync().map((e) => e.path.split('/').last), ['settings.json']);
  });
}
