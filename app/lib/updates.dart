import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'root.dart';

/// The page of the latest version: GitHub answers with where that release is, and its tag is the
/// version.
const latestRelease = 'https://github.com/flesh91/httpsapsan/releases/latest';

/// Small files, one for each day and month and one for new installs. GitHub counts how often a
/// file was downloaded, and that number is all anyone learns from them.
const counterFiles = 'https://github.com/flesh91/httpsapsan-counters/releases/download';

/// The APK of [version]: every release has it under this name.
Uri apkOf(String version) =>
    Uri.parse('https://github.com/flesh91/httpsapsan/releases/download/v$version/HttpSapsan-$version-arm64.apk');

/// What GitHub knows of the release of [version], the size of its APK too. Asking the address of the
/// APK itself for it would count as a download.
Uri aboutOf(String version) => Uri.parse('https://api.github.com/repos/flesh91/httpsapsan/releases/tags/v$version');

/// What there is to read about [version].
String notesOf(String version) => 'https://github.com/flesh91/httpsapsan/releases/tag/v$version';

/// What came back: the status, where it sends, the server's clock, and the size of the APK.
typedef Answer = ({int status, String? location, DateTime? date, int? size});

/// What of an address is wanted: where it sends, the size of the APK it tells of, or its file.
enum Want { address, size, file }

typedef Ask = Future<Answer> Function(Uri url, Want want);

/// Asks GitHub for the latest version once an hour, if the user agreed to it, and lets the phones
/// be counted without telling them apart. The phone itself remembers whether it was counted today,
/// this month, and at all; only when it was not does it take the file of that day, of that month,
/// or of the installs. So a file's downloads are the number of phones, however often each one asks,
/// and no request says which phone it came from.
class UpdateChecker extends ChangeNotifier {
  UpdateChecker({
    this.ask = askOverHttps,
    DateTime Function()? now,
    this.counts = !kDebugMode,
    this.apk = apkUpdates,
    this.least = const Duration(milliseconds: 900),
  }) : _now = now ?? DateTime.now;

  final Ask ask;
  final DateTime Function() _now;

  /// Off in debug builds: a developer's phone is not a user.
  final bool counts;

  /// Whether the APK on GitHub is the one to update this app with.
  final bool apk;

  /// How long a check the user asked for is seen, at the least. GitHub answers in no time, and mostly
  /// that nothing is new: without this the screen looks as if the button did nothing.
  final Duration least;

  static const every = Duration(hours: 1);

  /// After a try that failed (no network): sooner than [every], but not at once.
  static const again = Duration(minutes: 10);

  /// The version of this app; null until [load].
  String? version;

  /// The user agreed to checks by themselves, and to be counted. Read before every request, so
  /// turning it off stops a check on its way.
  bool allowed = false;

  String? _latest;
  String? _closed;
  DateTime? _checked;
  DateTime? _tried;
  String? _day;
  String? _month;
  bool _counted = false;
  int? _size;
  File? _file;
  Future<bool>? _running;

  /// The version to update to, or null.
  String? get available {
    final latest = _latest, mine = version;
    return latest != null && mine != null && isNewer(latest, mine) ? latest : null;
  }

  /// What GitHub said is more than an hour old, or it said nothing yet.
  bool get stale => _latest == null || _passed(_checked, every);

  /// GitHub said within the last hour that there is none.
  bool get upToDate => available == null && !stale;

  /// Whether the overview speaks of [available]: until the user closes that, for that version, and
  /// not to one who wants no checks.
  bool get announced => allowed && available != null && available != _closed;

  /// The size of the APK of [available] in bytes, when it is known.
  int? get size => available == null ? null : _size;

  /// When GitHub last said which version is the latest.
  DateTime? get checked => _checked;

  /// The user pressed the button, and the answer is not there yet.
  bool asking = false;

  /// The user pressed the button, and there was no answer.
  bool silent = false;

  /// Ends when the check the user asked for was seen long enough.
  Future<void>? _seen;

  /// Reads what an earlier run left in [dir].
  Future<void> load(String dir, String version) async {
    _file = File('$dir/updates.json');
    try {
      final j = jsonDecode(await _file!.readAsString()) as Map<String, dynamic>;
      _latest = _text(j['latest']);
      _closed = _text(j['closed']);
      _checked = DateTime.tryParse(_text(j['checked']) ?? '');
      _day = _text(j['day']);
      _month = _text(j['month']);
      _counted = j['counted'] == true;
      _size = j['size'] is int ? j['size'] as int : null;
    } catch (_) {
      // None yet, or damaged: asked anew.
    }
    this.version = version;
    notifyListeners();
  }

  static String? _text(Object? v) => v is String ? v : null;

  /// One write after another: closing the news can fall into a check, and both write the same file.
  Future<void> _writes = Future.value();
  Future<void> _write() => _writes = _writes.catchError((_) {}).then((_) => _save());

  Future<void> _save() async {
    final file = _file;
    if (file == null) return;
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      jsonEncode({
        'latest': _latest,
        'closed': _closed,
        'checked': _checked?.toUtc().toIso8601String(),
        'day': _day,
        'month': _month,
        'counted': _counted,
        'size': _size,
      }),
      flush: true,
    );
    await tmp.rename(file.path);
  }

  /// The overview is not to speak of this version any more.
  Future<void> close() async {
    _closed = available;
    notifyListeners();
    await _write();
  }

  /// A clock set back must not stop the checks until it catches up, hence the lower bound.
  bool _passed(DateTime? since, Duration time) {
    if (since == null) return true;
    final gone = _now().difference(since);
    return gone >= time || gone < Duration.zero;
  }

  /// Checks if it is time to. Never throws: no network is no news.
  Future<void> check() async {
    if (!allowed || !_passed(_checked, every) || !_passed(_tried, again)) return;
    await (_running ??= _run());
  }

  /// Checks at once, because the user pressed the button for it: also one who did not agree to
  /// checks by themselves, and who is not counted then. False when GitHub did not say.
  Future<bool> checkNow() async {
    asking = true;
    silent = false;
    final seen = _seen = Future.delayed(least);
    notifyListeners();
    // One by itself may be on its way.
    while (_running != null) {
      await _running;
    }
    final answered = await (_running = _run());
    await seen;
    asking = false;
    silent = !answered;
    notifyListeners();
    return answered;
  }

  Future<bool> _run() => _check().catchError((Object e) {
        debugPrint('updates: $e');
        return false;
      }).whenComplete(() => _running = null);

  Future<bool> _check() async {
    if (version == null) return false;
    _tried = _now();
    final answer = await ask(Uri.parse(latestRelease), Want.address);
    final latest = versionOf(answer.location);
    if (latest == null) return false;
    if (latest != _latest) _size = null;
    _latest = latest;
    _checked = _now();
    silent = false;
    if (apk && available != null) _size ??= await _sizeOf(latest);
    // The answer stands, whether there is room to keep it or not.
    await _write().catchError((Object e) => debugPrint('updates: $e'));
    // What the user waits for is there; the counting goes on behind it.
    if (asking) await _seen;
    asking = false;
    notifyListeners();
    final today = answer.date?.toUtc();
    if (counts && today != null) await _count(today).catchError((Object e) => debugPrint('updates: $e'));
    return true;
  }

  /// Once for each version. Without it the button is there all the same.
  Future<int?> _sizeOf(String version) async {
    try {
      final a = await ask(aboutOf(version), Want.size);
      return a.status == 200 && (a.size ?? 0) > 0 ? a.size : null;
    } catch (_) {
      return null;
    }
  }

  /// The day is the server's, not the phone's: a phone with a wrong clock is counted on the same
  /// day as the others.
  Future<void> _count(DateTime today) async {
    final year = '${today.year}';
    final month = '$year-${'${today.month}'.padLeft(2, '0')}';
    final day = '$month-${'${today.day}'.padLeft(2, '0')}';
    if (_day != day && await _take('$year/$day.txt')) {
      _day = day;
      await _write();
    }
    if (_month != month && await _take('$year/$month.txt')) {
      _month = month;
      await _write();
    }
    if (!_counted && await _take('$year/installs.txt')) {
      _counted = true;
      await _write();
    }
  }

  Future<bool> _take(String file) async => allowed && (await ask(Uri.parse('$counterFiles/$file'), Want.file)).status == 200;
}

/// The size of the APK in what GitHub tells of a release; null when it is not there.
int? apkSize(String about) {
  try {
    final files = (jsonDecode(about) as Map<String, dynamic>)['assets'] as List<dynamic>;
    final apk = files.cast<Map<String, dynamic>>().firstWhere((f) => (f['name'] as String).endsWith('-arm64.apk'));
    return apk['size'] as int;
  } catch (_) {
    return null;
  }
}

final _tag = RegExp(r'/releases/tag/v?(\d+(?:\.\d+)*)$');

/// The version in the address of a release; null for anything else.
String? versionOf(String? location) => _tag.firstMatch(location ?? '')?[1];

/// Whether version [a] is later than [b]. What follows the numbers ("-play", "+6") does not matter.
bool isNewer(String a, String b) {
  final x = _numbers(a), y = _numbers(b);
  for (var i = 0; i < x.length || i < y.length; i++) {
    final m = i < x.length ? x[i] : 0, n = i < y.length ? y[i] : 0;
    if (m != n) return m > n;
  }
  return false;
}

List<int> _numbers(String version) => [
      for (final n in (RegExp(r'^\d+(\.\d+)*').stringMatch(version) ?? '0').split('.')) int.parse(n),
    ];

/// Over the network. Nothing about the phone goes along: no version, no model, no language.
Future<Answer> askOverHttps(Uri url, Want want) {
  final client = HttpClient()
    ..userAgent = 'HttpSapsan'
    ..connectionTimeout = const Duration(seconds: 15);
  Future<Answer> ask() async {
    final request = await client.openUrl(want == Want.address ? 'HEAD' : 'GET', url);
    request.followRedirects = want != Want.address;
    final response = await request.close();
    DateTime? date;
    try {
      date = response.headers.date;
    } catch (_) {}
    final location = response.headers.value(HttpHeaders.locationHeader);
    int? size;
    if (want == Want.size) {
      size = apkSize(await utf8.decodeStream(response));
    } else {
      await response.drain<void>();
    }
    return (status: response.statusCode, location: location, date: date, size: size);
  }

  return ask().timeout(const Duration(seconds: 30)).whenComplete(() => client.close(force: true));
}
