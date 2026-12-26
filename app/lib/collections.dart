import 'package:flutter/foundation.dart';

import 'format.dart';
import 'l10n.dart';
import 'src/rust/api.dart' as core;
import 'src/rust/api/model.dart';

/// Collections of requests: the core keeps them (`<filesDir>/collections`, in Postman's format; the
/// web page changes them too), so the app reads the list from there and again after every change.

/// The collections as last read, for the screens that show them.
final collections = Collections();

/// Where a request of a collection is: the editor saves into it and sends with its variables.
/// [autoName]: its name is only "METHOD /path", so it goes along with the request.
typedef CollectionPlace = ({String collection, String item, String name, bool autoName});

class Collections extends ChangeNotifier {
  /// Null until they are read.
  List<CollectionInfo>? list;

  /// What [list] was read at, and what is being read now.
  BigInt? _revision;
  BigInt? _readingAt;
  Future<void>? _reading;

  CollectionInfo? of(String id) => list?.where((c) => c.id == id).firstOrNull;

  /// Reads the list again when something in it changed (here or on the web page).
  Future<void> refresh() {
    final BigInt rev;
    try {
      // The revision first: a change made after it shows as a newer one next time.
      rev = core.collectionsRevision();
    } catch (e) {
      debugPrint('collections: $e');
      return Future.value();
    }
    if (_reading case final reading? when _readingAt == rev) return reading;
    if (list != null && rev == _revision) return Future.value();
    _readingAt = rev;
    return _reading = _read(rev);
  }

  Future<void> _read(BigInt rev) async {
    try {
      final next = await core.collectionsList();
      // A newer read is on its way.
      if (rev != _readingAt) return;
      list = next;
      _revision = rev;
      notifyListeners();
    } catch (e) {
      debugPrint('collections: $e');
    } finally {
      if (rev == _readingAt) {
        _readingAt = null;
        _reading = null;
      }
    }
  }

  @visibleForTesting
  void debugReset() {
    list = null;
    _revision = _readingAt = null;
    _reading = null;
  }
}

/// The parts of a request's URL a list shows. It may hold variables ("{{base}}/users"), which no
/// Uri takes; the core splits it the same way (split_url in postman_request.rs).
({String host, String path, String query}) splitRequestUrl(String url) {
  var rest = url;
  final first = url.indexOf(RegExp('[/?#]'));
  if (first > 0 && url[first - 1] == ':' && url.startsWith('//', first)) rest = url.substring(first + 2);
  rest = rest.split('#').first;
  final q = rest.indexOf('?');
  final query = q < 0 ? '' : rest.substring(q);
  if (q >= 0) rest = rest.substring(0, q);
  final slash = rest.indexOf('/');
  final host = slash < 0 ? rest : rest.substring(0, slash);
  return (host: host.substring(host.lastIndexOf('@') + 1), path: slash < 0 ? '/' : rest.substring(slash), query: query);
}

/// The name a request gets when it is given none, as the core makes it.
String defaultRequestName(String method, String url) => '$method ${splitRequestUrl(url).path}';

/// The core keeps the first 200 characters of a name.
bool isDefaultName(String name, String method, String url) {
  final auto = defaultRequestName(method, url);
  return name == auto || (name.runes.length == 200 && auto.startsWith(name));
}

String collectionErrorText(Object e) => t.collError(coreErrorText(e));

/// The core's error for what was deleted in the meantime.
bool isCollectionGone(Object e) => const {'The collection is not there', 'The item is not there'}.contains(coreErrorText(e));

// ---------------------------------------------------------------- variables

final _schemeAndHost = RegExp(r'^[A-Za-z][A-Za-z0-9+.-]*://[^/?#@{}]+(?=[/?#]|$)');
final _bearer = RegExp(r'^[A-Za-z]+ (?=[^ ,]+$)');

/// The variables of a collection whose very values are in [r]: its address, a header (after
/// "Bearer " too), a query parameter. The core offers variables for captured requests only
/// (proposals.rs), so for one from the editor they are looked up here.
List<VariableProposal> knownVariables(CollectionRequest r, List<CollectionVariable> variables) {
  final base = _schemeAndHost.firstMatch(r.url)?[0];
  final host = splitRequestUrl(r.url).host;
  final query = splitRequestUrl(r.url).query;
  String plain(String name) => name.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  final out = <VariableProposal>[];
  final taken = <(String, String)>{};
  // The last of a name counts.
  for (final v in {for (final v in variables) if (!v.disabled) v.key: v}.values) {
    if (v.value.isEmpty || v.value.contains('{{')) continue;
    // "1" is the same thing only under the same name.
    bool same(String name, String value) =>
        value == v.value && (value.length >= 8 || (plain(v.key).isNotEmpty && plain(name).endsWith(plain(v.key))));
    final places = <VariablePlace>[];
    void add(String kind, String name, String prefix) {
      if (!taken.add((kind, name.toLowerCase()))) return;
      places.add(VariablePlace(host: host, kind: kind, name: name, prefix: prefix, any: false, requests: 1));
    }

    if (base == v.value) add('base', '', '');
    for (final h in r.headers.where((h) => !h.disabled)) {
      final prefix = _bearer.firstMatch(h.value)?[0] ?? '';
      if (same(h.name, h.value)) {
        add('header', h.name, '');
      } else if (prefix.isNotEmpty && same(h.name, h.value.substring(prefix.length))) {
        add('header', h.name, prefix);
      }
    }
    for (final (name, value) in _queryParts(query)) {
      if (value != null && same(name, value)) add('query', name, '');
    }
    if (places.isEmpty) continue;
    out.add(VariableProposal(
      key: v.key,
      value: v.value,
      found: v.value,
      ticked: true,
      secret: v.secret,
      known: true,
      update: false,
      requests: 1,
      places: places,
    ));
  }
  return out;
}

Iterable<(String, String?)> _queryParts(String query) => query.replaceFirst('?', '').split('&').map((p) {
      final eq = p.indexOf('=');
      return eq < 0 ? (p, null) : (p.substring(0, eq), p.substring(eq + 1));
    });

/// [r] with "{{name}}" in the places of [picked]; the headers stay as many and in their order.
CollectionRequest withVariables(CollectionRequest r, List<VariableProposal> picked) {
  var url = r.url;
  final headers = [...r.headers];
  for (final p in picked) {
    final name = '{{${p.key}}}';
    for (final place in p.places) {
      switch (place.kind) {
        case 'base':
          if (_schemeAndHost.firstMatch(url)?[0] == p.found) url = url.replaceRange(0, p.found.length, name);
        case 'header':
          for (final (i, h) in headers.indexed) {
            if (h.disabled || h.name != place.name || h.value != '${place.prefix}${p.found}') continue;
            headers[i] = CollectionHeader(name: h.name, value: '${place.prefix}$name', disabled: false);
          }
        case 'query':
          final q = url.indexOf('?');
          if (q < 0) continue;
          final hash = url.indexOf('#', q);
          final end = hash < 0 ? url.length : hash;
          final parts = [
            for (final (k, v) in _queryParts(url.substring(q, end)))
              v == null ? k : '$k=${k == place.name && v == p.found ? name : v}',
          ];
          url = url.replaceRange(q + 1, end, parts.join('&'));
      }
    }
  }
  return CollectionRequest(
    method: r.method,
    url: url,
    headers: headers,
    queryOff: r.queryOff,
    body: r.body,
    http1Only: r.http1Only,
    files: r.files,
  );
}
