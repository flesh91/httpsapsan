import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter/services.dart';
import 'src/rust/api/model.dart';

import 'root.dart';

typedef CaGuide = ({bool secure, bool direct, List<String> steps});

/// Calls into the Kotlin host (VPN service, certificates, installed apps).
class Host {
  static const _ch = MethodChannel('netsieve/host');

  static void onEvents({
    required void Function() captureStopped,
    required void Function(bool) pipChanged,
    required void Function(String) pipAction,
    required void Function() desktopStopped,
    required void Function() filmStopped,
    required void Function() openDesktop,
    void Function()? openHold,
    required void Function(RootState) rootChanged,
    void Function(bool)? pipStashed,
  }) {
    if (rootBuild) _rootChanged = rootChanged;
    _ch.setMethodCallHandler((call) async {
      // A kept root grant no longer works (checked again on return to the app, or after a call
      // that needs root failed).
      if (rootBuild && call.method == 'rootChanged') rootChanged(RootState.parse(call.arguments as String?));
      if (call.method == 'captureStopped') captureStopped();
      if (call.method == 'pipChanged') pipChanged(call.arguments == true);
      if (call.method == 'pipAction') pipAction(call.arguments as String? ?? '');
      // Android 12+: the floating window swiped to the edge of the screen (true) or back.
      if (call.method == 'pipStashed') pipStashed?.call(call.arguments == true);
      if (call.method == 'desktopStopped') desktopStopped();
      if (call.method == 'filmStopped') filmStopped();
      if (call.method == 'openDesktop') openDesktop();
      if (call.method == 'openHold') openHold?.call();
    });
  }

  static void Function(RootState)? _rootChanged;

  /// A call that runs su. root_unavailable means root is not (or no longer) granted: the new
  /// state goes to [onEvents]' rootChanged before the error goes on to the caller.
  static Future<T> _root<T>(Future<T> call) async {
    try {
      return await call;
    } on PlatformException catch (e) {
      if (rootBuild && e.code == 'root_unavailable') _rootChanged?.call(RootState.parse(e.details as String?));
      rethrow;
    }
  }

  static Future<bool> pipAllowed() async => (await _ch.invokeMethod<bool>('pipAllowed')) ?? false;
  static Future<void> openPipSettings() => _ch.invokeMethod('openPipSettings');
  static Future<bool> notificationsAllowed() async => (await _ch.invokeMethod<bool>('notificationsAllowed')) ?? true;
  static Future<void> requestNotifications() => _ch.invokeMethod('requestNotifications');

  /// Shrinks the app into Android's picture-in-picture window.
  /// Tells the floating window whether the list has requests (it offers Clear only then).
  static Future<void> setPipHasFlows(bool has) => _ch.invokeMethod('setPipHasFlows', {'has': has});
  /// Tells the floating window which held request it shows ([hid], the oldest; null: none): it
  /// then offers Let through and Drop for it, answered through pipAction as `forward:<hid>` and
  /// `drop:<hid>`.
  static Future<void> setPipHeld(int? hid) => _ch.invokeMethod('setPipHeld', {'hid': hid});
  /// Held requests in a notification that pops up over other apps (HoldNotifier.kt): on while
  /// intercept is on and the setting asks for it.
  static Future<void> setHoldNotifications(bool on) => _ch.invokeMethod('setHoldNotifications', {'on': on});

  /// Whether such a notification can pop up now: allowed, and no Do Not Disturb.
  static Future<bool> holdNotificationsShown() async =>
      (await _ch.invokeMethod<bool>('holdNotificationsShown')) ?? false;

  /// The held request whose notification opened the app, read once; [edit]: with its Edit button.
  static Future<({int hid, bool edit})?> takeOpenHold() async {
    final m = await _ch.invokeMapMethod<String, Object?>('takeOpenHold');
    if (m == null) return null;
    return (hid: (m['hid'] as num).toInt(), edit: m['edit'] == true);
  }

  static Future<void> toast(String text) => _ch.invokeMethod('toast', text);
  static Future<void> toBackground() => _ch.invokeMethod('toBackground');
  static Future<bool> enterPip() async => (await _ch.invokeMethod<bool>('enterPip')) ?? false;

  static Future<String> filesDir() async => (await _ch.invokeMethod<String>('filesDir'))!;

  /// The version of this app ("1.2.0").
  static Future<String?> version() => _ch.invokeMethod<String>('version');

  static Future<int> sdkInt() async => (await _ch.invokeMethod<int>('sdkInt'))!;
  static Future<bool> prepareVpn() async => (await _ch.invokeMethod<bool>('prepareVpn')) ?? false;
  static Future<String> dnsServer() async => (await _ch.invokeMethod<String>('dnsServer')) ?? '1.1.1.1';

  /// [startVpn]'s answer when none of the chosen apps is on the phone any more: nothing started.
  static const vpnNoApps = -2;

  /// Starts the VPN and returns the detached TUN descriptor, -1 or [vpnNoApps].
  static Future<int> startVpn({List<String> allowed = const [], List<String> disallowed = const [], int mtu = 1500}) async =>
      (await _ch.invokeMethod<int>('startVpn', {'allowed': allowed, 'disallowed': disallowed, 'mtu': mtu})) ?? -1;

  static Future<void> stopVpn() => _ch.invokeMethod('stopVpn');
  static Future<bool> vpnRunning() async => (await _ch.invokeMethod<bool>('vpnRunning')) ?? false;

  /// Asks Android's question and films the screen for the steps; false when the user said no, null
  /// when there is no place for the question (the floating window).
  static Future<bool?> startFilm() => _ch.invokeMethod<bool>('startFilm');
  static Future<void> stopFilm() => _ch.invokeMethod('stopFilm');
  static Future<bool> filming() async => (await _ch.invokeMethod<bool>('filming')) ?? false;

  /// Starts the desktop mode's foreground service for server [generation] (its notification,
  /// the Wi-Fi address for the core), or points the running service at it.
  static Future<void> desktopService(int generation) => _ch.invokeMethod('desktopService', {'generation': generation});
  static Future<void> stopDesktopService() => _ch.invokeMethod('stopDesktopService');

  /// A desktop server stopped outside the app UI (from its notification, by auto-off), removed
  /// as it is read: which server and why ("user", "idle", "stopped").
  static Future<({int generation, String reason})?> takeDesktopOff() async {
    final m = await _ch.invokeMapMethod<String, Object?>('takeDesktopOff');
    if (m == null) return null;
    return (generation: (m['generation'] as num).toInt(), reason: m['reason'] as String? ?? '');
  }

  /// Whether the desktop mode's notification can show in the shade: notifications are allowed
  /// and its channel is on.
  static Future<bool> desktopNotificationShown() async =>
      (await _ch.invokeMethod<bool>('desktopNotificationShown')) ?? true;

  /// Posts the desktop mode's notification again: one posted while notifications were off never
  /// shows once they are on.
  static Future<void> repostDesktopNotification() => _ch.invokeMethod('repostDesktopNotification');

  /// The app's notification settings.
  static Future<void> openNotificationSettings() => _ch.invokeMethod('openNotificationSettings');

  /// Opens [url] in the user's browser, or in the app of that site if the phone has one; with
  /// [browser] in a browser and nowhere else. False when nothing takes it.
  static Future<bool> openUrl(String url, {bool browser = false}) async {
    try {
      await _ch.invokeMethod('openUrl', {'url': url, 'browser': browser});
      return true;
    } on PlatformException {
      return false;
    }
  }

  /// The app was opened from the desktop mode's notification and should show that screen.
  static Future<bool> takeOpenDesktop() async => (await _ch.invokeMethod<bool>('takeOpenDesktop')) ?? false;

  static Future<List<InstalledApp>>? _apps;

  /// The list last read, to show at once while a new one is on its way.
  static List<InstalledApp>? knownApps;

  /// Installed apps; cached, pass `refresh` to read again (apps come and go while this one is
  /// open). A failed reading is not kept: the next call asks again.
  static Future<List<InstalledApp>> listApps({bool refresh = false}) {
    if (!refresh && _apps != null) return _apps!;
    late final Future<List<InstalledApp>> asked;
    asked = _ch.invokeListMethod<Map>('listApps').then((raw) {
      final now = (raw ?? []).map(InstalledApp.fromMap).toList();
      if (identical(_apps, asked)) {
        // The icon of an app that was not there when asked for is asked for again.
        final before = {for (final a in knownApps ?? const <InstalledApp>[]) a.package};
        for (final a in now) {
          if (!before.contains(a.package)) _icons.remove(a.package);
        }
        knownApps = now;
      }
      return now;
    }, onError: (Object e, StackTrace st) {
      if (identical(_apps, asked)) _apps = null;
      Error.throwWithStackTrace(e, st);
    });
    return _apps = asked;
  }

  /// What each app's settings say about user certificates, see [parseForecast].
  static Future<Map<String, String>> userCaTrust(List<String> packages) async =>
      await _ch.invokeMapMethod<String, String>('userCaTrust', {'packages': packages}) ?? const {};

  static final Map<String, Future<Uint8List?>> _icons = {};
  static Future<Uint8List?> appIcon(String package) =>
      _icons.putIfAbsent(package, () => _ch.invokeMethod<Uint8List>('appIcon', {'package': package}));

  /// The name of one app, at once: the list of all of them takes seconds after a start.
  static Future<String?> appLabel(String package) => _ch.invokeMethod<String>('appLabel', {'package': package});

  static Future<({bool user, bool system, bool logsMissing})> trustState(Uint8List der) async {
    final m = await _ch.invokeMapMethod<String, bool>('trustState', {'der': der}) ?? {};
    return (user: m['user'] ?? false, system: m['system'] ?? false, logsMissing: m['logsMissing'] ?? false);
  }

  /// The private DNS provider named in the system settings; null when none is.
  static Future<String?> privateDns() => _ch.invokeMethod<String>('privateDns');

  static Future<void> openNetworkSettings() => _ch.invokeMethod<void>('openNetworkSettings');

  static Future<String> saveFile(String name, Uint8List bytes) async =>
      (await _ch.invokeMethod<String>('saveFile', {'name': name, 'bytes': bytes}))!;

  /// The version of another app; null when it is not on the phone any more.
  static Future<String?> appVersion(String package) => _ch.invokeMethod<String>('appVersion', {'package': package});

  /// The phone's model and its Android: "Samsung SM-A266B, Android 16".
  static Future<String?> phone() => _ch.invokeMethod<String>('phone');

  /// [picture] with black pixels in place of [covers], each from 0 to 1 of its sides.
  static Future<Uint8List> paintPicture(Uint8List picture, List<Rect> covers) async => (await _ch.invokeMethod<Uint8List>('paintPicture', {
    'picture': picture,
    'covers': [for (final c in covers) ...[c.left, c.top, c.right, c.bottom]],
  }))!;

  /// Where the core is to write a report called [name], then [saveReport] or [shareReport] takes it.
  static Future<String> reportFile(String name) async => (await _ch.invokeMethod<String>('reportFile', {'name': name}))!;

  /// Moves it to Downloads/HttpSapsan and says where it is.
  static Future<String> saveReport(String path) async => (await _ch.invokeMethod<String>('saveReport', {'path': path}))!;

  /// The system's "Share": the user picks the app.
  static Future<void> shareReport(String path) => _ch.invokeMethod('shareReport', {'path': path});

  /// The largest file [pickFile] reads (MainActivity.PICK_LIMIT).
  static const pickLimit = 50 * 1024 * 1024;

  /// The system file picker: the chosen file's name, type and bytes, or null when the user
  /// backs out. A file over [pickLimit] ends in a PlatformException with code "too_large".
  static Future<PickedFile?> pickFile() async {
    final m = await _ch.invokeMapMethod<String, Object?>('pickFile');
    if (m == null) return null;
    final mime = m['mime'] as String?;
    return PickedFile(
      name: m['name'] as String? ?? 'file',
      mime: mime == null || mime.trim().isEmpty ? null : mime,
      bytes: m['bytes'] as Uint8List? ?? Uint8List(0),
    );
  }

  /// The largest mock body file [copyPickedFile] copies (MainActivity.MOCK_FILE_LIMIT).
  static const mockFileLimit = 100 * 1024 * 1024;

  /// The system file picker for a mock rule's body: the file is copied as a stream into
  /// `filesDir/mocks`, not read into memory. Null when the user backs out; otherwise `name`,
  /// `mime`, `path`, `size` and `id`, to hand to `mockAdoptFile(path: ...)`. Errors come as a
  /// PlatformException with code "too_large" (over [mockFileLimit]), "no_space" (all body files
  /// over 1 GB) or "failed".
  static Future<Map<String, Object?>?> copyPickedFile() => _ch.invokeMapMethod<String, Object?>('copyPickedFile');

  /// How to install the CA by hand on this phone: whether it has a screen lock, whether the system
  /// installer takes the certificate directly, and what to press in Settings, by the names there.
  static Future<CaGuide> caGuide() async {
    final m = await _ch.invokeMapMethod<String, Object?>('caGuide') ?? const {};
    return (
      secure: m['secure'] != false,
      direct: m['direct'] == true,
      steps: [for (final s in m['steps'] as List? ?? const []) '$s'],
    );
  }

  /// The certificates the user installed, in Settings.
  static Future<void> openUserCertificates() => _ch.invokeMethod('openUserCertificates');

  static Future<void> openCertInstaller(Uint8List der, String name) =>
      _ch.invokeMethod('openCertInstaller', {'der': der, 'name': name});

  static Future<void> setLanguage(String code) => _ch.invokeMethod('setLanguage', {'code': code});
  /// So the window before the first frame is in the theme picked, not in the phone's.
  static Future<void> setTheme(String theme) => _ch.invokeMethod('setTheme', {'theme': theme});
  static Future<void> setFloating(bool enabled) => _ch.invokeMethod('setFloating', {'enabled': enabled});

  /// Opens [package]'s launcher screen; false if it has none.
  static Future<bool> openApp(String package) async =>
      (await _ch.invokeMethod<bool>('openApp', {'package': package})) ?? false;

  /// The root state as last known, without running su (no prompt from the root manager).
  static Future<RootState> rootState() async => RootState.parse(await _ch.invokeMethod<String>('rootState'));

  /// Runs `su -c id`: the root manager may ask the user. Only after the user asked for root.
  static Future<RootState> requestRoot() async => RootState.parse(await _ch.invokeMethod<String>('requestRoot'));

  static Future<String> installSystemCa(String pem, String hash) async =>
      (await _root<String?>(_ch.invokeMethod<String>('installSystemCa', {'pem': pem, 'hash': hash}))) ?? '';

  static Future<String> removeSystemCa(String hash) async =>
      (await _root<String?>(_ch.invokeMethod<String>('removeSystemCa', {'hash': hash}))) ?? '';

  static Future<String> buildModule(String pem, String hash) async =>
      (await _ch.invokeMethod<String>('buildModule', {'pem': pem, 'hash': hash}))!;
}

/// A file the user chose in the system picker; [mime] is what its provider says, if anything.
class PickedFile {
  const PickedFile({required this.name, this.mime, required this.bytes});
  final String name;
  final String? mime;
  final Uint8List bytes;
}

class InstalledApp {
  InstalledApp(this.package, this.label, this.uid, this.system, this.launchable, this.debuggable);

  factory InstalledApp.fromMap(Map m) => InstalledApp(
        m['package'] as String,
        m['label'] as String,
        m['uid'] as int,
        m['system'] as bool,
        m['launchable'] as bool,
        m['debuggable'] as bool,
      );

  final String package;
  final String label;
  final int uid;
  final bool system;
  final bool launchable;
  final bool debuggable;
}

