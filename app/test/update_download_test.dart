import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/update_download.dart';

/// Downloading a new version (lib/update_download.dart).
void main() {
  late Directory dir;
  late List<String> asked;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('download');
    asked = [];
  });
  tearDown(() => dir.deleteSync(recursive: true));

  List<String> kept() {
    final d = Directory('${dir.path}/update');
    return d.existsSync() ? [for (final f in d.listSync()) f.path.split('/').last] : [];
  }

  Future<UpdateDownload> begin(Fetch fetch, {String mine = '1.2.0'}) async {
    final d = UpdateDownload(fetch: fetch);
    await d.load(dir.path, mine);
    return d;
  }

  Future<void> whole(Uri url, File to, void Function(int, int) progress, Future<void> stop) async {
    asked.add('$url');
    await to.writeAsString('apk');
    for (var i = 1; i <= 5000; i++) {
      progress(i * 1000, 5000000);
    }
  }

  test('it downloads the APK of the version, once, and keeps it over a restart', () async {
    final d = await begin(whole);
    var told = 0;
    d.addListener(() => told++);
    expect(await d.start('1.3.0'), isTrue);
    expect(asked, ['https://github.com/flesh91/httpsapsan/releases/download/v1.3.0/HttpSapsan-1.3.0-arm64.apk']);
    expect((d.ready, d.loading, d.problem, d.got, d.total), ('1.3.0', null, null, 5000000, 5000000));
    expect(told, inInclusiveRange(90, 110), reason: 'not with every piece');
    expect(d.path, endsWith('/update/HttpSapsan-1.3.0.apk'));
    expect(File(d.path).readAsStringSync(), 'apk');
    expect(await d.start('1.3.0'), isTrue);
    final again = await begin(whole);
    expect(again.ready, '1.3.0');
    expect(asked, hasLength(1));
    // A later one takes its place.
    expect(await again.start('1.4.0'), isTrue);
    expect(kept(), ['HttpSapsan-1.4.0.apk']);
  });

  test('once installed it is deleted, with whatever was not finished', () async {
    final d = await begin(whole);
    await d.start('1.3.0');
    File('${dir.path}/update/part').writeAsStringSync('half');
    expect((await begin(whole)).ready, '1.3.0');
    expect(kept(), ['HttpSapsan-1.3.0.apk']);
    expect((await begin(whole, mine: '1.3.0')).ready, isNull);
    expect(kept(), isEmpty);
  });

  test('cut off: it says so, leaves nothing to install, and can be tried again', () async {
    var cut = true;
    final d = await begin((url, to, progress, stop) async {
      await to.writeAsString('half');
      progress(10, 100);
      if (cut) throw const SocketException('cut off');
    });
    expect(await d.start('1.3.0'), isFalse);
    expect((d.ready, d.loading, d.problem), (null, null, UpdateProblem.download));
    expect(kept(), isEmpty, reason: 'it may have taken the last of the room');
    expect((await begin(whole)).ready, isNull);
    cut = false;
    expect(await d.start('1.3.0'), isTrue);
    expect((d.ready, d.problem), ('1.3.0', null));
  });

  test('cancelled: no fault, and nothing left', () async {
    final d = await begin((url, to, progress, stop) async {
      await to.writeAsString('half');
      progress(10, 100);
      await stop;
      throw const HttpException('closed');
    });
    final started = d.start('1.3.0');
    expect(await d.start('1.3.0'), isFalse, reason: 'one at a time');
    while (d.got == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    d.cancel();
    d.cancel();
    expect(await started, isFalse);
    expect((d.ready, d.loading, d.problem), (null, null, null));
    expect(kept(), isEmpty);
    d.cancel();
  });

  test('cancelled at the very end it is not installed', () async {
    late UpdateDownload d;
    d = await begin((url, to, progress, stop) async {
      await to.writeAsString('apk');
      d.cancel();
    });
    expect(await d.start('1.3.0'), isFalse);
    expect(d.ready, isNull);
  });

  test('what the installer refuses is thrown away', () async {
    final d = await begin(whole);
    for (final (why, problem) in [('not_for_this', UpdateProblem.install), ('other_key', UpdateProblem.otherKey)]) {
      await d.start('1.3.0');
      await d.refused(why);
      expect((d.ready, d.problem), (null, problem));
      expect(kept(), isEmpty);
    }
  });

  group('over the network', () {
    late HttpServer server;
    late void Function(HttpRequest) answer;
    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) => answer(r));
    });
    tearDown(() => server.close(force: true));
    Uri at(String path) => Uri.parse('http://127.0.0.1:${server.port}$path');
    Future<List<(int, int)>> fetch({Future<void>? stop}) async {
      final seen = <(int, int)>[];
      await fetchOverHttps(at('/apk'), File('${dir.path}/part'), (got, total) => seen.add((got, total)), stop ?? Completer<void>().future);
      return seen;
    }

    test('it follows to where the file is, and says nothing of the phone', () async {
      final heads = <String>{};
      answer = (r) async {
        r.headers.forEach((name, values) => heads.add('$name: ${values.join()}'));
        if (r.uri.path == '/apk') {
          await r.response.redirect(at('/store'));
        } else {
          r.response.contentLength = 300000;
          r.response.add(List.filled(300000, 7));
          await r.response.close();
        }
      };
      expect((await fetch()).last, (300000, 300000));
      expect(File('${dir.path}/part').lengthSync(), 300000);
      expect(heads.where((h) => !h.startsWith('host')), unorderedEquals(['user-agent: HttpSapsan', 'accept-encoding: gzip']));
    });

    test('a page of an error is no APK, nor is a part of one', () async {
      answer = (r) {
        r.response.statusCode = 404;
        r.response.write('Not Found');
        r.response.close();
      };
      await expectLater(fetch(), throwsA(isA<HttpException>()));
      answer = (r) async {
        final s = await r.response.detachSocket(writeHeaders: false);
        s.write('HTTP/1.1 200 OK\r\nContent-Length: 1000\r\n\r\n${'x' * 400}');
        await s.flush();
        s.destroy();
      };
      await expectLater(fetch(), throwsA(anything));
    });

    test('cancelling ends it at once', () async {
      answer = (r) async {
        r.response.contentLength = 1000;
        r.response.add(List.filled(400, 7));
        await r.response.flush();
      };
      final stop = Completer<void>();
      final done = expectLater(fetch(stop: stop.future), throwsA(anything));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      stop.complete();
      await done.timeout(const Duration(seconds: 5));
    });

    test('also while the connection is still being made', () async {
      // It takes the connection and never says a word.
      final mute = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final came = Completer<void>();
      mute.listen((s) => came.complete());
      addTearDown(mute.close);
      final stop = Completer<void>();
      final done = expectLater(
        fetchOverHttps(Uri.parse('https://127.0.0.1:${mute.port}/apk'), File('${dir.path}/part'), (_, _) {}, stop.future),
        throwsA(isA<HttpException>()),
      );
      await came.future;
      stop.complete();
      await done.timeout(const Duration(seconds: 2));
    });
  });
}
