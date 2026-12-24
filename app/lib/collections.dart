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
