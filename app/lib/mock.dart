import 'dart:convert';
import 'dart:typed_data';

import 'format.dart';
import 'l10n.dart';
import 'root.dart';
import 'src/rust/api/model.dart';

/// Mocks and rewrites on the phone: the rules are kept by the core (`<filesDir>/mocks.json`, the
/// web page changes them too), so the app reads them from there and sends the whole list back
/// on every change. Unlike intercept they stay on across captures; one switch turns them all off.

/// The core's limits (mock.rs).
const mockInlineMax = 1024 * 1024;
const mockDelayMaxMs = 60000;
const mockMaxReplacements = 50;
const mockNameMax = 200;

/// A new rule: a Mock answering 200 with nothing, for any request until narrowed.
MockRule newMockRule({MockAction action = MockAction.mock}) => MockRule(
      id: 0,
      enabled: true,
      name: '',
      apps: const [],
      hosts: const [],
      methods: const [],
      httpsOnly: false,
      action: action,
      status: action == MockAction.mock ? 200 : null,
      headers: const [],
      headerOps: const [],
      queryOps: const [],
      body: MockBody(kind: MockBodyKind.keep, inline: Uint8List(0), replacements: const []),
      delayMs: 0,
      hits: 0,
    );

MockRule copyMockRule(MockRule r, {bool? enabled, MockBody? body, int? id}) => MockRule(
      id: id ?? r.id,
      enabled: enabled ?? r.enabled,
      name: r.name,
      apps: r.apps,
      hosts: r.hosts,
      path: r.path,
      methods: r.methods,
      httpsOnly: r.httpsOnly,
      query: r.query,
      action: r.action,
      status: r.status,
      headers: r.headers,
      headerOps: r.headerOps,
      method: r.method,
      newPath: r.newPath,
      queryOps: r.queryOps,
      body: body ?? r.body,
      delayMs: r.delayMs,
      hits: r.hits,
      lastHitMs: r.lastHitMs,
      shadowedBy: r.shadowedBy,
    );

MockRule copyMockRuleId(MockRule r, int id) => copyMockRule(r, id: id);

/// The switch is on and at least one rule is: what the indicator shows.
bool mocksActiveIn(MockSettings s) => s.enabled && s.rules.any((r) => r.enabled);

/// What a rule matches, in one line: "GET · api.bank.com · /v1/user…" (as an intercept rule's).
String mockRuleSummary(MockRule r) {
  final parts = <String>[
    if (r.methods.isNotEmpty) r.methods.join(', '),
    r.hosts.isEmpty ? t.interceptAnyHost : r.hosts.join(', '),
    if (r.path != null) r.path!.kind == PathMatchKind.prefix ? '${r.path!.pattern}…' : r.path!.pattern,
    if (r.query != null) '?${r.query!.name}${r.query!.value == null ? '' : '=${r.query!.value}'}',
  ];
  return parts.join(' · ');
}

/// Why an enabled rule never applies: another takes all its requests first, as the core found.
/// Null when it applies, or while the switch of all rules is off (that is said above the list).
String? mockShadowNote(MockRule r, MockSettings s) {
  if (!s.enabled || !r.enabled || r.shadowedBy == null) return null;
  final by = s.rules.where((x) => x.id == r.shadowedBy).firstOrNull;
  if (by == null) return null;
  final name = by.name.trim().isEmpty ? mockRuleSummary(by) : by.name.trim();
  return by.action == r.action ? t.mockShadowed(name) : t.mockShadowedByMock(name);
}

/// The name of an action, as the list and the editor say it.
String mockActionName(MockAction a) => switch (a) {
      MockAction.mock => t.mockActionMock,
      MockAction.rewriteResponse => t.mockActionRewriteResponse,
      MockAction.rewriteRequest => t.mockActionRewriteRequest,
    };

/// What a rule does, in a few words: "200 · file data.json (3.2 MB) · 2 s delay".
String mockRuleEffect(MockRule r) {
  const size = formatSize;
  final body = r.body;
  final parts = <String>[
    if (r.action == MockAction.mock) '${r.status ?? 200}' else if (r.status != null) '→ ${r.status}',
    if (r.action == MockAction.rewriteRequest && r.method != null) '→ ${r.method}',
    if (r.action == MockAction.rewriteRequest && r.newPath != null) '→ ${r.newPath}',
    if (r.action == MockAction.rewriteRequest && r.queryOps.isNotEmpty) t.mockParamsCount(r.queryOps.length),
    if (r.action == MockAction.mock && r.headers.isNotEmpty) t.mockHeadersCount(r.headers.length),
    if (r.action != MockAction.mock && r.headerOps.isNotEmpty) t.mockHeadersCount(r.headerOps.length),
    switch (body.kind) {
      MockBodyKind.keep => r.action == MockAction.mock ? t.mockBodyEmpty : '',
      MockBodyKind.inline => t.mockBodyInlineSize(size(body.inline.length)),
      MockBodyKind.file => body.file == null ? t.mockFileNone : t.mockBodyFileNamed(body.file!.name, size(body.file!.size.toInt())),
      MockBodyKind.findReplace => t.mockReplaceCount(body.replacements.length),
    },
    if (r.delayMs > 0) t.mockDelayShort(formatDuration(r.delayMs)),
  ];
  return parts.where((p) => p.isNotEmpty).join(' · ');
}

/// The type of the body file when a Content-Type among the headers says another one (a mock made
/// from a text answer, then given an HTML file); null when they agree or either is missing.
String? mockTypeMismatch(String? header, String? file) {
  String base(String? v) => (v ?? '').split(';').first.trim().toLowerCase();
  if (base(header).isEmpty || base(file).isEmpty || base(header) == base(file)) return null;
  return file;
}

/// Headers that cannot be set on a response: the core sets them (as for intercept's own answer).
const _lockedResponse = {
  'content-length', 'transfer-encoding', 'connection', 'keep-alive', 'proxy-connection', 'upgrade', 'te', 'trailer',
};

/// Headers a request rewrite cannot change: the length, the host and the connection's own.
const _lockedRequest = {..._lockedResponse, 'host'};

/// A header name as HTTP allows it (a token); "x-y", not "x y" or ":path".
final _token = RegExp(r"^[!#$%&'*+\-.^_`|~0-9A-Za-z]+$");

/// What is wrong with a header name for [action], if anything (an empty name is left out, not wrong).
String? mockHeaderNameError(String name, MockAction action, {bool mockHeaders = false}) {
  final n = name.trim().toLowerCase();
  if (n.isEmpty) return null;
  if (!_token.hasMatch(n)) return t.mockHeaderInvalid(name.trim());
  final locked = action == MockAction.rewriteRequest ? _lockedRequest : _lockedResponse;
  // A Mock's own headers: Content-Length is set from the body and quietly left out, so it is
  // refused here to say so.
  if (locked.contains(n)) return t.mockHeaderLocked(n);
  return null;
}

/// A value with a line break or NUL would split the header: refused.
bool mockValueBad(String value) => value.contains(RegExp('[\r\n\u0000]'));

/// A request method as a token, not CONNECT.
bool validMethod(String m) => m.isNotEmpty && m.length <= 32 && _token.hasMatch(m) && m.toUpperCase() != 'CONNECT';

/// A new path: from "/", no query, spaces or control characters (ASCII; the app percent-encodes).
/// A new path the core takes as given: from "/", only letters, digits and the URL marks the
/// core allows as they are (`-._~!$&'()*+,;=:@/%`); anything else, quotes and braces among
/// them, is percent-encoded by the author.
bool validNewPath(String p) => p.length <= 8192 && RegExp(r"^/[A-Za-z0-9\-._~!$&'()*+,;=:@/%]*$").hasMatch(p);

/// The text of an inline body, or null when it is not UTF-8 (shown as bytes then).
String? inlineText(Uint8List bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return null;
  }
}

/// The core's errors for a rule are in English ("Rule 3: the delay is longer than 60 s"); the
/// rule's number goes (the editor shows one rule) and the known ones are translated.
String mockErrorText(Object e) => t.mockError(coreErrorText(e).replaceFirst(RegExp(r'^Rule \d+: '), ''));

/// Which of a rule's settings can never let it apply, as warnings for the editor: apps outside
/// the captured ones, only HttpSapsan itself.
List<String> mockRuleWarnings({required List<String> apps, required List<String> capturedApps, required List<String> bypassed}) {
  final out = <String>[];
  const own = rootBuild ? 'io.github.flesh91.httpsapsan' : 'io.github.flesh91.httpsapsan.play';
  if (apps.isNotEmpty && apps.every((a) => a == own)) out.add(t.mockWarnOwnApp);
  if (capturedApps.isNotEmpty && apps.isNotEmpty && !apps.any(capturedApps.contains) && !apps.every((a) => a == own)) {
    out.add(t.mockWarnNotCaptured);
  }
  if (bypassed.isNotEmpty) out.add(t.mockWarnBypass(bypassed.join(', ')));
  return out;
}

/// The core's reason a matching rule was not applied, in words.
String mockSkipReason(String reason) => switch (reason) {
      'body_too_large' => t.mockSkipTooLarge,
      'body_slow' => t.mockSkipSlow,
      'streaming' => t.mockSkipStreaming,
      'undecodable' => t.mockSkipUndecodable,
      'file_missing' => t.mockSkipFileMissing,
      'client_body' => t.mockSkipClientBody,
      'bad_url' => t.mockSkipBadUrl,
      _ => reason,
    };

/// The rules that changed a flow, as the list's tag: "Mock" when a mock answered, "Rewritten"
/// for a rewrite only; null for none.
String? mockTag(MockMark? m) {
  if (m == null) return null;
  if (m.mockRule != null) return t.mockTag;
  if (m.requestRule != null || m.responseRule != null) return t.rewrittenTag;
  return null;
}

/// A header or query change in words: "Set", "Add", "Remove".
String mockOpName(MockOpKind k) => switch (k) {
      MockOpKind.set_ => t.mockOpSet,
      MockOpKind.add => t.mockOpAdd,
      MockOpKind.remove => t.mockOpRemove,
    };
