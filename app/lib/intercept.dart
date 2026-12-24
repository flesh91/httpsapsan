import 'l10n.dart';
import 'src/rust/api/model.dart';

/// Intercept on the phone: the rules, the timer and what happens when it runs out are kept in the
/// app's settings and given to the core; the switch itself is never kept (it is for one
/// session: Stop turns it off). Held requests are decided here (the list, the request's screen, the
/// composer, the floating window) or in the desktop web page: whoever decides first wins.

/// The core's defaults (intercept.rs): 8 s, let through, 10 held, 2 per app and host, 4 MB a
/// body, 64 MB together.
const interceptDefaultTimeoutS = 8;
const interceptMinTimeoutS = 3;
const interceptMaxTimeoutS = 120;

/// The methods offered as chips in the rule editor; a rule may hold others too (kept as they are).
const interceptMethods = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD', 'OPTIONS'];

/// Settings as the core takes them, with the core's own limits.
InterceptSettings defaultInterceptSettings() => const InterceptSettings(
      enabled: false,
      timeoutS: interceptDefaultTimeoutS,
      autoAction: AutoAction.forward,
      rules: [],
      maxHeld: 10,
      maxHeldPerAppHost: 2,
      maxBodyBytes: 4 * 1024 * 1024,
      maxHeldBytes: 64 * 1024 * 1024,
    );

InterceptSettings copyIntercept(
  InterceptSettings s, {
  bool? enabled,
  int? timeoutS,
  AutoAction? autoAction,
  List<InterceptRule>? rules,
}) =>
    InterceptSettings(
      enabled: enabled ?? s.enabled,
      timeoutS: timeoutS ?? s.timeoutS,
      autoAction: autoAction ?? s.autoAction,
      rules: rules ?? s.rules,
      maxHeld: s.maxHeld,
      maxHeldPerAppHost: s.maxHeldPerAppHost,
      maxBodyBytes: s.maxBodyBytes,
      maxHeldBytes: s.maxHeldBytes,
    );

InterceptRule copyRule(InterceptRule r, {bool? enabled}) => InterceptRule(
      id: r.id,
      enabled: enabled ?? r.enabled,
      action: r.action,
      apps: r.apps,
      hosts: r.hosts,
      path: r.path,
      methods: r.methods,
      httpsOnly: r.httpsOnly,
    );

/// A new rule's id: one more than the largest so far.
int nextRuleId(List<InterceptRule> rules) => rules.fold(0, (m, r) => r.id > m ? r.id : m) + 1;

E _enum<E extends Enum>(List<E> values, Object? name, E def) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return def;
}

List<String> _strings(Object? v) => v is List ? [for (final e in v) if (e is String && e.trim().isNotEmpty) e.trim()] : const [];

Map<String, dynamic> ruleToJson(InterceptRule r) => {
      'id': r.id,
      'enabled': r.enabled,
      'action': r.action.name,
      'apps': r.apps,
      'hosts': r.hosts,
      'path': r.path == null ? null : {'kind': r.path!.kind.name, 'pattern': r.path!.pattern},
      'methods': r.methods,
      'httpsOnly': r.httpsOnly,
    };

/// A kept rule; null when it is not one (a file from a newer or broken version).
InterceptRule? ruleFromJson(Object? j) {
  if (j is! Map) return null;
  final id = j['id'];
  if (id is! int || id < 0) return null;
  final p = j['path'];
  PathMatch? path;
  if (p is Map && p['pattern'] is String && (p['pattern'] as String).trim().isNotEmpty) {
    path = PathMatch(kind: _enum(PathMatchKind.values, p['kind'], PathMatchKind.prefix), pattern: (p['pattern'] as String).trim());
  }
  return InterceptRule(
    id: id,
    enabled: j['enabled'] is bool ? j['enabled'] as bool : true,
    action: _enum(RuleAction.values, j['action'], RuleAction.hold),
    apps: _strings(j['apps']),
    hosts: _strings(j['hosts']),
    path: path,
    methods: [for (final m in _strings(j['methods'])) m.toUpperCase()],
    httpsOnly: j['httpsOnly'] is bool ? j['httpsOnly'] as bool : false,
  );
}

List<InterceptRule> rulesFromJson(Object? j) => j is List ? [for (final e in j) ?ruleFromJson(e)] : <InterceptRule>[];

AutoAction autoActionFromName(Object? name) => _enum(AutoAction.values, name, AutoAction.forward);

/// "a.com, *.b.com" as a list; spaces and empty parts go.
List<String> splitList(String text) => [
      for (final part in text.split(RegExp(r'[,\s]+')))
        if (part.trim().isNotEmpty) part.trim(),
    ];

bool _validPort(String p) {
  if (!RegExp(r'^\d{1,5}$').hasMatch(p)) return false;
  final n = int.parse(p);
  return n >= 1 && n <= 65535;
}

final _ipv6 = RegExp(r'^[0-9a-f:.*]+$');
final _hostName = RegExp(r'^[a-z0-9*_.-]+$');

/// A host pattern as the core compares it, from what was typed or pasted from a browser: the
/// scheme, user, path, query and trailing dot go ("https://API.bank.com./v1" is "api.bank.com").
/// Null when it can never match a host: other characters, an empty or bad port ("a.com:").
String? normalizeHostPattern(String raw) {
  var s = raw.trim().toLowerCase();
  final scheme = RegExp(r'^[a-z][a-z0-9+.-]*://').firstMatch(s);
  if (scheme != null) s = s.substring(scheme.end);
  final cut = s.indexOf(RegExp(r'[/?#]'));
  if (cut >= 0) s = s.substring(0, cut);
  final at = s.lastIndexOf('@');
  if (at >= 0) s = s.substring(at + 1);
  if (s.isEmpty) return null;
  if (s.startsWith('[')) {
    final end = s.indexOf(']');
    if (end < 0) return null;
    final host = s.substring(1, end);
    final rest = s.substring(end + 1);
    if (host.isEmpty || !_ipv6.hasMatch(host)) return null;
    if (rest.isEmpty) return '[$host]';
    return rest.startsWith(':') && _validPort(rest.substring(1)) ? '[$host]$rest' : null;
  }
  // A bare IPv6 address: it has no port.
  if (':'.allMatches(s).length > 1) return _ipv6.hasMatch(s) ? s : null;
  var host = s;
  String? port;
  final colon = s.indexOf(':');
  if (colon >= 0) {
    host = s.substring(0, colon);
    port = s.substring(colon + 1);
    if (!_validPort(port)) return null;
  }
  while (host.endsWith('.')) {
    host = host.substring(0, host.length - 1);
  }
  if (host.isEmpty || !_hostName.hasMatch(host) || host.contains('..')) return null;
  return port == null ? host : '$host:$port';
}

/// The host patterns of a rule from the field, and the parts that are not hosts.
({List<String> hosts, List<String> bad}) parseHosts(String text) {
  final hosts = <String>[], bad = <String>[];
  for (final part in splitList(text)) {
    final h = normalizeHostPattern(part);
    if (h == null) {
      bad.add(part);
    } else if (!hosts.contains(h)) {
      hosts.add(h);
    }
  }
  return (hosts: hosts, bad: bad);
}

/// The path pattern as the core compares it: a path always starts with "/", so one is put in
/// front ("v1/*/pay" is "/v1/*/pay"; a mask may start with "*"). Null: a start with "*", which
/// the core takes literally and so never matches (a mask is meant).
String? normalizePathPattern(String raw, PathMatchKind kind) {
  final p = raw.trim();
  if (p.isEmpty) return '';
  if (kind == PathMatchKind.prefix && p.contains('*')) return null;
  if (p.startsWith('/') || (kind == PathMatchKind.glob && p.startsWith('*'))) return p;
  return '/$p';
}

/// One line for a rule in the list: "POST · api.bank.com · /v1/transfer*".
String ruleSummary(InterceptRule r) {
  final parts = <String>[
    if (r.methods.isNotEmpty) r.methods.join(', '),
    r.hosts.isEmpty ? t.interceptAnyHost : r.hosts.join(', '),
    if (r.path != null) r.path!.kind == PathMatchKind.prefix ? '${r.path!.pattern}…' : r.path!.pattern,
  ];
  return parts.join(' · ');
}

/// The rules that hold something now: on, and Hold.
int activeHoldRules(List<InterceptRule> rules) => rules.where((r) => r.enabled && r.action == RuleAction.hold).length;

// ---------------------------------------------------------------- decisions

/// What "+15 s" adds to a held request's time.
const heldExtendSeconds = 15;

/// Send it on, unchanged or with [edited].
InterceptDecision forwardDecision([EditedRequest? edited]) =>
    InterceptDecision(kind: DecisionKind.forward, edited: edited, extendS: 0);

/// "Drop": the app gets 502 Bad Gateway from HttpSapsan, the server gets nothing.
const dropDecision = InterceptDecision(kind: DecisionKind.synthetic, extendS: 0);

/// Close the connection (HTTP/1.1) or reset the stream (HTTP/2).
const abortDecision = InterceptDecision(kind: DecisionKind.abort, extendS: 0);

InterceptDecision extendDecision([int seconds = heldExtendSeconds]) =>
    InterceptDecision(kind: DecisionKind.extend, extendS: seconds);

/// The path of [url] with its query ("/" when there is no path): what a list row shows.
String pathWithQuery(String url) {
  final scheme = url.indexOf('://');
  if (scheme < 0) return url.isEmpty ? '/' : url;
  final slash = url.indexOf('/', scheme + 3);
  final query = url.indexOf('?', scheme + 3);
  if (query >= 0 && (slash < 0 || query < slash)) return '/${url.substring(query)}';
  return slash < 0 ? '/' : url.substring(slash);
}

/// The path of [url] without its query and fragment ("/" when there is none).
String urlPath(String url) {
  var s = url;
  final scheme = s.indexOf('://');
  if (scheme >= 0) {
    final slash = s.indexOf('/', scheme + 3);
    final query = s.indexOf(RegExp(r'[?#]'), scheme + 3);
    if (slash < 0 || (query >= 0 && query < slash)) return '/';
    s = s.substring(slash);
  }
  final cut = s.indexOf(RegExp(r'[?#]'));
  if (cut >= 0) s = s.substring(0, cut);
  return s.isEmpty ? '/' : s;
}

/// Whether "Don't hold this path" can be offered for [path]: the rule's mask is the path itself,
/// and a "*" in it would be a wildcard there, skipping more paths than this one.
bool canSkipPath(String path) => !path.contains('*');

/// A quick rule from a held request: never hold [host] again, or with [path] only that path of
/// it (compared without the query, as a mask without "*" is; see [canSkipPath]). Any app, any
/// method.
InterceptRule skipRuleFor({required int id, required String host, String? path}) {
  if (path != null && !canSkipPath(path)) throw ArgumentError.value(path, 'path', 'has "*"');
  return InterceptRule(
      id: id,
      enabled: true,
      action: RuleAction.skip,
      apps: const [],
      hosts: [normalizeHostPattern(host) ?? host.toLowerCase()],
      path: path == null ? null : PathMatch(kind: PathMatchKind.glob, pattern: path),
      methods: const [],
      httpsOnly: false,
    );
}

/// [a] and [b] skip the same requests (their ids and switches aside).
bool sameSkipTarget(InterceptRule a, InterceptRule b) =>
    a.action == RuleAction.skip &&
    b.action == RuleAction.skip &&
    a.apps.isEmpty &&
    b.apps.isEmpty &&
    a.methods.isEmpty &&
    b.methods.isEmpty &&
    a.httpsOnly == b.httpsOnly &&
    a.hosts.length == 1 &&
    b.hosts.length == 1 &&
    a.hosts.single == b.hosts.single &&
    a.path == b.path;
