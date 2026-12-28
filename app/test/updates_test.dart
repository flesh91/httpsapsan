import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/updates.dart';

/// Checking for new versions, and what the phones are counted by (lib/updates.dart).
void main() {
  late Directory dir;
  // The phone's clock and GitHub's.
  late DateTime phone, server;
  late String tag;
  // What was asked for, and which files answer with something else than 200.
  late List<String> asked;
  late Map<String, int> refuses;
  late bool offline;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('updates');
    phone = DateTime.utc(2027, 1, 5, 10);
    server = phone;
    tag = 'v1.2.0';
    asked = [];
    refuses = {};
    offline = false;
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<Answer> ask(Uri url, Want want) async {
    if (offline) throw const SocketException('no network');
    if ('$url' == latestRelease) {
      expect(want, Want.address);
      asked.add('latest');
      return (status: 302, location: 'https://github.com/flesh91/httpsapsan/releases/tag/$tag', date: server, size: null);
    }
    if (want == Want.size) {
      expect('$url', 'https://api.github.com/repos/flesh91/httpsapsan/releases/tags/$tag', reason: 'asking the APK itself counts as a download');
      asked.add('size');
      return (status: refuses['size'] ?? 200, location: null, date: server, size: 34604433);
    }
    expect('$url', startsWith('$counterFiles/'));
    expect(want, Want.file, reason: 'only a whole download is counted');
    final file = '$url'.substring(counterFiles.length + 1);
    asked.add(file);
    return (status: refuses[file] ?? 200, location: null, date: server, size: 1);
  }

  /// The app started anew: the same phone, the same files.
  Future<UpdateChecker> start({bool allowed = true, bool counts = true, bool apk = false, String version = '1.2.0', Ask? by}) async {
    final u = UpdateChecker(ask: by ?? ask, now: () => phone, counts: counts, apk: apk, least: Duration.zero)..allowed = allowed;
    await u.load(dir.path, version);
    return u;
  }

  /// Time goes on for both.
  void later(Duration d) {
    phone = phone.add(d);
    server = server.add(d);
  }

  /// What was asked since the last look.
  List<String> take() {
    final got = [...asked];
    asked.clear();
    return got;
  }

  test('nothing is asked before the user agreed', () async {
    final u = await start(allowed: false);
    await u.check();
    later(const Duration(days: 3));
    await u.check();
    expect(asked, isEmpty);
  });

  test('a phone is counted once a day, once a month and once at all, however often it asks', () async {
    final u = await start();
    await u.check();
    expect(take(), ['latest', '2027/2027-01-05.txt', '2027/2027-01.txt', '2027/installs.txt']);
    for (var i = 0; i < 5; i++) {
      later(const Duration(hours: 1));
      await u.check();
    }
    expect(take(), ['latest', 'latest', 'latest', 'latest', 'latest']);
    later(const Duration(hours: 12));
    await u.check();
    expect(take(), ['latest', '2027/2027-01-06.txt']);
    server = phone = DateTime.utc(2027, 2, 1, 0, 30);
    await u.check();
    expect(take(), ['latest', '2027/2027-02-01.txt', '2027/2027-02.txt']);
    server = phone = DateTime.utc(2028, 1, 1, 0, 30);
    await u.check();
    expect(take(), ['latest', '2028/2028-01-01.txt', '2028/2028-01.txt'], reason: 'an install is counted once, not once a year');
  });

  test('a restart of the app neither asks sooner nor counts again', () async {
    await (await start()).check();
    take();
    await (await start()).check();
    expect(take(), isEmpty);
    later(const Duration(hours: 1));
    await (await start()).check();
    expect(take(), ['latest']);
  });

  test('not more often than once an hour, and one check at a time', () async {
    final u = await start();
    await Future.wait([u.check(), u.check(), u.check()]);
    expect(take().where((f) => f == 'latest'), hasLength(1));
    later(const Duration(minutes: 59));
    await u.check();
    expect(take(), isEmpty);
    later(const Duration(minutes: 1));
    await u.check();
    expect(take(), ['latest']);
  });

  test('the day is the server\'s: a wrong clock counts on the day of the others, and stops nothing', () async {
    phone = DateTime.utc(2031, 7, 1);
    final u = await start();
    await u.check();
    expect(take(), ['latest', '2027/2027-01-05.txt', '2027/2027-01.txt', '2027/installs.txt']);
    // Set right: the last check now seems to be years ahead.
    phone = server = DateTime.utc(2027, 1, 5, 11);
    await u.check();
    expect(take(), ['latest']);
  });

  test('with a phone east or west of Greenwich the day is still the server\'s', () async {
    server = DateTime.utc(2027, 1, 5, 23, 59);
    phone = server.toLocal();
    await (await start()).check();
    expect(take(), contains('2027/2027-01-05.txt'));
  });

  test('without a network it is tried again in ten minutes, and nothing is taken as counted', () async {
    offline = true;
    final u = await start();
    await u.check();
    offline = false;
    later(const Duration(minutes: 5));
    await u.check();
    expect(take(), isEmpty);
    later(const Duration(minutes: 5));
    await u.check();
    expect(take(), ['latest', '2027/2027-01-05.txt', '2027/2027-01.txt', '2027/installs.txt']);
  });

  test('a file that was not given is asked for again at the next check, the others are not', () async {
    refuses['2027/2027-01.txt'] = 404;
    final u = await start();
    await u.check();
    take();
    refuses.clear();
    later(const Duration(hours: 1));
    await u.check();
    expect(take(), ['latest', '2027/2027-01.txt']);
  });

  test('turned off in the middle of a check, it asks for nothing more', () async {
    late UpdateChecker u;
    u = UpdateChecker(
      ask: (url, want) async {
        final a = await ask(url, want);
        if (asked.length == 2) u.allowed = false;
        return a;
      },
      now: () => phone,
      counts: true,
    )..allowed = true;
    await u.load(dir.path, '1.2.0');
    await u.check();
    expect(take(), ['latest', '2027/2027-01-05.txt']);
    expect(u.available, isNull);
  });

  test('the button asks at once, also one who wants no checks, and does not count that phone', () async {
    tag = 'v1.3.0';
    final u = await start(allowed: false);
    expect((u.available, u.upToDate), (null, false));
    expect(await u.checkNow(), isTrue);
    expect(take(), ['latest']);
    expect((u.available, u.announced, u.upToDate), ('1.3.0', false, false), reason: 'told in Settings, not on the overview');
    later(const Duration(days: 2));
    await u.check();
    expect(take(), isEmpty, reason: 'pressed once is no agreement');
    // Known after a restart, too.
    expect((await start(allowed: false)).available, '1.3.0');
  });

  test('the button waits for no hour, and counts who agreed as any check does', () async {
    final u = await start();
    await u.check();
    take();
    expect(u.upToDate, isTrue);
    later(const Duration(minutes: 1));
    expect(await u.checkNow(), isTrue);
    expect(take(), ['latest']);
    later(const Duration(days: 1));
    expect(u.upToDate, isFalse, reason: 'a day later there may be one');
    expect(await u.checkNow(), isTrue);
    expect(take(), ['latest', '2027/2027-01-06.txt']);
  });

  test('pressed during a check, or twice, it asks one after another', () async {
    final u = await start();
    await Future.wait([u.check(), u.checkNow(), u.checkNow()]);
    expect(take(), ['latest', '2027/2027-01-05.txt', '2027/2027-01.txt', '2027/installs.txt', 'latest', 'latest']);
  });

  test('no network or no counter: the button says whether the version was learnt', () async {
    offline = true;
    final u = await start(by: (url, want) => want == Want.file ? throw const SocketException('cut off') : ask(url, want));
    expect(await u.checkNow(), isFalse);
    expect((u.upToDate, u.silent, u.asking), (false, true, false));
    offline = false;
    expect(await u.checkNow(), isTrue);
    expect((u.upToDate, u.silent), (true, false));
  });

  test('the size of a new APK is asked once for each version, and is not needed', () async {
    final u = await start(allowed: false, apk: true);
    await u.checkNow();
    expect(take(), ['latest'], reason: 'nothing new, nothing to weigh');
    tag = 'v1.3.0';
    refuses['size'] = 404;
    await u.checkNow();
    expect(take(), ['latest', 'size']);
    expect((u.available, u.size), ('1.3.0', null));
    refuses.clear();
    await u.checkNow();
    await u.checkNow();
    expect(take(), ['latest', 'size', 'latest']);
    expect(u.size, 34604433);
    // Kept with the rest, and not taken for that of the next one.
    final again = await start(allowed: false, apk: true);
    expect(again.size, 34604433);
    tag = 'v1.4.0';
    refuses['size'] = 500;
    await again.checkNow();
    expect((again.available, again.size), ('1.4.0', null));
  });

  test('a build that is not updated from GitHub does not look at the APK there', () async {
    tag = 'v1.3.0';
    final u = await start(allowed: false);
    await u.checkNow();
    expect(take(), ['latest']);
    expect(u.available, '1.3.0');
  });

  test('a check the user asked for is seen, however fast the answer; one by itself does not wait', () async {
    const least = Duration(milliseconds: 300);
    final u = UpdateChecker(ask: ask, now: () => phone, counts: false, least: least)..allowed = true;
    await u.load(dir.path, '1.2.0');
    for (final off in [false, true]) {
      offline = off;
      final time = Stopwatch()..start();
      expect(await u.checkNow(), !off);
      expect(time.elapsed, greaterThanOrEqualTo(least));
      expect(u.asking, isFalse);
    }
    offline = false;
    later(const Duration(hours: 2));
    final time = Stopwatch()..start();
    await u.check();
    expect(time.elapsed, lessThan(least));
  });

  test('what GitHub said is good for an hour', () async {
    final u = await start(allowed: false);
    expect(u.stale, isTrue);
    await u.checkNow();
    expect((u.stale, u.upToDate), (false, true));
    later(const Duration(minutes: 61));
    expect((u.stale, u.upToDate), (true, false));
  });

  test('no room to keep the answer: it stands all the same', () async {
    final u = await start(allowed: false);
    tag = 'v1.3.0';
    // Nothing can be written over a folder.
    Directory('${dir.path}/updates.json.tmp').createSync();
    expect(await u.checkNow(), isTrue);
    expect((u.available, u.silent, u.asking), ('1.3.0', false, false));
  });

  test('the size of the APK in what GitHub tells of a release', () {
    expect(apkSize('{"tag_name": "v1.3.0", "assets": [{"name": "notes.txt", "size": 3}, {"name": "HttpSapsan-1.3.0-arm64.apk", "size": 34604433}]}'), 34604433);
    for (final other in ['', '[]', '{"message": "API rate limit exceeded"}', '{"assets": []}', '{"assets": [{"name": "a-arm64.apk"}]}']) {
      expect(apkSize(other), isNull, reason: other);
    }
  });

  test('what the user waits for is told before the counting', () async {
    final done = Completer<void>();
    final u = await start(by: (url, want) async {
      if (want == Want.file) await done.future;
      return ask(url, want);
    });
    final states = <bool>[];
    u.addListener(() => states.add(u.asking));
    final check = u.checkNow();
    expect(u.asking, isTrue);
    for (var i = 0; i < 200 && u.asking; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect((u.asking, u.upToDate), (false, true));
    expect(take(), ['latest']);
    done.complete();
    expect(await check, isTrue);
    expect(states, [true, false, false]);
  });

  test('a debug build checks but is not counted', () async {
    await (await start(counts: false)).check();
    expect(take(), ['latest']);
  });

  test('closing the news during a check loses neither', () async {
    tag = 'v1.3.0';
    for (var i = 0; i < 60; i++) {
      final u = await start();
      u.version = '1.2.0';
      await u.check();
      later(const Duration(days: 40));
      final check = u.check();
      // At another moment of the check each time.
      for (var n = 0; n < i; n++) {
        await Future<void>.delayed(Duration.zero);
      }
      await u.close();
      await check;
      final kept = jsonDecode(File('${dir.path}/updates.json').readAsStringSync()) as Map<String, dynamic>;
      final day = server.toIso8601String().substring(0, 10);
      expect((kept['closed'], kept['day'], kept['month'], kept['counted']), ('1.3.0', day, day.substring(0, 7), true), reason: 'round $i');
      File('${dir.path}/updates.json').deleteSync();
      later(const Duration(days: 40));
    }
  });

  test('a new version is told until it is closed, a newer one again', () async {
    final u = await start();
    var told = 0;
    u.addListener(() => told++);
    await u.check();
    expect((u.available, u.announced), (null, false));
    tag = 'v1.2.1';
    later(const Duration(hours: 1));
    await u.check();
    expect((u.available, u.announced), ('1.2.1', true));
    expect(told, greaterThan(0));
    await u.close();
    expect((u.available, u.announced), ('1.2.1', false));
    // Also after a restart, and still so with no network.
    offline = true;
    final again = await start();
    expect((again.available, again.announced), ('1.2.1', false));
    offline = false;
    tag = 'v1.3.0';
    later(const Duration(hours: 1));
    await again.check();
    expect((again.available, again.announced), ('1.3.0', true));
    // Installed: nothing left to say.
    expect((await start(version: '1.3.0')).available, isNull);
  });

  test('an unreadable file of an earlier run is no reason to stop', () async {
    File('${dir.path}/updates.json').writeAsStringSync('{"latest": 5, "checked": "x", "day"');
    final u = await start();
    await u.check();
    expect(take(), hasLength(4));
    final saved = jsonDecode(File('${dir.path}/updates.json').readAsStringSync()) as Map<String, dynamic>;
    expect(saved['day'], '2027-01-05');
  });

  test('versions compare as numbers', () {
    expect(isNewer('1.10.0', '1.9.9'), isTrue);
    expect(isNewer('1.2.0', '1.2.0'), isFalse);
    expect(isNewer('1.2', '1.2.0'), isFalse);
    expect(isNewer('1.2.0.1', '1.2.0'), isTrue);
    expect(isNewer('1.1.9', '1.2.0'), isFalse);
    expect(isNewer('2.0.0', '1.2.0-play'), isTrue);
    expect(isNewer('1.2.0', ''), isTrue);
    expect(versionOf('https://github.com/flesh91/httpsapsan/releases/tag/v1.2.0'), '1.2.0');
    // No release at all, a page of another kind, a tag that is no version.
    expect(versionOf('https://github.com/flesh91/httpsapsan/releases'), isNull);
    expect(versionOf('https://github.com/flesh91/httpsapsan/releases/tag/nightly'), isNull);
    expect(versionOf(null), isNull);
  });

  test('over the network: the headers alone, or the file wherever it is kept; nothing about the phone goes along', () async {
    final web = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => web.close(force: true));
    final seen = <(String, String, String?)>[];
    web.listen((r) async {
      seen.add((r.method, r.uri.path, r.headers.value('user-agent')));
      expect(r.uri.query, isEmpty);
      expect(r.headers.value('accept-language'), isNull);
      expect(r.headers.value('cookie'), isNull);
      r.response.headers.date = DateTime.utc(2027, 1, 5, 10);
      if (r.uri.path == '/latest' || r.uri.path == '/file') {
        r.response.statusCode = 302;
        r.response.headers.set('location', r.uri.path == '/latest' ? '/releases/tag/v1.2.1' : '/kept/elsewhere');
      } else if (r.uri.path == '/about') {
        r.response.write('{"assets": [{"name": "HttpSapsan-1.2.1-arm64.apk", "size": 5}]}');
      } else {
        r.response.write('1');
      }
      await r.response.close();
    });
    final root = 'http://127.0.0.1:${web.port}';
    final latest = await askOverHttps(Uri.parse('$root/latest'), Want.address);
    expect((latest.status, versionOf(latest.location), latest.date), (302, '1.2.1', DateTime.utc(2027, 1, 5, 10)));
    expect((await askOverHttps(Uri.parse('$root/file'), Want.file)).status, 200);
    expect((await askOverHttps(Uri.parse('$root/about'), Want.size)).size, 5);
    expect(seen, [
      ('HEAD', '/latest', 'HttpSapsan'),
      ('GET', '/file', 'HttpSapsan'),
      ('GET', '/kept/elsewhere', 'HttpSapsan'),
      ('GET', '/about', 'HttpSapsan'),
    ]);
  });
}
