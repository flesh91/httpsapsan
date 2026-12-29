import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/updates.dart';

/// Checking for new versions (lib/updates.dart).
void main() {
  late Directory dir;
  // The phone's clock.
  late DateTime phone;
  late String tag;
  // What was asked for, and which files answer with something else than 200.
  late List<String> asked;
  late Map<String, int> refuses;
  late bool offline;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('updates');
    phone = DateTime.utc(2027, 1, 5, 10);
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
      return (status: 302, location: 'https://github.com/flesh91/httpsapsan/releases/tag/$tag', size: null);
    }
    if (want == Want.size) {
      expect('$url', 'https://api.github.com/repos/flesh91/httpsapsan/releases/tags/$tag', reason: 'asking the APK itself counts as a download');
      asked.add('size');
      return (status: refuses['size'] ?? 200, location: null, size: 34604433);
    }
    fail('nothing else is asked: $url');
  }

  /// The app started anew: the same phone, the same files.
  Future<UpdateChecker> start({bool allowed = true, bool apk = false, String version = '1.2.0', Ask? by}) async {
    final u = UpdateChecker(ask: by ?? ask, now: () => phone, apk: apk, least: Duration.zero)..allowed = allowed;
    await u.load(dir.path, version);
    return u;
  }

  void later(Duration d) => phone = phone.add(d);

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

  test('however often it checks, the version is all it asks for', () async {
    final u = await start();
    for (var i = 0; i < 40; i++) {
      await u.check();
      later(const Duration(hours: 20));
    }
    expect(take(), List.filled(40, 'latest'));
    expect(jsonDecode(File('${dir.path}/updates.json').readAsStringSync()), {'latest': '1.2.0', 'closed': null, 'checked': isA<String>(), 'size': null});
  });

  test('a restart of the app does not make it ask sooner', () async {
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

  test('a wrong clock set right does not stop the checks', () async {
    phone = DateTime.utc(2031, 7, 1);
    final u = await start();
    await u.check();
    // The last check now seems to be years ahead.
    phone = DateTime.utc(2027, 1, 5, 11);
    await u.check();
    expect(take(), ['latest', 'latest']);
  });

  test('without a network it is tried again in ten minutes', () async {
    offline = true;
    final u = await start();
    await u.check();
    offline = false;
    later(const Duration(minutes: 5));
    await u.check();
    expect(take(), isEmpty);
    later(const Duration(minutes: 5));
    await u.check();
    expect(take(), ['latest']);
  });

  test('the button asks at once, also for one who wants no checks', () async {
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

  test('the button waits for no hour', () async {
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
    expect(take(), ['latest']);
  });

  test('pressed during a check, or twice, it asks one after another', () async {
    final u = await start();
    await Future.wait([u.check(), u.checkNow(), u.checkNow()]);
    expect(take(), ['latest', 'latest', 'latest']);
  });

  test('no network: the button says whether the version was learnt', () async {
    offline = true;
    final u = await start();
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
    final u = UpdateChecker(ask: ask, now: () => phone, least: least)..allowed = true;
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
      expect((kept['closed'], kept['checked']), ('1.3.0', phone.toIso8601String()), reason: 'round $i');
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

  test('the APKs that earlier versions downloaded are deleted, and nothing else', () async {
    await forgetDownloads(dir.path);
    File('${dir.path}/updates.json').writeAsStringSync('{}');
    Directory('${dir.path}/update').createSync();
    for (final name in ['HttpSapsan-1.4.2.apk', 'part']) {
      File('${dir.path}/update/$name').writeAsStringSync('apk');
    }
    await forgetDownloads(dir.path);
    expect([for (final f in dir.listSync()) f.path.split('/').last], ['updates.json']);
  });

  // With it Google Play Protect calls the app harmful and blocks it: 1.3.0 to 1.4.1 had it.
  test('no build asks for the permission to install apps', () {
    final manifests = [
      for (final f in Directory('android/app/src').listSync(recursive: true))
        if (f.path.endsWith('/AndroidManifest.xml')) f.path,
    ];
    expect(manifests, contains('android/app/src/main/AndroidManifest.xml'));
    for (final path in manifests) {
      expect(File(path).readAsStringSync(), isNot(contains('REQUEST_INSTALL_PACKAGES')), reason: path);
    }
  });

  test('an unreadable file of an earlier run is no reason to stop', () async {
    File('${dir.path}/updates.json').writeAsStringSync('{"latest": 5, "checked": "x", "day"');
    final u = await start();
    await u.check();
    expect(take(), hasLength(1));
    final saved = jsonDecode(File('${dir.path}/updates.json').readAsStringSync()) as Map<String, dynamic>;
    expect(saved['latest'], '1.2.0');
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

  test('over the network: the headers alone, or the text; nothing about the phone goes along', () async {
    final web = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => web.close(force: true));
    final seen = <(String, String, String?)>[];
    web.listen((r) async {
      seen.add((r.method, r.uri.path, r.headers.value('user-agent')));
      expect(r.uri.query, isEmpty);
      expect(r.headers.value('accept-language'), isNull);
      expect(r.headers.value('cookie'), isNull);
      if (r.uri.path == '/latest') {
        r.response.statusCode = 302;
        r.response.headers.set('location', '/releases/tag/v1.2.1');
      } else {
        r.response.write('{"assets": [{"name": "HttpSapsan-1.2.1-arm64.apk", "size": 5}]}');
      }
      await r.response.close();
    });
    final root = 'http://127.0.0.1:${web.port}';
    final latest = await askOverHttps(Uri.parse('$root/latest'), Want.address);
    expect((latest.status, versionOf(latest.location)), (302, '1.2.1'));
    expect((await askOverHttps(Uri.parse('$root/about'), Want.size)).size, 5);
    expect(seen, [
      ('HEAD', '/latest', 'HttpSapsan'),
      ('GET', '/about', 'HttpSapsan'),
    ]);
  });
}
