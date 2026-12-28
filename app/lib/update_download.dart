import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'updates.dart';

/// Fetches [url] into [to], telling how much of it there is and how much of that has come. Ends with
/// an error when it did not come whole, or when [stop] completes.
typedef Fetch = Future<void> Function(Uri url, File to, void Function(int got, int total) progress, Future<void> stop);

/// What stands in the way of an update.
enum UpdateProblem {
  /// It did not come: no network, no room, or not whole.
  download,

  /// Android does not install it here: it asks for a later Android, say.
  install,

  /// This app was built with another key, and Android puts no APK of one key over another's.
  otherKey,
}

/// The APK of a new version: downloads it from GitHub and hands it to Android's installer, which asks
/// the user. The file waits in the app's own folder until it is installed, so a download that ended
/// while the app was in the background, or an installation the user put off, is not lost.
class UpdateDownload extends ChangeNotifier {
  UpdateDownload({this.fetch = fetchOverHttps});

  final Fetch fetch;

  Directory? _dir;

  /// Being downloaded, or null.
  String? loading;
  int got = 0, total = 0;

  /// Downloaded whole, or null.
  String? ready;

  UpdateProblem? problem;
  Completer<void>? _stop;

  File _file(String version) => File('${_dir!.path}/HttpSapsan-$version.apk');

  /// The path of the APK that is [ready].
  String get path => _file(ready!).path;

  static final _name = RegExp(r'/HttpSapsan-(\d+(?:\.\d+)*)\.apk$');

  /// Looks at what an earlier run left in [dir] ([mine]: the version of this app). What is installed
  /// by now, or was never finished, is deleted.
  Future<void> load(String dir, String mine) async {
    final d = Directory('$dir/update');
    String? ready;
    await for (final f in await d.exists() ? d.list() : const Stream<FileSystemEntity>.empty()) {
      final version = _name.firstMatch(f.path)?[1];
      if (version != null && isNewer(version, mine) && (ready == null || isNewer(version, ready))) {
        ready = version;
      }
    }
    await _clear(d, but: ready);
    _dir = d;
    this.ready = ready;
    notifyListeners();
  }

  /// Deletes all but the APK of version [but].
  static Future<void> _clear(Directory d, {String? but}) async {
    if (!await d.exists()) return;
    await for (final f in d.list()) {
      if (but == null || _name.firstMatch(f.path)?[1] != but) await f.delete(recursive: true);
    }
  }

  /// Downloads [version]. True when it came whole; false when it did not, or was cancelled.
  Future<bool> start(String version) async {
    if (_dir == null || loading != null) return false;
    if (ready == version) return true;
    final stop = _stop = Completer<void>();
    loading = version;
    ready = problem = null;
    got = total = 0;
    notifyListeners();
    try {
      await _dir!.create(recursive: true);
      await _clear(_dir!);
      final part = File('${_dir!.path}/part');
      await fetch(apkOf(version), part, _progress, stop.future);
      if (stop.isCompleted) throw const HttpException('cancelled');
      await part.rename(_file(version).path);
      ready = version;
    } catch (e) {
      debugPrint('update: $e');
      if (!stop.isCompleted) problem = UpdateProblem.download;
      // A part of it is of no use, and may have taken the last of the room.
      await _clear(_dir!).catchError((Object e) => debugPrint('update: $e'));
    }
    loading = _stop = null;
    notifyListeners();
    return ready != null;
  }

  /// A hundred times over the whole file, not with every piece of it.
  void _progress(int now, int all) {
    final step = all > 0 ? all ~/ 100 : 1 << 18;
    final told = now - got >= step || now == all || all != total;
    if (!told) return;
    got = now;
    total = all;
    notifyListeners();
  }

  void cancel() {
    if (!(_stop?.isCompleted ?? true)) _stop!.complete();
  }

  void failed(UpdateProblem why) {
    problem = why;
    notifyListeners();
  }

  /// What was found in the APK. It is of no use here then, and is deleted.
  Future<void> refused(String why) async {
    ready = null;
    await _clear(_dir!).catchError((Object e) => debugPrint('update: $e'));
    failed(why == 'other_key' ? UpdateProblem.otherKey : UpdateProblem.install);
  }

}

/// Over the network, with nothing about the phone (see [askOverHttps]).
Future<void> fetchOverHttps(Uri url, File to, void Function(int got, int total) progress, Future<void> stop) async {
  final client = HttpClient()
    ..userAgent = 'HttpSapsan'
    ..connectionTimeout = const Duration(seconds: 15);
  // Closing the client does not end a connection that is still being made, so this ends the wait.
  final stopped = stop.then<Never>((_) {
    client.close(force: true);
    throw const HttpException('cancelled');
  })..ignore();
  IOSink? out;
  try {
    final request = await Future.any([client.getUrl(url), stopped]);
    final response = await Future.any([request.close().timeout(const Duration(seconds: 30)), stopped]);
    if (response.statusCode != 200) throw HttpException('${response.statusCode}', uri: url);
    final total = response.contentLength;
    var got = 0;
    final sink = out = to.openWrite();
    // A pause this long is a lost connection, not a slow one.
    await sink.addStream(response.timeout(const Duration(seconds: 30)).map((piece) {
      got += piece.length;
      progress(got, total);
      return piece;
    }));
    await sink.flush();
    if (got == 0 || (total >= 0 && got != total)) throw HttpException('$got of $total', uri: url);
  } finally {
    client.close(force: true);
    await out?.close().catchError((_) {});
  }
}
