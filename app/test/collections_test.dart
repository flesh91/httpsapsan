import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show AnyhowException, Int64List, PlatformInt64;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/collections.dart';
import 'package:netsieve/flow_actions.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/collections.dart';
import 'package:netsieve/screens/compose.dart';
import 'package:netsieve/screens/home.dart';
import 'package:netsieve/screens/variables.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';

/// Collections of requests on the phone: the list, the tree, saving a captured request and one from
/// the editor, sending with the collection's variables. The core is a fake that keeps the
/// collections it is given and what it was asked to do.

class _Core implements RustLibApi {
  List<CollectionInfo> all = [];
  BigInt revision = BigInt.one;
  int reads = 0;

  /// What was asked, in order: "rename c1 Shop".
  final calls = <String>[];
  final saved = <(String, String?, String?, CollectionRequest)>[];
  final resolved = <(String, String?, ComposeRequest)>[];
  final sent = <ComposeRequest>[];
  Object? error;
  CollectionAdded added = const CollectionAdded(added: 1, same: 0, withoutBody: 0, variables: 0);
  CollectionRequest compose = _kept('GET', 'https://api.shop.example/v2/cart');

  /// Holds the answer to "open" back.
  Completer<void>? opening;
  FlowDetail? flow;

  void changed(List<CollectionInfo> next) {
    all = next;
    revision += BigInt.one;
  }

  void _ask(String call) {
    calls.add(call);
    if (error case final e?) throw e;
  }

  @override
  BigInt crateApiCollectionsRevision() => revision;

  @override
  Future<List<CollectionInfo>> crateApiCollectionsList() async {
    reads++;
    return all;
  }

  @override
  Future<String> crateApiCollectionCreate({required String name}) async {
    _ask('create $name');
    changed([...all, _info('new', name, const [])]);
    return 'new';
  }

  @override
  Future<void> crateApiCollectionRename({required String id, required String name}) async {
    _ask('rename $id $name');
    changed([for (final c in all) c.id == id ? _info(id, name, c.nodes) : c]);
  }

  @override
  Future<void> crateApiCollectionDelete({required String id}) async {
    _ask('delete $id');
    changed([for (final c in all) if (c.id != id) c]);
  }

  @override
  Future<CollectionInfo> crateApiCollectionImport({required String json}) async {
    _ask('import $json');
    final c = _info('imp', 'Imported', _shop);
    changed([...all, c]);
    return c;
  }

  @override
  Future<String> crateApiCollectionExport({required String id, required bool values}) async {
    _ask('export $id${values ? '' : ' empty'}');
    return '{"info":{}}';
  }

  @override
  Future<CollectionAdded> crateApiCollectionAddFlows({required String id, required Int64List flowIds, required List<VariableProposal> variables}) async {
    _ask(['add $id ${flowIds.toList()}', for (final v in variables) '${v.key}=${v.value}'].join(' '));
    return added;
  }

  List<VariableProposal> offered = const [];
  List<CollectionVariable> variables = const [];

  @override
  Future<List<VariableProposal>> crateApiCollectionPropose({required String id, required Int64List flowIds}) async => offered;

  @override
  Future<List<CollectionVariable>> crateApiCollectionVariables({required String id}) async => variables;

  @override
  Future<void> crateApiCollectionSetVariables({required String id, required List<CollectionVariable> variables}) async {
    _ask('variables $id ${[for (final v in variables) '${v.was == v.key ? '' : '${v.was}>'}${v.key}=${v.value}${v.disabled ? ' off' : ''}']}');
    this.variables = [for (final v in variables) _variable(v.key, v.value, off: v.disabled, uses: v.uses)];
    revision += BigInt.one;
  }

  @override
  Future<FlowDetail?> crateApiGetFlow({required PlatformInt64 id}) async => flow;

  @override
  Future<CollectionRequest> crateApiCollectionItemCompose({required String id, required String item}) async {
    _ask('open $id $item');
    await opening?.future;
    return compose;
  }

  @override
  Future<String> crateApiCollectionItemSave({required String id, String? item, String? name, required CollectionRequest request}) async {
    _ask('save $id $item');
    saved.add((id, item, name, request));
    return item ?? 'fresh';
  }

  @override
  Future<void> crateApiCollectionItemRename({required String id, required String item, required String name}) async =>
      _ask('renameItem $id $item $name');

  @override
  Future<void> crateApiCollectionItemDelete({required String id, required String item}) async => _ask('deleteItem $id $item');

  @override
  Future<ComposeRequest> crateApiCollectionResolve({required String id, String? item, required ComposeRequest request}) async {
    resolved.add((id, item, request));
    if (error case final e?) throw e;
    return _request(request.method, 'https://resolved.example/');
  }

  @override
  Future<PlatformInt64> crateApiSendRequest({required ComposeRequest request}) async {
    sent.add(request);
    // Not a flow to open: the composer stays on screen and shows the error.
    throw Exception('test: not sent');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

final _core = _Core();

ComposeRequest _request(String method, String url) =>
    ComposeRequest(method: method, url: url, headers: const [], body: Uint8List(0), http1Only: false);

CollectionRequest _kept(
  String method,
  String url, {
  List<CollectionHeader> headers = const [],
  List<Header> queryOff = const [],
  String body = '',
  bool http1Only = false,
  bool files = false,
}) => CollectionRequest(
  method: method,
  url: url,
  headers: headers,
  queryOff: queryOff,
  body: Uint8List.fromList(utf8.encode(body)),
  http1Only: http1Only,
  files: files,
);

CollectionVariable _variable(String key, String value, {bool secret = false, bool off = false, int uses = 0}) =>
    CollectionVariable(key: key, value: value, disabled: off, was: key, secret: secret, uses: uses);

VariableProposal _offer(String key, String value, {String part = 'header', String name = '', String prefix = '', bool on = true, bool secret = false, bool known = false, bool update = false}) =>
    VariableProposal(
      key: key,
      value: value,
      found: value,
      ticked: on,
      secret: secret,
      known: known,
      update: update,
      requests: 3,
      places: [VariablePlace(host: 'api.shop.example', kind: part, name: name, prefix: prefix, any: false, requests: 3)],
    );

final _offers = [
  _offer('baseUrl', 'https://api.shop.example', part: 'base'),
  _offer('token', 'demo-token-7f3a91c4e2', name: 'authorization', prefix: 'bearer ', secret: true, known: true, update: true),
  _offer('deviceId', 'demo-device-5c0e7d1a', name: 'x-device-id', secret: true),
  _offer('storeId', '1024', part: 'query', name: 'store_id', on: false),
];

CollectionHeader _header(String name, String value, {bool off = false}) => CollectionHeader(name: name, value: value, disabled: off);

CollectionNode _folder(String id, String name, [String? parent]) =>
    CollectionNode(id: id, parent: parent, name: name, folder: true, method: '', url: '');

CollectionNode _item(String id, String? parent, String method, String url, [String? name]) =>
    CollectionNode(id: id, parent: parent, name: name ?? defaultRequestName(method, url), folder: false, method: method, url: url);

CollectionInfo _info(String id, String name, List<CollectionNode> nodes) =>
    CollectionInfo(id: id, name: name, count: nodes.where((n) => !n.folder).length, updatedMs: 0, nodes: nodes);

final _shop = [
  _folder('f1', 'api.shop.example'),
  _item('r1', 'f1', 'GET', 'https://api.shop.example/v2/cart?full=1'),
  _folder('f2', 'Users', 'f1'),
  _item('r2', 'f2', 'POST', '{{base}}/users/:id', 'New user'),
];

FlowSummary _flow({int id = 7, String protocol = 'HTTP/2', String method = 'GET', String host = 'api.shop.example', String path = '/v2/cart'}) => FlowSummary(
      id: id,
      startedMs: DateTime.now().millisecondsSinceEpoch,
      protocol: protocol,
      scheme: 'https',
      method: method,
      host: host,
      port: 443,
      path: path,
      status: 200,
      requestSize: 0,
      responseSize: 14,
      durationMs: 12,
      state: 'done',
      pinned: false,
    );

FlowDetail _detail({required bool cut}) => FlowDetail(
      summary: _flow(),
      url: 'https://a.example/',
      httpVersion: 'HTTP/2',
      clientAddr: '',
      serverAddr: '',
      requestHeaders: const [],
      responseHeaders: const [],
      requestBodyTruncated: cut,
      responseBodyTruncated: false,
      wsMessages: const [],
    );

Widget _app(Widget home) => MaterialApp(theme: appTheme(Brightness.light), home: home);

Finder _key(String key) => find.byKey(ValueKey(key));

/// A field of the editor by its text.
Finder _field(String text) => find.byWidgetPredicate((w) => w is EditableText && w.controller.text == text);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: _core);

  final hostCalls = <MethodCall>[];
  Object? Function(MethodCall call) hostAnswer = (_) => null;

  setUp(() {
    hostCalls.clear();
    hostAnswer = (_) => null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('netsieve/host'),
      (call) async {
        hostCalls.add(call);
        final a = hostAnswer(call);
        if (a is PlatformException) throw a;
        return a;
      },
    );
    setLanguage('en');
    capture.debugSaveSettings = () async {};
    capture.settings = AppSettings(onlyApps: ['com.example.shop'], firstRunDone: true);
    _core
      ..calls.clear()
      ..saved.clear()
      ..resolved.clear()
      ..sent.clear()
      ..error = null
      ..added = const CollectionAdded(added: 1, same: 0, withoutBody: 0, variables: 0)
      ..compose = _kept('GET', 'https://api.shop.example/v2/cart')
      ..changed([_info('c1', 'Shop', _shop), _info('c2', 'Weather', const [])]);
    collections.debugReset();
  });

  Future<void> show(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(_app(home));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> name(WidgetTester tester, String text) async {
    await tester.enterText(_key('collection-name'), text);
    await tester.pump();
    await tap(tester, _key('collection-name-done'));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  group('helpers', () {
    test('a URL is split as the core does, with variables in it too', () {
      expect(splitRequestUrl('https://me:pw@api.example:8443/a/b?c=1#d'), (host: 'api.example:8443', path: '/a/b', query: '?c=1'));
      expect(splitRequestUrl('{{base}}/users/:id'), (host: '{{base}}', path: '/users/:id', query: ''));
      expect(splitRequestUrl('{{url}}'), (host: '{{url}}', path: '/', query: ''));
      expect(splitRequestUrl('a.example/go?to=https://b.example/x'), (host: 'a.example', path: '/go', query: '?to=https://b.example/x'));
      expect(splitRequestUrl(''), (host: '', path: '/', query: ''));
      expect(defaultRequestName('GET', 'https://a.example?x=1'), 'GET /');
      expect(isDefaultName('GET /a', 'GET', 'https://a.example/a?b'), isTrue);
      expect(isDefaultName('Mine', 'GET', 'https://a.example/a'), isFalse);
    });

    test('the core\'s errors are translated, the names of the variables stay', () {
      expect(collectionErrorText(AnyhowException('No value for: base, :id\n\nStack backtrace: ...')), 'No value for: base, :id');
      setLanguage('uk');
      expect(collectionErrorText(AnyhowException('No value for: base, :id')), 'Немає значення для: base, :id');
      expect(collectionErrorText('There are 100 collections already'), contains('100'));
      expect(collectionErrorText('The file is larger than 20 MB'), t.collErrTooLarge(20));
      expect(collectionErrorText('The file is not JSON: expected value at line 1'), t.collErrNotJson);
      expect(collectionErrorText('The collection is not there'), isNot(contains('not')));
      expect(collectionErrorText('Something new'), 'Something new');
    });

    test('the list is read again only after a change', () async {
      _core.reads = 0;
      await Future.wait([collections.refresh(), collections.refresh()]);
      await collections.refresh();
      expect(_core.reads, 1);
      _core.changed(const []);
      await collections.refresh();
      expect(_core.reads, 2);
      expect(collections.list, isEmpty);
    });
  });

  group('the list', () {
    testWidgets('the header\'s menu opens it', (tester) async {
      await show(tester, Scaffold(appBar: AppBar(actions: const [MoreMenu()])));
      await tap(tester, find.byType(MoreMenu));
      await tap(tester, find.text(t.collections));
      expect(find.byType(CollectionsScreen), findsOneWidget);
      expect(find.text('Shop'), findsOneWidget);
      expect(find.text(t.requestsN(2)), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('empty: one sentence and what to do; a new one needs a name', (tester) async {
      _core.changed(const []);
      await show(tester, const CollectionsScreen());
      expect(find.text(t.collEmptyText), findsOneWidget);
      await tap(tester, _key('collections-new'));
      await tester.enterText(_key('collection-name'), '   ');
      await tester.pump();
      expect(tester.widget<FilledButton>(_key('collection-name-done')).onPressed, isNull);
      await name(tester, ' Shop ');
      expect(_core.calls, ['create Shop']);
      expect(_key('collection-new'), findsOneWidget);
      expect(find.text(t.collEmptyText), findsNothing);
      await unmount(tester);
    });

    testWidgets('import adds the collection of a file and says what is wrong with another one', (tester) async {
      Object? file = {'name': 'a.json', 'mime': 'application/json', 'bytes': Uint8List.fromList(utf8.encode('{"info":1}'))};
      hostAnswer = (call) => call.method == 'pickFile' ? file : null;
      await show(tester, const CollectionsScreen());
      await tap(tester, _key('collections-import'));
      expect(_core.calls, ['import {"info":1}']);
      expect(find.text(t.collImported('Imported', 2)), findsOneWidget);
      expect(_key('collection-imp'), findsOneWidget);

      file = {'name': 'a.png', 'bytes': Uint8List.fromList([0x89, 0xff])};
      await tap(tester, _key('collections-import'));
      expect(find.text(t.collErrNotJson), findsOneWidget);
      file = PlatformException(code: 'too_large');
      await tap(tester, _key('collections-import'));
      expect(find.text(t.collErrTooLarge(20)), findsOneWidget);
      expect(_core.calls, hasLength(1));

      file = {'name': 'a.json', 'bytes': Uint8List.fromList(utf8.encode('{}'))};
      _core.error = AnyhowException('This is not a Postman collection of format v2.1 or v2.0');
      await tap(tester, _key('collections-import'));
      expect(find.text(t.collError('This is not a Postman collection of format v2.1 or v2.0')), findsOneWidget);
      // Backed out of the picker: nothing to say.
      file = null;
      _core.calls.clear();
      await tap(tester, _key('collections-import'));
      expect(_core.calls, isEmpty);
      await unmount(tester);
    });

    testWidgets('export saves the core\'s file under the collection\'s name; rename; delete asks first', (tester) async {
      _core.changed([_info('c1', 'Shop: a/b', _shop)]);
      hostAnswer = (call) => call.method == 'saveFile' ? '/sdcard/Download/x.json' : null;
      await show(tester, const CollectionsScreen());
      await tap(tester, _key('collection-menu-c1'));
      await tap(tester, find.text(t.collExport));
      final args = hostCalls.firstWhere((c) => c.method == 'saveFile').arguments as Map;
      expect(args['name'], 'Shop_ a_b.postman_collection.json');
      expect(utf8.decode(args['bytes'] as Uint8List), '{"info":{}}');
      expect(find.text(t.savedTo('/sdcard/Download/x.json')), findsOneWidget);

      await tap(tester, _key('collection-menu-c1'));
      await tap(tester, find.text(t.collRename));
      expect(_field('Shop: a/b'), findsOneWidget);
      await name(tester, 'Store');
      expect(find.text('Store'), findsOneWidget);

      await tap(tester, _key('collection-menu-c1'));
      await tap(tester, find.text(t.delete));
      expect(find.text(t.collDeleteText(2)), findsOneWidget);
      await tap(tester, find.text(t.cancel));
      expect(_core.calls, ['export c1', 'rename c1 Store']);
      await tap(tester, _key('collection-menu-c1'));
      await tap(tester, find.text(t.delete));
      await tap(tester, _key('collection-delete-yes'));
      expect(_core.calls.last, 'delete c1');
      expect(find.text(t.collEmptyText), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a change on the web page shows by itself', (tester) async {
      await show(tester, const CollectionsScreen());
      _core.changed([_info('c9', 'From the web', const [])]);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('From the web'), findsOneWidget);
      expect(find.text('Shop'), findsNothing);
      await unmount(tester);
    });

    testWidgets('everything to tap is at least 48 dp and has a label', (tester) async {
      final handle = tester.ensureSemantics();
      for (final screen in [const CollectionsScreen(), const CollectionScreen(id: 'c1')]) {
        await show(tester, screen);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      }
      handle.dispose();
      await unmount(tester);
    });
  });

  group('the tree', () {
    testWidgets('folders fold; a request shows its method and path, and a name or host the folder does not say', (tester) async {
      await show(tester, const CollectionScreen(id: 'c1'));
      expect(find.text('api.shop.example'), findsOneWidget);
      expect(find.text('GET'), findsOneWidget);
      expect(find.textContaining('/v2/cart', findRichText: true), findsOneWidget);
      expect(find.text('New user · {{base}}'), findsOneWidget);
      await tap(tester, _key('collection-folder-f2'));
      expect(_key('collection-request-r2'), findsNothing);
      expect(_key('collection-request-r1'), findsOneWidget);
      await tap(tester, _key('collection-folder-f1'));
      expect(_key('collection-folder-f2'), findsNothing);
      // As it was inside.
      await tap(tester, _key('collection-folder-f1'));
      expect(_key('collection-folder-f2'), findsOneWidget);
      expect(_key('collection-request-r2'), findsNothing);
      await unmount(tester);
    });

    testWidgets('a large collection opens folded', (tester) async {
      _core.changed([
        _info('c1', 'Big', [_folder('f', 'a.example'), for (var i = 0; i < 31; i++) _item('r$i', 'f', 'GET', 'https://a.example/$i')]),
      ]);
      await show(tester, const CollectionScreen(id: 'c1'));
      expect(_key('collection-request-r0'), findsNothing);
      await tap(tester, _key('collection-folder-f'));
      expect(_key('collection-request-r0'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a long press renames or deletes a request, or a folder with what is in it', (tester) async {
      await show(tester, const CollectionScreen(id: 'c1'));
      await tester.longPress(_key('collection-request-r2'));
      await tester.pumpAndSettle();
      await tap(tester, _key('collection-item-rename'));
      await name(tester, 'Add a user');
      await tester.longPress(_key('collection-folder-f1'));
      await tester.pumpAndSettle();
      await tap(tester, _key('collection-item-delete'));
      expect(find.text(t.collDeleteFolderText(2)), findsOneWidget);
      await tap(tester, _key('collection-delete-yes'));
      expect(_core.calls, ['renameItem c1 r2 Add a user', 'deleteItem c1 f1']);
      await unmount(tester);
    });

    testWidgets('an empty one says how to fill it; deleting it from its own menu closes it', (tester) async {
      await show(tester, const CollectionsScreen());
      await tap(tester, find.text('Weather'));
      expect(find.text(t.collNoRequests), findsOneWidget);
      await tap(tester, _key('collection-menu'));
      await tap(tester, find.text(t.delete));
      await tap(tester, _key('collection-delete-yes'));
      expect(find.byType(CollectionScreen), findsNothing);
      expect(find.text('Weather'), findsNothing);
      // Another one goes on the web page while it is open.
      await tap(tester, find.text('Shop'));
      _core.changed(const []);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text(t.collError('The collection is not there')), findsOneWidget);
      await unmount(tester);
    });
  });

  group('the editor', () {
    Future<void> open(WidgetTester tester, String item) async {
      await show(tester, const CollectionScreen(id: 'c1'));
      await tap(tester, _key('collection-request-$item'));
      expect(find.byType(ComposeScreen), findsOneWidget);
    }

    testWidgets('a request opens filled in; Save puts it back, its given name stays', (tester) async {
      _core.compose = _kept(
        'POST',
        '{{base}}/users/:id?lang={{lang}}&q=a%20b',
        headers: [_header('X-Key', '{{key}}')],
        body: '{"a":1}',
        http1Only: true,
      );
      await open(tester, 'r2');
      expect(find.text('New user'), findsOneWidget);
      expect(_field('{{base}}/users/:id'), findsOneWidget);
      expect(_field('{{key}}'), findsOneWidget);
      await tap(tester, _key('compose-save'));
      expect(find.text(t.collSaved), findsOneWidget);
      final (id, item, given, r) = _core.saved.single;
      expect((id, item, given), ('c1', 'r2', null));
      expect((r.method, r.url, utf8.decode(r.body), r.http1Only), ('POST', _core.compose.url, '{"a":1}', true));
      expect(r.headers, _core.compose.headers);

      // An edited query is escaped, but not its variables.
      await tester.enterText(_field('a b'), 'c&d {{who}}');
      await tap(tester, _key('compose-save'));
      expect(_core.saved.last.$4.url, '{{base}}/users/:id?lang={{lang}}&q=c%26d%20{{who}}');
      await unmount(tester);
    });

    testWidgets('what is switched off stays in the collection and is not sent', (tester) async {
      _core.compose = _kept(
        'GET',
        'https://a.example/x?p=1&q=2',
        headers: [_header('X-Key', '1'), _header('X-Old', '2', off: true), _header('Accept', '3')],
        queryOff: const [Header(name: 'old', value: 'a b%20c')],
      );
      await open(tester, 'r2');
      bool on(String text) =>
          tester.widget<Checkbox>(find.descendant(of: find.ancestor(of: _field(text), matching: find.byType(Row)).last, matching: find.byType(Checkbox))).value!;
      expect([on('X-Key'), on('X-Old'), on('p'), on('old')], [true, false, true, false]);
      expect(_field('a b c'), findsOneWidget);
      // Opened and saved: as it was.
      await tap(tester, _key('compose-save'));
      final same = _core.saved.last.$4;
      expect(same.url, _core.compose.url);
      expect(same.headers, _core.compose.headers);
      expect(same.queryOff, _core.compose.queryOff);
      Future<void> toggle(String text) async {
        await tester.tap(find.descendant(of: find.ancestor(of: _field(text), matching: find.byType(Row)).last, matching: find.byType(Checkbox)));
        await tester.pump();
      }

      await toggle('p');
      await toggle('X-Key');
      await toggle('X-Old');
      await tap(tester, _key('compose-save'));
      final r = _core.saved.last.$4;
      expect(r.url, 'https://a.example/x?q=2');
      expect(r.headers, [_header('X-Key', '1', off: true), _header('X-Old', '2'), _header('Accept', '3')]);
      expect(r.queryOff, const [Header(name: 'p', value: '1'), Header(name: 'old', value: 'a b%20c')]);
      await tap(tester, find.text(t.send));
      expect([for (final h in _core.resolved.single.$3.headers) h.name], ['X-Old', 'Accept']);
      await unmount(tester);
    });

    testWidgets('files the collection only names are told of', (tester) async {
      _core.compose = _kept('POST', 'https://a.example/upload', files: true);
      await open(tester, 'r2');
      await tester.scrollUntilVisible(_key('compose-files-note'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(t.collFiles), findsOneWidget);
      await unmount(tester);
      _core.compose = _kept('POST', 'https://a.example/upload');
      await open(tester, 'r2');
      expect(find.text(t.collFiles, skipOffstage: false), findsNothing);
      await unmount(tester);
    });

    testWidgets('two taps open one editor, and none once the screen was left', (tester) async {
      _core.opening = Completer();
      addTearDown(() => _core.opening = null);
      await show(tester, const CollectionScreen(id: 'c1'));
      await tester.tap(_key('collection-request-r1'));
      await tester.tap(_key('collection-request-r1'));
      await tester.pump();
      expect(_core.calls.where((c) => c.startsWith('open')), hasLength(1));
      _core.opening!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ComposeScreen, skipOffstage: false), findsOneWidget);
      await unmount(tester);

      _core.opening = Completer();
      await show(tester, Builder(builder: (c) => TextButton(
        onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const CollectionScreen(id: 'c1'))),
        child: const Text('tree'),
      )));
      await tap(tester, find.text('tree'));
      await tester.tap(_key('collection-request-r1'));
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();
      _core.opening!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ComposeScreen, skipOffstage: false), findsNothing);
      expect(find.text('tree'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('variables in the address of a new request stay as they are', (tester) async {
      for (final (typed, saved) in [
        ('{{base url}}/a b/{{user id}}', '{{base url}}/a%20b/{{user id}}'),
        ('{{сервер}}/users', '{{сервер}}/users'),
        ('https://a.example/{{імя}}/é', 'https://a.example/{{імя}}/%C3%A9'),
        ('https://{{user}}:{{pass}}@a.example/x', 'https://{{user}}:{{pass}}@a.example/x'),
      ]) {
        _core.saved.clear();
        await show(tester, const NewRequestScreen());
        await tester.enterText(find.byType(TextField).first, typed);
        await tap(tester, _key('compose-save'));
        await tap(tester, _key('collection-choose-c1'));
        expect(_core.saved.single.$4.url, saved);
        expect(_core.saved.single.$4.headers.where((h) => h.name == 'Authorization'), isEmpty);
        await unmount(tester);
      }
    });

    testWidgets('a captured body that was cut is not saved as a whole one', (tester) async {
      final request = ComposeRequest(
        method: 'POST',
        url: 'https://a.example/',
        headers: const [Header(name: 'Content-Encoding', value: 'gzip')],
        body: Uint8List.fromList(utf8.encode('half')),
        http1Only: false,
      );
      _core.flow = _detail(cut: true);
      addTearDown(() => _core.flow = null);
      await show(tester, ComposeScreen(initial: request, sourceId: 7));
      await tap(tester, _key('compose-save'));
      await tap(tester, _key('collection-choose-c1'));
      expect(find.text(t.collSavedNoBody('Shop')), findsOneWidget);
      expect((_core.saved.single.$4.body.length, _core.saved.single.$4.headers.length), (0, 0));
      // Saved again, now in its place: still without the part of a body the editor shows, though
      // the request has left the list.
      _core.flow = null;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, _key('compose-save'));
      expect((_core.saved.last.$4.body.length, _core.saved.last.$4.headers.length, _core.saved.length), (0, 0, 2));
      expect(find.text('${t.collSaved} · ${t.collNoBodyN(1)}'), findsOneWidget);
      await unmount(tester);
      _core.flow = _detail(cut: false);
      await show(tester, ComposeScreen(initial: request, sourceId: 7));
      await tap(tester, _key('compose-save'));
      await tap(tester, _key('collection-choose-c1'));
      expect(utf8.decode(_core.saved.last.$4.body), 'half');
      await unmount(tester);
    });

    testWidgets('variables go into their own headers though one was left out', (tester) async {
      _core
        ..flow = _detail(cut: true)
        ..variables = [_variable('token', 'abcdef0123456789', secret: true)];
      addTearDown(() => _core
        ..flow = null
        ..variables = const []);
      final request = ComposeRequest(
        method: 'POST',
        url: 'https://a.example/',
        headers: const [Header(name: 'X-First', value: '1'), Header(name: 'Content-Encoding', value: 'gzip'), Header(name: 'Authorization', value: 'Bearer abcdef0123456789'), Header(name: 'X-Last', value: '2')],
        body: Uint8List.fromList(utf8.encode('half')),
        http1Only: false,
      );
      await show(tester, ComposeScreen(initial: request, sourceId: 7));
      await tap(tester, _key('compose-save'));
      await tap(tester, _key('collection-choose-c1'));
      await tap(tester, _key('variables-save'));
      const kept = {'X-First': '1', 'Authorization': 'Bearer {{token}}', 'X-Last': '2'};
      Map<String, String> headers() => {for (final h in _core.saved.last.$4.headers) h.name: h.value};
      expect(headers(), kept);
      // What the editor has is what was saved.
      await tap(tester, _key('compose-save'));
      expect(_core.saved, hasLength(2));
      expect(headers(), kept);
      await unmount(tester);
    });

    testWidgets('a name that is only the method and the path follows them', (tester) async {
      await open(tester, 'r1');
      // Unchanged, it is not sent: the web page may have given another one.
      await tap(tester, _key('compose-save'));
      expect(_core.saved.single.$3, isNull);
      _core.saved.clear();
      await tester.enterText(_field('https://api.shop.example/v2/cart'), 'https://api.shop.example/v3/cart');
      await tap(tester, _key('compose-save'));
      expect(_core.saved.single.$3, 'GET /v3/cart');
      await unmount(tester);
    });

    testWidgets('Send goes through the collection; a variable without a value is said in the app\'s language', (tester) async {
      _core.compose = _kept('GET', '{{base}}/x');
      setLanguage('uk');
      await open(tester, 'r2');
      _core.error = AnyhowException('No value for: base');
      await tap(tester, find.text(t.send));
      expect(find.text('Немає значення для: base'), findsOneWidget);
      expect(_core.sent, isEmpty);
      _core.error = null;
      await tap(tester, find.text(t.send));
      expect(_core.resolved.last.$1, 'c1');
      expect(_core.resolved.last.$2, 'r2');
      expect(_core.resolved.last.$3.url, '{{base}}/x');
      expect(_core.sent.single.url, 'https://resolved.example/');
      await unmount(tester);
    });

    testWidgets('one deleted in the meantime can be saved elsewhere', (tester) async {
      await open(tester, 'r1');
      _core.error = AnyhowException('The item is not there');
      await tap(tester, _key('compose-save'));
      expect(find.text(t.collError('The item is not there')), findsOneWidget);
      _core.error = null;
      await tap(tester, _key('compose-save'));
      await tap(tester, _key('collection-choose-c2'));
      expect((_core.saved.last.$1, _core.saved.last.$2), ('c2', null));
      await unmount(tester);
    });

    testWidgets('a new request is saved to a collection, and is one of its requests from then on', (tester) async {
      await show(tester, const NewRequestScreen());
      await tap(tester, _key('compose-save'));
      expect(find.text(t.urlNeeded), findsOneWidget);
      expect(_key('collection-chooser'), findsNothing);
      // The scheme may be in the variable: none is put before it.
      await tester.enterText(find.byType(TextField).first, '{{base}}/users');
      expect(find.byTooltip(t.collSaveTo), findsOneWidget);
      await tap(tester, _key('compose-save'));
      await tap(tester, _key('collection-choose-c1'));
      expect(find.text(t.collSavedTo('Shop')), findsOneWidget);
      expect((_core.saved.single.$1, _core.saved.single.$2, _core.saved.single.$4.url), ('c1', null, '{{base}}/users'));
      expect(find.byTooltip(t.interceptSave), findsOneWidget);
      await tap(tester, _key('compose-save'));
      expect((_core.saved.last.$1, _core.saved.last.$2), ('c1', 'fresh'));
      await tap(tester, find.text(t.send));
      expect(_core.resolved.single.$2, 'fresh');
      await unmount(tester);
    });

    testWidgets('a request that is in no collection is sent as before', (tester) async {
      await show(tester, ComposeScreen(initial: _request('GET', 'https://a.example/?q=1')));
      await tap(tester, find.text(t.send));
      expect(_core.resolved, isEmpty);
      expect(_core.sent.single.url, 'https://a.example/?q=1');
      await unmount(tester);
    });
  });

  group('the menu of a request', () {
    Future<void> menu(WidgetTester tester, FlowSummary f) async {
      await show(tester, Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => showFlowActions(c, f), child: const Text('open')))));
      await tap(tester, find.text('open'));
    }

    testWidgets('saves it to the chosen collection and says how it went', (tester) async {
      for (final (added, text) in [
        (const CollectionAdded(added: 1, same: 0, withoutBody: 0, variables: 0), t.collSavedTo('Shop')),
        (const CollectionAdded(added: 1, same: 0, withoutBody: 1, variables: 0), t.collSavedNoBody('Shop')),
        (const CollectionAdded(added: 0, same: 1, withoutBody: 0, variables: 0), t.collAlreadyIn('Shop')),
        (const CollectionAdded(added: 0, same: 0, withoutBody: 0, variables: 0), t.collFlowGone),
      ]) {
        _core.added = added;
        await menu(tester, _flow());
        await tap(tester, _key('flow-action-collection'));
        await tap(tester, _key('collection-choose-c1'));
        expect(find.text(text), findsOneWidget);
        expect(_core.calls.last, 'add c1 [7]');
        await unmount(tester);
      }
    });

    testWidgets('into a new one; without any collection its name is asked at once', (tester) async {
      await menu(tester, _flow());
      await tap(tester, _key('flow-action-collection'));
      await tap(tester, _key('collection-choose-new'));
      await name(tester, 'Fresh');
      expect(_core.calls, ['create Fresh', 'add new [7]']);
      expect(find.text(t.collSavedTo('Fresh')), findsOneWidget);
      await unmount(tester);

      _core
        ..calls.clear()
        ..changed(const []);
      await menu(tester, _flow());
      await tap(tester, _key('flow-action-collection'));
      expect(_key('collection-chooser'), findsNothing);
      await tap(tester, find.text(t.cancel));
      expect(_core.calls, isEmpty);
      await unmount(tester);
    });

    testWidgets('an error of the core is said', (tester) async {
      await menu(tester, _flow());
      await tap(tester, _key('flow-action-collection'));
      _core.error = AnyhowException('A collection takes at most 20 MB');
      await tap(tester, _key('collection-choose-c1'));
      expect(find.text(t.collErrTooLarge(20)), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a tunnel and a WebSocket have no such row', (tester) async {
      for (final f in [_flow(protocol: 'WebSocket'), _flow(protocol: 'TLS tunnel', method: '')]) {
        await menu(tester, f);
        expect(_key('flow-action-collection'), findsNothing);
        await unmount(tester);
      }
    });
  });

  group('variables', () {
    tearDown(() => _core
      ..offered = const []
      ..variables = const []);

    Future<void> save(WidgetTester tester) async {
      _core.offered = _offers;
      await show(tester, Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => showFlowActions(c, _flow()), child: const Text('open')))));
      await tap(tester, find.text('open'));
      await tap(tester, _key('flow-action-collection'));
    }

    testWidgets('what is offered is chosen, renamed and saved with the request', (tester) async {
      _core.variables = [_variable('token', 'old', secret: true), _variable('city', 'Kyiv')];
      _core.added = const CollectionAdded(added: 1, same: 0, withoutBody: 0, variables: 3);
      await save(tester);
      await tap(tester, _key('collection-choose-c1'));
      expect(find.text(t.collVarsPick('Shop')), findsOneWidget);
      expect(find.text(t.collVarsSave(3)), findsOneWidget);
      expect(find.text(t.collVarUpdate), findsOneWidget);
      // Secrets are covered; what they are stays readable.
      expect(find.textContaining('7f3a91c4e2'), findsNothing);
      expect(find.text('https://api.shop.example'), findsOneWidget);
      expect(find.text('Authorization · ${t.requestsN(3)}'), findsOneWidget);

      await tap(tester, _key('variable-on-storeId'));
      expect(find.text(t.collVarsSave(4)), findsOneWidget);
      await tap(tester, _key('variable-row-deviceId'));
      expect(find.textContaining('{{deviceId}}', findRichText: true), findsOneWidget);
      for (final (name, wrong) in [('token', t.collVarTaken), ('city', t.collVarTaken), ('a}', t.collVarBadName)]) {
        await tester.enterText(_key('variable-name'), name);
        await tester.pump();
        expect(find.text(wrong), findsOneWidget);
        expect(tester.widget<FilledButton>(_key('variable-done')).onPressed, isNull);
      }
      await tester.enterText(_key('variable-name'), 'phone');
      await tester.pump();
      await tap(tester, _key('variable-done'));
      // One the collection knows keeps its name.
      await tap(tester, _key('variable-row-token'));
      expect(tester.widget<TextField>(_key('variable-name')).readOnly, isTrue);
      expect(tester.widget<TextField>(_key('variable-value')).obscureText, isTrue);
      await tap(tester, _key('variable-eye'));
      expect(tester.widget<TextField>(_key('variable-value')).obscureText, isFalse);
      await tap(tester, _key('variable-done'));
      await tap(tester, _key('variable-row-baseUrl'));
      await tap(tester, _key('variable-skip'));
      await tap(tester, _key('variables-save'));
      expect(_core.calls.last, 'add c1 [7] token=demo-token-7f3a91c4e2 phone=demo-device-5c0e7d1a storeId=1024');
      expect(find.text('${t.collSavedTo('Shop')} · ${t.collSavedVarsN(3)}'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('without them it is saved as before; going back saves nothing and leaves no empty collection', (tester) async {
      _core.added = const CollectionAdded(added: 1, same: 0, withoutBody: 0, variables: 0);
      await save(tester);
      await tap(tester, _key('collection-choose-c1'));
      await tap(tester, _key('variables-none'));
      expect(_core.calls, ['add c1 [7]']);
      await unmount(tester);

      _core.calls.clear();
      await save(tester);
      await tap(tester, _key('collection-choose-new'));
      await name(tester, 'Fresh');
      await tap(tester, find.byType(BackButton));
      expect(_core.calls, ['create Fresh', 'delete new']);
      await unmount(tester);

      // Nothing but the address of one request: no question.
      _core.calls.clear();
      await save(tester);
      _core.offered = [_offers.first];
      await tap(tester, _key('collection-choose-c1'));
      expect(_core.calls, ['add c1 [7]']);
      await unmount(tester);
    });

    testWidgets('the menu of a collection opens them: add, rename, switch off, delete', (tester) async {
      _core.variables = [_variable('token', 'demo-token-7f3a91c4e2', secret: true, uses: 2), _variable('city', 'Kyiv')];
      await show(tester, const CollectionScreen(id: 'c1'));
      await tap(tester, _key('collection-menu'));
      await tap(tester, find.text(t.collVars));
      expect(find.text(t.collVarsHint('{{token}}')), findsOneWidget);
      expect(find.textContaining('7f3a91c4e2'), findsNothing);
      await tap(tester, _key('variables-eye'));
      expect(find.text('demo-token-7f3a91c4e2'), findsOneWidget);

      await tap(tester, _key('variables-add'));
      expect(tester.widget<FilledButton>(_key('variable-dialog-save')).onPressed, isNull);
      await tester.enterText(_key('variable-name'), 'city');
      await tester.pump();
      expect(find.text(t.collVarTaken), findsOneWidget);
      await tester.enterText(_key('variable-name'), 'lang');
      await tester.enterText(_key('variable-value'), 'uk');
      await tester.pump();
      await tap(tester, _key('variable-dialog-save'));
      expect(_core.calls.last, 'variables c1 [token=demo-token-7f3a91c4e2, city=Kyiv, null>lang=uk]');

      await tap(tester, _key('variable-city'));
      await tester.enterText(_key('variable-name'), 'town');
      await tester.pump();
      await tap(tester, _key('variable-switch'));
      await tap(tester, _key('variable-dialog-save'));
      expect(_core.calls.last, 'variables c1 [token=demo-token-7f3a91c4e2, city>town=Kyiv off, lang=uk]');
      expect(find.textContaining(t.collVarOff), findsOneWidget);

      _core.variables = [_variable('token', 'x', uses: 2)];
      await tap(tester, _key('variable-delete-token'));
      expect(find.text(t.collVarDeleteText(2)), findsOneWidget);
      await tap(tester, _key('variable-delete-yes'));
      expect(_core.calls.last, 'variables c1 []');
      expect(find.textContaining(t.collVarsEmpty), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a value of several lines keeps them', (tester) async {
      final key = '-----BEGIN-----\nAAA\nBBB\n-----END-----';
      _core.variables = [_variable('pem', key)];
      await show(tester, const VariablesScreen(id: 'c1'));
      await tap(tester, _key('variable-pem').first);
      final field = find.descendant(of: _key('variable-value'), matching: find.byType(EditableText));
      await tester.showKeyboard(field);
      tester.testTextInput.updateEditingValue(TextEditingValue(text: '${key}x', selection: TextSelection.collapsed(offset: key.length + 1)));
      await tester.pump();
      await tap(tester, _key('variable-dialog-save'));
      expect(_core.calls.last, 'variables c1 [pem=${key}x]');
      await unmount(tester);
    });

    testWidgets('several lines pasted into a covered value stay, and a long name is cut', (tester) async {
      const key = '-----BEGIN-----\nAAA\n-----END-----';
      _core.variables = [_variable('pem', 'old', secret: true)];
      await show(tester, const VariablesScreen(id: 'c1'));
      await tap(tester, _key('variable-pem').first);
      EditableText field() => tester.widget(find.descendant(of: _key('variable-value'), matching: find.byType(EditableText)));
      // "Next" in the name comes to it, and does not show it.
      await tap(tester, _key('variable-name'));
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(field().obscureText, isTrue);
      await tap(tester, _key('variable-value'));
      expect(field().obscureText, isFalse);
      tester.testTextInput.updateEditingValue(const TextEditingValue(text: key, selection: TextSelection.collapsed(offset: key.length)));
      await tester.pump();
      // Covered again, it is edited again only after a tap.
      await tap(tester, _key('variable-eye'));
      expect((field().obscureText, field().readOnly), (true, true));
      await tap(tester, _key('variable-value'));
      expect(field().obscureText, isFalse);
      await tester.enterText(_key('variable-name'), 'k' * 130);
      await tester.pump();
      await tap(tester, _key('variable-dialog-save'));
      expect(_core.calls.last, 'variables c1 [pem>${'k' * 120}=$key]');
      await unmount(tester);
    });

    testWidgets('of several with one name only the touched one changes; a value has no line break', (tester) async {
      Future<void> show2() async {
        await show(tester, const VariablesScreen(id: 'c1'));
      }

      _core.variables = [_variable('dup', 'one'), _variable('other', 'x'), _variable('dup', 'two')];
      await show2();
      await tap(tester, _key('variable-dup').first);
      await tester.enterText(_key('variable-value'), 'first\n');
      await tap(tester, _key('variable-dialog-save'));
      expect(_core.calls.last, 'variables c1 [dup=first, other=x, dup=two]');
      await tap(tester, _key('variable-delete-dup').first);
      await tap(tester, _key('variable-delete-yes'));
      expect(_core.calls.last, 'variables c1 [other=x, dup=two]');

      // Taken on the web page while the dialog was open.
      final before = _core.calls.length;
      await tap(tester, _key('variables-add'));
      await tester.enterText(_key('variable-name'), 'lang');
      await tester.pump();
      _core.variables = [..._core.variables, _variable('lang', 'uk')];
      await tap(tester, _key('variable-dialog-save'));
      expect(_core.calls.length, before);
      expect(find.text(t.collVarTaken), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a request saved from the editor takes the variables whose values it has', (tester) async {
      _core.variables = [
        _variable('baseUrl', 'https://api.shop.example'),
        _variable('token', 'demo-token-7f3a91c4e2', secret: true),
        _variable('store', '1024'),
        _variable('one', '1'),
        _variable('off', 'demo-token-7f3a91c4e2', off: true),
      ];
      const url = 'https://api.shop.example/v2/cart?sig=a%2fb&store=1024&page=1';
      ComposeRequest request() => ComposeRequest(
            method: 'GET',
            url: url,
            headers: const [Header(name: 'Authorization', value: 'Bearer demo-token-7f3a91c4e2')],
            body: Uint8List(0),
            http1Only: false,
          );
      await show(tester, ComposeScreen(initial: request()));
      await tap(tester, _key('compose-save'));
      await tap(tester, _key('collection-choose-c1'));
      expect(find.text(t.collVarsSave(3)), findsOneWidget);
      await tap(tester, _key('variables-save'));
      expect(_core.saved.single.$4.url, '{{baseUrl}}/v2/cart?sig=a%2fb&store={{store}}&page=1');
      expect(_core.saved.single.$4.headers.single.value, 'Bearer {{token}}');
      // The next save does not put the values back.
      expect(_field('{{baseUrl}}/v2/cart'), findsOneWidget);
      await tap(tester, _key('compose-save'));
      expect(_core.saved.last.$4.url, '{{baseUrl}}/v2/cart?sig=a%2fb&store={{store}}&page=1');
      expect(_core.saved.last.$4.headers.single.value, 'Bearer {{token}}');
      await unmount(tester);

      // Without them it is saved as it is; with none of the values in it nothing is asked.
      for (final variables in [_core.variables, [_variable('token', 'another-token-0a1b')]]) {
        _core
          ..saved.clear()
          ..variables = variables;
        await show(tester, ComposeScreen(initial: request()));
        await tap(tester, _key('compose-save'));
        await tap(tester, _key('collection-choose-c1'));
        if (variables.length > 1) await tap(tester, _key('variables-none'));
        expect(_core.saved.single.$4.url, url);
        await unmount(tester);
      }
    });

    testWidgets('an export asks whether the values go along', (tester) async {
      _core.variables = [_variable('token', 'x', secret: true)];
      for (final (key, call) in [('collection-export-with', 'export c1'), ('collection-export-empty', 'export c1 empty')]) {
        await show(tester, const CollectionScreen(id: 'c1'));
        await tap(tester, _key('collection-menu'));
        await tap(tester, find.text(t.collExport));
        await tap(tester, _key(key));
        expect(_core.calls.last, call);
        await unmount(tester);
      }
    });

    testWidgets('a request shows its variables marked, and no host when the folder says it', (tester) async {
      _core.changed([
        _info('c1', 'Shop', [_folder('f1', 'api.shop.example'), _item('r1', 'f1', 'GET', '{{baseUrl}}/v2/cart?client={{deviceId}}')]),
      ]);
      await show(tester, const CollectionScreen(id: 'c1'));
      expect(find.textContaining('baseUrl', findRichText: true), findsNothing);
      final marked = <String>[];
      tester.widget<Text>(find.byWidgetPredicate((w) => w is Text && (w.semanticsLabel?.startsWith('/v2/') ?? false))).textSpan!.visitChildren((s) {
        if (s is TextSpan && s.style?.backgroundColor != null) marked.add(s.text!.replaceAll('\u200B', ''));
        return true;
      });
      expect(marked, ['{{deviceId}}']);
      await unmount(tester);
    });
  });

  testWidgets('a long press on a host keeps its latest request of every endpoint, in a collection named after it', (tester) async {
    capture.debugSetFlows([
      _flow(id: 1, path: '/v2/items?page=1'),
      _flow(id: 2, method: 'POST', path: '/v2/items'),
      _flow(id: 3, path: '/v2/items?page=2'),
      _flow(id: 4, protocol: 'WebSocket', path: '/live'),
      _flow(id: 5, host: 'other.example', path: '/x'),
      _flow(id: 6, path: '/v2/cart'),
      _flow(id: 8, host: 'pinned.example', protocol: 'TLS tunnel', method: '', path: ''),
    ]);
    addTearDown(() => capture.debugSetFlows([]));
    tester.view.physicalSize = const Size(412, 1400) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // The home screen is never still, so there is nothing to settle.
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    Future<void> press(Finder f) async {
      await tester.tap(f);
      await settle();
    }

    Future<void> hold(String host) async {
      await tester.longPress(find.text(host).first);
      await settle();
    }

    await tester.pumpWidget(_app(const HomeScreen()));
    await settle();
    await press(_key('nav-hosts'));

    await hold('api.shop.example');
    expect(find.text(t.endpointsN(3)), findsOneWidget);
    await press(_key('host-action-collection'));
    await press(_key('collection-choose-new'));
    expect(tester.widget<TextField>(_key('collection-name')).controller!.text, 'api.shop.example');
    _core.added = const CollectionAdded(added: 3, same: 0, withoutBody: 1, variables: 0);
    await press(_key('collection-name-done'));
    expect(_core.calls, ['create api.shop.example', 'add new [3, 2, 6]']);
    expect(find.text('${t.collSavedTo('api.shop.example')} · ${t.requestsN(3)} · ${t.collNoBodyN(1)}'), findsOneWidget);
    // Into one that has them all: nothing new. (The fake's new one has the key of the row above it.)
    _core.changed([_info('c1', 'Shop', _shop)]);
    _core.added = const CollectionAdded(added: 0, same: 3, withoutBody: 0, variables: 0);
    await hold('api.shop.example');
    await press(_key('host-action-collection'));
    await press(_key('collection-choose-c1'));
    await settle();
    expect(find.text(t.collAllIn('Shop')), findsOneWidget);
    // Nothing to keep of a tunnel: a long press there is a tap, as before.
    await hold('pinned.example');
    expect(_key('host-action-collection'), findsNothing);
    expect(find.byType(HostFlowsScreen), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a big host is saved with its variables though its row, and that of a request, leaves the list meanwhile', (tester) async {
    final host = [for (var i = 1; i <= 78; i++) _flow(id: i, path: '/v2/route/a$i')];
    capture.debugSetFlows(host);
    addTearDown(() => capture.debugSetFlows([]));
    addTearDown(() => _core.offered = const []);
    _core.offered = _offers;
    tester.view.physicalSize = const Size(412, 900) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    Future<void> press(Finder f) async {
      await tester.tap(f);
      await settle();
    }

    // Other hosts come in and take the place of the row.
    Future<void> crowd() async {
      capture.debugSetFlows([...host, for (var i = 0; i < 60; i++) _flow(id: 1000 + i, host: 'h$i.example', path: '/x')]);
      capture.filterChanged();
      await settle();
    }

    await tester.pumpWidget(_app(const HomeScreen()));
    await settle();
    await press(_key('nav-hosts'));
    await tester.longPress(find.text('api.shop.example').first);
    await settle();
    expect(find.text(t.endpointsN(78)), findsOneWidget);
    await crowd();
    await press(_key('host-action-collection'));
    await press(_key('collection-choose-new'));
    await press(_key('collection-name-done'));
    expect(find.byType(ChooseVariablesScreen), findsOneWidget);
    await press(_key('variables-save'));
    expect(_core.calls.last, startsWith('add new ['));
    expect(_core.calls.last, contains('baseUrl='));
    expect(','.allMatches(_core.calls.last.split(']').first).length, 77);

    // The fake's new one has the key of the row above it.
    _core.changed([_info('c1', 'Shop', _shop)]);
    capture.debugSetFlows(host);
    capture.filterChanged();
    await settle();
    await press(_key('nav-traffic'));
    await tester.longPress(find.byType(FlowRow).first);
    await settle();
    // The list is cleared on the web page.
    capture.debugSetFlows([]);
    capture.filterChanged();
    await settle();
    await tester.ensureVisible(_key('flow-action-collection'));
    await press(_key('flow-action-collection'));
    expect(_key('collection-chooser'), findsOneWidget);
    await unmount(tester);
  });
}
