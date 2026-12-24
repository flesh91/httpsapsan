import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/host.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/src/rust/frb_generated.dart';

class _Core implements RustLibApi {
  int started = 0;
  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName == #crateApiStartCapture) started++;
    return i.memberName == #crateApiNoteCaTrust ? Future<bool>.value(false) : Future<void>.value();
  }
}

/// Start when the VPN could not be made: capture does not begin, and the reason is said.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final core = _Core();
  RustLib.initMock(api: core);

  for (final (fd, text) in [(Host.vpnNoApps, 'vpnNoApps'), (-1, 'vpnFailed')]) {
    test('$text says why', () async {
      setLanguage('en');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('netsieve/host'),
        (call) async => switch (call.method) {
          'prepareVpn' => true,
          'startVpn' => fd,
          'trustState' => {'user': false, 'system': false},
          _ => null,
        },
      );
      capture.settings = AppSettings(onlyApps: ['com.example.gone']);
      capture.debugSaveSettings = () async {};
      addTearDown(() => capture.debugSaveSettings = null);
      await capture.start();
      expect(capture.running, isFalse);
      expect(core.started, 0);
      expect(capture.lastError, fd == Host.vpnNoApps ? t.vpnNoApps : t.vpnFailed);
    });
  }
}
