import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../host.dart';
import '../intercept.dart';
import '../l10n.dart';
import '../main.dart';
import '../mock.dart';
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart';
import '../widgets/common.dart';
import '../widgets/format_json.dart';
import '../widgets/highlight.dart';
import '../widgets/leave_guard.dart';
import '../widgets/undo_bar.dart';
import 'intercept.dart';

/// Mocks and rewrites on the phone: the switch for all of them, the rules in their order (the
/// first matching rule of each action applies), the editor, export and import, and a mock made
/// from a captured response. The core keeps the rules; see mock.dart.

void openMocks(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MocksScreen()));

/// The colour of what mock rules did: a cyan (gold in the warm theme), apart from the status
/// colours and intercept's amber (violet is PATCH's).
Color mockColor(BuildContext context) => Theme.of(context).colorScheme.tertiary;

/// The icon of mocks everywhere: masks, as the app takes the answer for the server's. Not the
/// find-and-replace one: its magnifier reads as a search, beside the real one in the header.
const mocksIcon = Icons.theater_comedy_outlined;

/// The icon of an action.
IconData mockActionIcon(MockAction a) => switch (a) {
  MockAction.mock => Icons.reply_outlined,
  MockAction.rewriteResponse => Icons.south_west,
  MockAction.rewriteRequest => Icons.north_east,
};

/// A small mark in a section's header while mocks are active, so they are not forgotten (they
/// stay on across captures). A tap opens the rules.
class MocksIndicator extends StatelessWidget {
  const MocksIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    if (!capture.mocksActive) return const SizedBox.shrink();
    final n = capture.mocks.rules.where((r) => r.enabled).length;
    return IconButton(
      key: const ValueKey('mocks-indicator'),
      tooltip: t.mocksActiveTooltip(n),
      icon: Icon(mocksIcon, color: mockColor(context)),
      onPressed: () => openMocks(context),
    );
  }
}

/// "Create a mock from this response": the core makes a draft of the flow's response (its
/// host, method, path, status, headers and decoded body), the editor opens on it.
Future<void> createMockFromFlow(BuildContext context, int flowId) async {
  final nav = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final draft = await core.mockRuleFromFlow(flowId: flowId);
    await nav.push(MaterialPageRoute(builder: (_) => MockRuleScreen(rule: draft, isNew: true)));
  } catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mockErrorText(e))));
  }
}

/// Opens rule [id] in the editor, or says it is gone. The rule is read from the core first: the
/// web page may have changed it since the list was drawn.
Future<void> openMockRule(BuildContext context, int id) async {
  final nav = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final rule = await capture.freshMockRule(id);
  if (rule == null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.mockRuleGone(id))));
    return;
  }
  await nav.push(MaterialPageRoute(builder: (_) => MockRuleScreen(rule: rule)));
}

/// The rules screen: the switch, the list (drag to reorder), Add, export and import.
class MocksScreen extends StatefulWidget {
  const MocksScreen({super.key});

  @override
  State<MocksScreen> createState() => _MocksScreenState();
}

class _MocksScreenState extends State<MocksScreen> {
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    unawaited(capture.refreshMocks());
    // The counters move while the screen is open.
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => capture.refreshMocks());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _edit([MockRule? rule]) async {
    if (rule == null) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MockRuleScreen()));
      return;
    }
    await openMockRule(context, rule.id);
  }

  void _say(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _run(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      if (mounted) _say(mockErrorText(e));
    }
  }

  Future<void> _export() => _run(() async {
    final json = await core.mockExport();
    final path = await Host.saveFile('httpsapsan-mocks.json', Uint8List.fromList(utf8.encode(json)));
    if (mounted) _say(t.savedTo(path));
  });

  Future<void> _import() => _run(() async {
    final picked = await Host.pickFile();
    if (picked == null || !mounted) return;
    String json;
    try {
      json = utf8.decode(picked.bytes);
    } on FormatException {
      _say(t.mockImportNotJson);
      return;
    }
    final replace = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        key: const ValueKey('mocks-import-dialog'),
        title: Text(t.mockImportTitle),
        content: Text(t.mockImportText(picked.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: Text(t.cancel)),
          TextButton(
            key: const ValueKey('mocks-import-replace'),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(t.mockImportReplace),
          ),
          FilledButton(
            key: const ValueKey('mocks-import-append'),
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(t.mockImportAppend),
          ),
        ],
      ),
    );
    if (replace == null || !mounted) return;
    final r = await capture.importMocks(json, replace: replace);
    if (!mounted) return;
    if (r.missingFiles.isEmpty) {
      _say(t.mockImported(r.added));
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        key: const ValueKey('mocks-import-missing'),
        title: Text(t.mockImported(r.added)),
        content: Text(t.mockImportMissing(r.missingFiles.length)),
        actions: [FilledButton(onPressed: () => Navigator.pop(dialog), child: Text(t.mockGotIt))],
      ),
    );
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: capture,
    builder: (context, _) {
      final m = capture.mocks;
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;
      final active = capture.mocksActive;
      final on = m.rules.where((r) => r.enabled).length;
      return Scaffold(
        appBar: AppBar(
          title: screenTitle(t.mocksTitle),
          actions: [
            PopupMenuButton<String>(
              key: const ValueKey('mocks-menu'),
              onSelected: (v) {
                switch (v) {
                  case 'export':
                    _export();
                  case 'import':
                    _import();
                  case 'reset':
                    _run(() => capture.resetMockHits());
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'export', enabled: m.rules.isNotEmpty, child: Text(t.mockExport)),
                PopupMenuItem(value: 'import', child: Text(t.mockImport)),
                PopupMenuItem(value: 'reset', enabled: m.rules.any((r) => r.hits > 0), child: Text(t.mockResetHits)),
              ],
            ),
          ],
        ),
        body: ReorderableListView.builder(
          padding: clearOfNavBar(context, const EdgeInsets.fromLTRB(10, 8, 10, 32)),
          buildDefaultDragHandles: false,
          itemCount: m.rules.length,
          onReorderItem: (from, to) => _run(() => capture.moveMockRule(from, to)),
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: SwitchListTile(
                  key: const ValueKey('mocks-switch'),
                  secondary: Icon(mocksIcon, color: active ? mockColor(context) : null),
                  title: Text(t.mocksToggle),
                  subtitle: Text(m.enabled ? (on == 0 ? t.mocksOnNoRules : t.mocksOnText(on)) : t.mocksOffText),
                  value: m.enabled,
                  onChanged: (v) => _run(() => capture.setMocksEnabled(v)),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Note(icon: Icons.all_inclusive, text: t.mocksStayOnNote),
                      const SizedBox(height: 10),
                      _Note(icon: Icons.low_priority, text: t.mocksOrderNote),
                      const SizedBox(height: 10),
                      _Note(icon: Icons.lock_outline, text: t.mocksBypassNote),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 16, 6, 6),
                child: Text(t.mocksRules, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              ),
              if (m.rules.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                  child: Text(t.mocksNoRules, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                ),
            ],
          ),
          itemBuilder: (context, i) => _MockRuleTile(
            key: ValueKey('mock-rule-${m.rules[i].id}'),
            rule: m.rules[i],
            index: i,
            dim: !m.enabled,
            shadow: mockShadowNote(m.rules[i], m),
            onTap: () => _edit(m.rules[i]),
            onSwitch: (v) => _run(() => capture.setMockRuleEnabled(m.rules[i].id, v)),
          ),
          footer: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
              child: FilledButton.tonalIcon(
                key: const ValueKey('mocks-add-rule'),
                onPressed: _edit,
                icon: const Icon(Icons.add),
                label: Text(t.mockAddRule),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color ?? theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
      ],
    );
  }
}

/// One rule in the list: its action, what it matches and does, how often it applied, its
/// switch and the handle to drag it.
class _MockRuleTile extends StatelessWidget {
  const _MockRuleTile({super.key, required this.rule, required this.index, required this.dim, this.shadow, required this.onTap, required this.onSwitch});
  final MockRule rule;
  final int index;

  /// The switch of all rules is off: shown greyed.
  final bool dim;

  /// Why the rule never applies although it is on.
  final String? shadow;
  final VoidCallback onTap;
  final ValueChanged<bool> onSwitch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final r = rule;
    final live = r.enabled && !dim;
    final effect = mockRuleEffect(r);
    final hits = r.hits.toInt();
    final title = r.name.trim().isEmpty ? mockRuleSummary(r) : r.name.trim();
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.base),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(
            children: [
              Icon(mockActionIcon(r.action), color: live ? mockColor(context) : scheme.outline),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: (r.name.trim().isEmpty ? plain.copyWith(fontSize: 13.5) : theme.textTheme.titleSmall)?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: r.enabled ? scheme.onSurface : scheme.outline,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        mockActionName(r.action),
                        if (r.apps.isNotEmpty) r.apps.join(', '),
                        if (r.name.trim().isNotEmpty) mockRuleSummary(r),
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    if (effect.isNotEmpty)
                      Text(
                        effect,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    Text(
                      hits == 0
                          ? t.mockNeverApplied
                          : '${t.mockApplied(hits)}${r.lastHitMs == null ? '' : ' · ${formatTime(r.lastHitMs!.toInt()).split('.').first}'}',
                      style: theme.textTheme.bodySmall?.copyWith(color: hits > 0 && live ? mockColor(context) : scheme.outline),
                    ),
                    if (shadow != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: _Note(icon: Icons.warning_amber_rounded, text: shadow!, color: statusClassColor(context, '3xx')),
                      ),
                  ],
                ),
              ),
              Switch(key: ValueKey('mock-rule-switch-${r.id}'), value: r.enabled, onChanged: onSwitch),
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Icon(Icons.drag_handle, key: ValueKey('mock-rule-drag-${r.id}'), color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A header (or query parameter) row of the editor.
class _Row {
  _Row({this.kind = MockOpKind.set_, String name = '', String value = ''})
    : name = TextEditingController(text: name),
      value = TextEditingController(text: value);
  MockOpKind kind;
  final TextEditingController name;
  final TextEditingController value;

  void dispose() {
    name.dispose();
    value.dispose();
  }
}

/// A find and replace pair of the editor.
class _Pair {
  _Pair({String find = '', String replace = '', this.regex = false, this.ignoreCase = false})
    : find = TextEditingController(text: find),
      replace = TextEditingController(text: replace);
  final TextEditingController find;
  final TextEditingController replace;
  bool regex;
  bool ignoreCase;

  void dispose() {
    find.dispose();
    replace.dispose();
  }
}

/// Adds or edits a mock rule: its action, what it matches (as an intercept rule), what it
/// changes, the delay.
class MockRuleScreen extends StatefulWidget {
  const MockRuleScreen({super.key, this.rule, this.isNew = false});

  /// The rule edited; null for a new one. With [isNew] a draft (from a captured response) that
  /// is added when saved.
  final MockRule? rule;
  final bool isNew;

  @override
  State<MockRuleScreen> createState() => _MockRuleScreenState();
}

class _MockRuleScreenState extends State<MockRuleScreen> {
  late final MockRule _base = widget.rule ?? newMockRule();
  bool get _new => widget.rule == null || widget.isNew;

  late MockAction _action = _base.action;
  late final _name = TextEditingController(text: _base.name);
  late final _target = RuleTarget(
    apps: _base.apps,
    hosts: _base.hosts,
    path: _base.path,
    methods: _base.methods,
    httpsOnly: _base.httpsOnly,
  );
  late final _queryName = TextEditingController(text: _base.query?.name ?? '');
  late final _queryValue = TextEditingController(text: _base.query?.value ?? '');

  late final _status = TextEditingController(text: _base.status?.toString() ?? '');
  late final List<_Row> _headers = [for (final h in _base.headers) _Row(name: h.name, value: h.value)];
  late final List<_Row> _ops = [for (final o in _base.headerOps) _Row(kind: o.kind, name: o.name, value: o.value)];
  late String? _method = _base.method;
  late final _newPath = TextEditingController(text: _base.newPath ?? '');
  late final List<_Row> _queryOps = [for (final o in _base.queryOps) _Row(kind: o.kind, name: o.name, value: o.value)];

  late MockBodyKind _bodyKind = _base.body.kind;
  late final String? _inlineAsText = inlineText(_base.body.inline);

  /// An inline body that is not UTF-8 text: kept byte for byte until it is cleared.
  late Uint8List? _binary = _inlineAsText == null ? _base.body.inline : null;
  late final _inline = CodeTextController(text: _inlineAsText ?? '', contentType: _contentType);
  late MockFileRef? _file = _base.body.file;
  late final List<_Pair> _pairs = [
    for (final p in _base.body.replacements) _Pair(find: p.find, replace: p.replace, regex: p.regex, ignoreCase: p.ignoreCase),
  ];
  late int _delayMs = _base.delayMs.clamp(0, mockDelayMaxMs);

  bool _picking = false;
  bool _saving = false;

  /// The status was typed (not the 200 a Mock starts with).
  late bool _statusTouched = _base.action != MockAction.mock || _base.status != 200;

  /// The core's error for the rule as it was last saved.
  String? _error;

  /// Bypass patterns the hosts hit (the rule never applies there), for the hosts last checked.
  List<String> _bypassed = const [];
  String _bypassFor = '\u0000';
  Timer? _bypassTimer;

  @override
  void initState() {
    super.initState();
    _target
      ..addListener(_targetChanged)
      ..loadLabels();
    if (_bodyKind == MockBodyKind.keep && _action == MockAction.mock && _base.body.inline.isNotEmpty) _bodyKind = MockBodyKind.inline;
    _checkBypass();
    _opened = _state;
  }

  /// What is set here, to compare with how it opened; rows with nothing in them are no change.
  List<Object?> get _state => [
    _action,
    _name.text,
    ..._target.state,
    _queryName.text,
    _queryValue.text,
    _status.text,
    for (final rows in [_headers, _ops, _queryOps]) ...[
      for (final r in rows)
        if (r.name.text.isNotEmpty || r.value.text.isNotEmpty) (r.kind, r.name.text, r.value.text),
      null,
    ],
    _method,
    _newPath.text,
    _bodyKind,
    _binary,
    _inline.text,
    _file,
    for (final p in _pairs)
      if (p.find.text.isNotEmpty || p.replace.text.isNotEmpty) (p.find.text, p.replace.text, p.regex, p.ignoreCase),
    _delayMs,
  ];
  late final List<Object?> _opened;

  void _targetChanged() {
    if (!mounted) return;
    setState(() {});
    _bypassTimer?.cancel();
    _bypassTimer = Timer(const Duration(milliseconds: 300), _checkBypass);
  }

  Future<void> _checkBypass() async {
    final hosts = _target.hostList;
    final key = hosts.join(',');
    if (key == _bypassFor) return;
    _bypassFor = key;
    try {
      final hit = hosts.isEmpty ? const <String>[] : await core.mockBypassConflicts(hosts: hosts);
      if (mounted && key == _bypassFor) setState(() => _bypassed = hit);
    } catch (_) {}
  }

  @override
  void dispose() {
    _bypassTimer?.cancel();
    _target.dispose();
    for (final c in [_name, _queryName, _queryValue, _status, _newPath, _inline]) {
      c.dispose();
    }
    for (final r in [..._headers, ..._ops, ..._queryOps]) {
      r.dispose();
    }
    for (final p in _pairs) {
      p.dispose();
    }
    super.dispose();
  }

  void _changed() => setState(() => _error = null);

  /// The Content-Type the body goes out with, for the highlighting.
  String _contentType() {
    if (_action == MockAction.mock) {
      for (final h in _headers) {
        if (h.name.text.trim().toLowerCase() == 'content-type') return h.value.text;
      }
    } else {
      for (final o in _ops) {
        if (o.kind != MockOpKind.remove && o.name.text.trim().toLowerCase() == 'content-type') return o.value.text;
      }
    }
    return _file?.mime ?? '';
  }

  // ---------------------------------------------------------------- checks

  bool get _mock => _action == MockAction.mock;

  /// The Content-Type row among a mock's headers.
  _Row? get _typeRow => _headers.where((r) => r.name.text.trim().toLowerCase() == 'content-type').firstOrNull;

  String? get _statusError {
    final s = _status.text.trim();
    if (s.isEmpty) return null;
    final n = int.tryParse(s);
    return n == null || n < 200 || n > 599 ? t.mockStatusRange : null;
  }

  String? _rowError(_Row r, {required bool query}) {
    if (r.name.text.trim().isEmpty) return null;
    if (query) {
      return r.name.text.contains(RegExp(r'[\x00-\x1f\x7f]')) || r.value.text.contains(RegExp(r'[\x00-\x1f\x7f]'))
          ? t.mockQueryInvalid
          : null;
    }
    return mockHeaderNameError(r.name.text, _action) ??
        (r.kind != MockOpKind.remove && mockValueBad(r.value.text) ? t.mockValueBreak : null);
  }

  String? get _methodError => _method == null || validMethod(_method!) ? null : t.mockMethodInvalid;

  String? get _newPathError {
    final p = _newPath.text.trim();
    return p.isEmpty || validNewPath(p) ? null : t.mockNewPathInvalid;
  }

  String? get _queryMatchError => _queryName.text.trim().isEmpty && _queryValue.text.trim().isNotEmpty ? t.mockQueryNameNeeded : null;

  int get _inlineBytes => _binary?.length ?? utf8.encode(_inline.text).length;

  String? get _bodyError => switch (_bodyKind) {
    MockBodyKind.inline => _inlineBytes > mockInlineMax ? t.mockInlineTooLarge : null,
    MockBodyKind.file => _file == null ? t.mockFileNone : null,
    MockBodyKind.findReplace =>
      !_pairs.any((p) => p.find.text.isNotEmpty)
          ? t.mockFindEmpty
          : _pairs.length > mockMaxReplacements
          ? t.mockTooManyPairs(mockMaxReplacements)
          : null,
    MockBodyKind.keep => null,
  };

  bool get _valid =>
      _target.valid &&
      _statusError == null &&
      _queryMatchError == null &&
      _bodyError == null &&
      (_mock ? _headers.every((r) => _rowError(r, query: false) == null) : _ops.every((r) => _rowError(r, query: false) == null)) &&
      (_action != MockAction.rewriteRequest ||
          (_methodError == null && _newPathError == null && _queryOps.every((r) => _rowError(r, query: true) == null)));

  // ---------------------------------------------------------------- the rule

  MockRule _build() {
    final status = int.tryParse(_status.text.trim());
    List<MockOp> ops(List<_Row> rows) => [
      for (final r in rows)
        if (r.name.text.trim().isNotEmpty)
          MockOp(kind: r.kind, name: r.name.text.trim(), value: r.kind == MockOpKind.remove ? '' : r.value.text),
    ];
    final kind = _mock && _bodyKind == MockBodyKind.findReplace ? MockBodyKind.keep : _bodyKind;
    final body = MockBody(
      kind: kind,
      inline: kind == MockBodyKind.inline ? (_binary ?? Uint8List.fromList(utf8.encode(_inline.text))) : Uint8List(0),
      file: kind == MockBodyKind.file ? _file : null,
      replacements: kind == MockBodyKind.findReplace
          ? [
              for (final p in _pairs)
                if (p.find.text.isNotEmpty)
                  MockReplace(find: p.find.text, replace: p.replace.text, regex: p.regex, ignoreCase: p.ignoreCase),
            ]
          : const [],
    );
    final qn = _queryName.text.trim();
    final qv = _queryValue.text.trim();
    return MockRule(
      id: _new ? 0 : _base.id,
      enabled: _base.enabled,
      name: _name.text.trim(),
      apps: _target.appList,
      hosts: _target.hostList,
      path: _target.pathMatch,
      methods: _target.methodList,
      httpsOnly: _target.httpsOnly,
      query: qn.isEmpty ? null : QueryMatch(name: qn, value: qv.isEmpty ? null : qv),
      action: _action,
      status: _action == MockAction.rewriteRequest ? null : status,
      headers: _mock
          ? [
              for (final r in _headers)
                if (r.name.text.trim().isNotEmpty) Header(name: r.name.text.trim(), value: r.value.text),
            ]
          : const [],
      headerOps: _mock ? const [] : ops(_ops),
      method: _action == MockAction.rewriteRequest ? _method : null,
      newPath: _action == MockAction.rewriteRequest && _newPath.text.trim().isNotEmpty ? _newPath.text.trim() : null,
      queryOps: _action == MockAction.rewriteRequest ? ops(_queryOps) : const [],
      body: body,
      delayMs: _delayMs,
      hits: _base.hits,
      lastHitMs: _base.lastHitMs,
    );
  }

  Future<void> _save() async {
    if (!_valid || _saving) return;
    // Typed but not added with "+": without it the rule would be for every app.
    _target.addPackage();
    setState(() => _saving = true);
    final rule = _build();
    try {
      final problem = await core.mockValidateRule(rule: rule);
      if (problem != null) {
        if (mounted) setState(() => _error = mockErrorText(problem));
        return;
      }
      await capture.saveMockRule(rule);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = mockErrorText(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final rule = widget.rule!;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final file = rule.body.kind == MockBodyKind.file && rule.body.file != null;
    // Its body file goes with it at once: no Undo, so ask first.
    if (file) {
      final go = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          key: const ValueKey('mock-delete-confirm'),
          title: Text(t.mockDeleteTitle),
          content: Text(t.mockDeleteFileText(rule.body.file!.name)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(t.cancel)),
            FilledButton(
              key: const ValueKey('mock-delete-yes'),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(t.mockDeleteRule),
            ),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }
    setState(() => _saving = true);
    try {
      final at = await capture.deleteMockRule(rule.id);
      if (!mounted) return;
      nav.pop();
      if (at < 0) return;
      unawaited(showUndo(
          messenger,
          SnackBar(
            content: Text(t.mockRuleDeleted),
            // With an action it would stay until it is dismissed.
            persist: false,
            action: file ? null : SnackBarAction(label: t.undo, onPressed: () => capture.restoreMockRule(rule, at)),
          ),
        ));
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = mockErrorText(e);
          _saving = false;
        });
      }
    }
  }

  Future<void> _pickFile() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final m = await Host.copyPickedFile();
      if (m == null) return;
      final f = await core.mockAdoptFile(path: m['path'] as String, name: (m['name'] as String?) ?? 'file', mime: m['mime'] as String?);
      if (mounted) {
        setState(() {
          _file = f;
          _bodyKind = MockBodyKind.file;
          _error = null;
        });
      }
    } on PlatformException catch (e) {
      if (mounted) {
        setState(
          () => _error = switch (e.code) {
            'too_large' => t.mockFileTooLarge,
            'no_space' => t.mockFilesFull,
            _ => t.mockFileFailed(e.message ?? e.code),
          },
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = mockErrorText(e));
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _setAction(MockAction a) {
    setState(() {
      _action = a;
      _error = null;
      if (a == MockAction.mock && _bodyKind == MockBodyKind.findReplace) _bodyKind = MockBodyKind.keep;
      // A Mock answers 200 unless told otherwise; a rewrite keeps the server's status unless
      // told. The 200 put in for a Mock goes when the rule becomes a rewrite.
      if (a == MockAction.mock && _status.text.trim().isEmpty) {
        _status.text = '200';
        _statusTouched = false;
      } else if (a != MockAction.mock && !_statusTouched && _status.text.trim() == '200') {
        _status.text = '';
      }
    });
  }

  // ---------------------------------------------------------------- the screen

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget label(String text, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          ),
          ?trailing,
        ],
      ),
    );
    Widget card(List<Widget> children, {Key? key}) => Card(
      key: key,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
    Widget hint(String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
    );
    final warnings = mockRuleWarnings(apps: _target.appList, capturedApps: capture.settings.onlyApps, bypassed: _bypassed);
    final warn = statusClassColor(context, '3xx');
    final matchesAnything =
        _target.hostList.isEmpty &&
        _target.appList.isEmpty &&
        // Saved with the rule, without "+" too.
        _target.package.text.trim().isEmpty &&
        _target.pathMatch == null &&
        _queryName.text.trim().isEmpty;
    // Being saved or deleted it is on its way out: "back" asks nothing then.
    return LeaveGuard(changed: () => !_saving && !listEquals(_state, _opened), child: Scaffold(
      appBar: AppBar(
        title: screenTitle(_new ? t.mockNewRule : t.mockEditRule),
        actions: [
          if (!_new)
            IconButton(
              key: const ValueKey('mock-rule-delete'),
              tooltip: t.mockDeleteRule,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
        children: [
          if (warnings.isNotEmpty || !capture.mocks.enabled)
            Card(
              key: const ValueKey('mock-rule-warnings'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, w) in [if (!capture.mocks.enabled) t.mockWarnSwitchOff, ...warnings].indexed) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _Note(icon: Icons.warning_amber_rounded, text: w, color: warn),
                    ],
                  ],
                ),
              ),
            ),
          // Radio rows, as the intercept rule's: the labels run long in some languages.
          Card(
            child: RadioGroup<MockAction>(
              groupValue: _action,
              onChanged: (v) {
                if (v != null) _setAction(v);
              },
              child: Column(
                children: [
                  for (final (a, text) in [
                    (MockAction.mock, t.mockActionMockText),
                    (MockAction.rewriteResponse, t.mockActionRewriteResponseText),
                    (MockAction.rewriteRequest, t.mockActionRewriteRequestText),
                  ])
                    RadioListTile<MockAction>(
                      key: ValueKey('mock-action-${a.name}'),
                      value: a,
                      title: Text(mockActionName(a)),
                      subtitle: Text(text),
                      secondary: Icon(mockActionIcon(a)),
                    ),
                ],
              ),
            ),
          ),
          card([
            label(t.mockName),
            TextField(
              key: const ValueKey('mock-name'),
              controller: _name,
              maxLength: mockNameMax,
              onChanged: (_) => _changed(),
              decoration: InputDecoration(hintText: t.mockNameHint, isDense: true, counterText: ''),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
            child: Text(t.mockMatchHeading, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
          RuleTargetCards(
            target: _target,
            keyPrefix: 'mock',
            httpsOnlyText: t.mockHttpsOnlyText,
            extra: [
              card([
                label(t.mockQueryMatch),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('mock-query-name'),
                        controller: _queryName,
                        autocorrect: false,
                        style: plain.copyWith(fontSize: 14, color: scheme.onSurface),
                        onChanged: (_) => _changed(),
                        decoration: InputDecoration(hintText: t.name, isDense: true, errorText: _queryMatchError, errorMaxLines: 3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('mock-query-value'),
                        controller: _queryValue,
                        autocorrect: false,
                        style: plain.copyWith(fontSize: 14, color: scheme.onSurface),
                        onChanged: (_) => _changed(),
                        decoration: InputDecoration(hintText: t.value, isDense: true),
                      ),
                    ),
                  ],
                ),
                hint(t.mockQueryMatchHelp),
              ]),
            ],
          ),
          if (matchesAnything)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
              child: _Note(icon: Icons.info_outline, text: t.mockMatchesAll),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
            child: Text(
              _action == MockAction.rewriteRequest ? t.mockRequestHeading : t.mockResponseHeading,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (_action != MockAction.rewriteRequest)
            card([
              label(t.mockStatus),
              TextField(
                key: const ValueKey('mock-status'),
                controller: _status,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                style: plain.copyWith(fontSize: 14, color: scheme.onSurface),
                onChanged: (_) {
                  _statusTouched = true;
                  _changed();
                },
                decoration: InputDecoration(
                  isDense: true,
                  hintText: _mock ? '200' : t.mockStatusKeep,
                  helperText: _mock ? t.mockStatusHelpMock : t.mockStatusHelpRewrite,
                  helperMaxLines: 3,
                  errorText: _statusError,
                ),
              ),
            ]),
          if (_action == MockAction.rewriteRequest) ...[
            card([
              label(t.mockMethod),
              DropdownButton<String?>(
                key: const ValueKey('mock-method'),
                isExpanded: true,
                value: _method,
                items: [
                  DropdownMenuItem<String?>(value: null, child: Text(t.mockKeep)),
                  for (final m in {...interceptMethods, ?_method})
                    DropdownMenuItem<String?>(
                      value: m,
                      child: Text(
                        m,
                        style: plain.copyWith(color: methodColor(context, m), fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _method = v;
                  _error = null;
                }),
              ),
              if (_methodError != null) Text(_methodError!, style: theme.textTheme.bodySmall?.copyWith(color: scheme.error)),
            ]),
            card([
              label(t.mockNewPath),
              TextField(
                key: const ValueKey('mock-new-path'),
                controller: _newPath,
                keyboardType: TextInputType.url,
                autocorrect: false,
                style: plain.copyWith(fontSize: 14, color: scheme.onSurface),
                onChanged: (_) => _changed(),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: t.mockKeep,
                  helperText: t.mockNewPathHelp,
                  helperMaxLines: 3,
                  errorText: _newPathError,
                  errorMaxLines: 3,
                ),
              ),
            ]),
            card([label(t.mockQueryOps), _rows(_queryOps, ops: true, query: true, keyPrefix: 'mock-qop')]),
          ],
          card([
            label(_mock ? t.mockHeaders : t.mockHeaderOps),
            if (_mock)
              _rows(_headers, ops: false, query: false, keyPrefix: 'mock-header')
            else
              _rows(_ops, ops: true, query: false, keyPrefix: 'mock-op'),
            if (_mock) hint(t.mockHeadersHelp),
          ]),
          _bodyCard(context, card, label, hint),
          card([
            label(
              t.mockDelay,
              trailing: Text(
                _delayMs == 0 ? t.mockNoDelay : formatDuration(_delayMs),
                style: plain.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: scheme.onSurface),
              ),
            ),
            Slider(
              key: const ValueKey('mock-delay'),
              min: 0,
              max: mockDelayMaxMs.toDouble(),
              divisions: mockDelayMaxMs ~/ 500,
              value: _delayMs.toDouble(),
              label: formatDuration(_delayMs),
              onChanged: (v) => setState(() => _delayMs = (v / 500).round() * 500),
            ),
            hint(t.mockDelayHelp),
          ]),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Beside the button: on top of the long list nobody would see it.
              if (_error != null)
                Card(
                  key: const ValueKey('mock-rule-error'),
                  margin: const EdgeInsets.only(bottom: 8),
                  color: scheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    // An error in a pattern takes many lines: the button stays on the screen.
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.25),
                      child: SingleChildScrollView(child: _Note(icon: Icons.error_outline, text: _error!, color: scheme.onErrorContainer)),
                    ),
                  ),
                ),
              FilledButton(
                key: const ValueKey('mock-rule-save'),
                onPressed: _valid && !_saving ? _save : null,
                child: Text(t.interceptSave),
              ),
            ],
          ),
        ),
      ),
    ));
  }

  /// A list of header (or query) rows: with [ops] each has Set / Add / Remove.
  Widget _rows(List<_Row> rows, {required bool ops, required bool query, required String keyPrefix}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, r) in rows.indexed) _row(rows, i, r, ops: ops, query: query, keyPrefix: keyPrefix),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: ValueKey('$keyPrefix-add'),
            onPressed: () => setState(() => rows.add(_Row())),
            icon: const Icon(Icons.add, size: 18),
            label: Text(query ? t.mockAddParam : t.mockAddHeader),
          ),
        ),
      ],
    );
  }

  Widget _row(List<_Row> rows, int i, _Row r, {required bool ops, required bool query, required String keyPrefix}) {
    final scheme = Theme.of(context).colorScheme;
    Widget name() => TextField(
      key: ValueKey('$keyPrefix-name-$i'),
      controller: r.name,
      autocorrect: false,
      style: mono.copyWith(fontSize: 13.5, color: scheme.onSurface),
      onChanged: (_) => _changed(),
      decoration: InputDecoration(isDense: true, hintText: t.name),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // The kind on a line of its own: its words run long at large text sizes.
              Expanded(
                child: ops
                    ? DropdownButton<MockOpKind>(
                        key: ValueKey('$keyPrefix-kind-$i'),
                        value: r.kind,
                        isDense: true,
                        isExpanded: true,
                        underline: const SizedBox(),
                        items: [
                          for (final k in MockOpKind.values)
                            DropdownMenuItem(
                              value: k,
                              child: Text(mockOpName(k), overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (v) => setState(() {
                          r.kind = v ?? r.kind;
                          _error = null;
                        }),
                      )
                    : name(),
              ),
              IconButton(
                key: ValueKey('$keyPrefix-remove-$i'),
                tooltip: t.mockRemoveRow,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => setState(() {
                  rows.removeAt(i).dispose();
                  _error = null;
                }),
              ),
            ],
          ),
          if (ops) name(),
          if (!ops || r.kind != MockOpKind.remove) ...[
            const SizedBox(height: 4),
            TextField(
              key: ValueKey('$keyPrefix-value-$i'),
              controller: r.value,
              autocorrect: false,
              minLines: 1,
              maxLines: 4,
              style: mono.copyWith(fontSize: 13.5, color: scheme.onSurface),
              onChanged: (_) => _changed(),
              decoration: InputDecoration(isDense: true, hintText: t.value),
            ),
          ],
          if (_rowError(r, query: query) ?? (r.name.text.trim().isEmpty && r.value.text.isNotEmpty ? t.rowNoName : null) case final e?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(e, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.error)),
            ),
        ],
      ),
    );
  }

  Widget _bodyCard(
    BuildContext context,
    Widget Function(List<Widget>, {Key? key}) card,
    Widget Function(String, {Widget? trailing}) label,
    Widget Function(String) hint,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final kinds = [
      (MockBodyKind.keep, _mock ? t.mockBodyNone : t.mockKeep),
      (MockBodyKind.inline, t.mockBodyInline),
      (MockBodyKind.file, t.mockBodyFile),
      if (!_mock) (MockBodyKind.findReplace, t.mockBodyFindReplace),
    ];
    return card(key: const ValueKey('mock-body'), [
      label(t.body),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final (k, text) in kinds)
            ChoiceChip(
              key: ValueKey('mock-body-${k.name}'),
              label: Text(text),
              selected: _bodyKind == k,
              onSelected: (_) => setState(() {
                _bodyKind = k;
                _error = null;
              }),
            ),
        ],
      ),
      const SizedBox(height: 10),
      ...switch (_bodyKind) {
        MockBodyKind.keep => [hint(_mock ? t.mockBodyNoneHelp : t.mockBodyKeepHelp)],
        MockBodyKind.inline => [
          if (_binary != null)
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.memory),
                title: Text(t.mockBodyBinary(formatSize(_binary!.length))),
                trailing: TextButton(
                  key: const ValueKey('mock-body-clear-binary'),
                  onPressed: () => setState(() => _binary = null),
                  child: Text(t.mockClear),
                ),
              ),
            )
          else ...[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FormatJsonButton(body: _inline, onChanged: _changed),
            ),
            TextField(
              key: const ValueKey('mock-body-inline'),
              controller: _inline,
              style: mono.copyWith(fontSize: 12.5, color: scheme.onSurface, fontFeatures: exactCharacters),
              maxLines: 16,
              minLines: 6,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.multiline,
              onChanged: (_) => _changed(),
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: _action == MockAction.rewriteRequest ? t.bodyHint : t.mockResponseBodyHint,
                errorText: _bodyError,
                errorMaxLines: 3,
              ),
            ),
            hint(t.mockInlineHelp(formatSize(_inlineBytes))),
          ],
        ],
        MockBodyKind.file => [
          if (_file != null)
            Card(
              key: const ValueKey('mock-body-file-card'),
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.insert_drive_file_outlined),
                title: Text(_file!.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text([formatSize(_file!.size.toInt()), ?_file!.mime].join(' · ')),
                trailing: IconButton(
                  key: const ValueKey('mock-body-file-remove'),
                  tooltip: t.mockClear,
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _file = null),
                ),
              ),
            )
          else
            Text(t.mockFileNone, style: theme.textTheme.bodySmall?.copyWith(color: scheme.error)),
          if (_typeRow case final row? when _mock)
            if (mockTypeMismatch(row.value.text, _file?.mime) case final type?)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('mock-file-type'),
                  onPressed: () => setState(() => row.value.text = type),
                  icon: const Icon(Icons.sell_outlined, size: 18),
                  label: Text(t.mockUseFileType(type)),
                ),
              ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              key: const ValueKey('mock-body-pick'),
              onPressed: _picking ? null : _pickFile,
              icon: _picking
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.upload_file, size: 18),
              label: Text(_file == null ? t.mockPickFile : t.mockReplaceFile),
            ),
          ),
          hint(t.mockFileHelp),
        ],
        MockBodyKind.findReplace => [
          for (final (i, p) in _pairs.indexed) _pairEditor(i, p),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('mock-pair-add'),
              onPressed: _pairs.length >= mockMaxReplacements ? null : () => setState(() => _pairs.add(_Pair())),
              icon: const Icon(Icons.add, size: 18),
              label: Text(t.mockAddPair),
            ),
          ),
          if (_bodyError != null) Text(_bodyError!, style: theme.textTheme.bodySmall?.copyWith(color: scheme.error)),
          hint(t.mockFindReplaceHelp),
        ],
      },
    ]);
  }

  Widget _pairEditor(int i, _Pair p) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      key: ValueKey('mock-pair-$i'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(10, 4, 4, 6),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(Radii.base),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: ValueKey('mock-pair-find-$i'),
                  controller: p.find,
                  autocorrect: false,
                  style: mono.copyWith(fontSize: 13.5, color: scheme.onSurface),
                  onChanged: (_) => _changed(),
                  decoration: InputDecoration(isDense: true, labelText: t.mockFind),
                ),
              ),
              IconButton(
                key: ValueKey('mock-pair-remove-$i'),
                tooltip: t.mockRemoveRow,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => setState(() {
                  _pairs.removeAt(i).dispose();
                  _error = null;
                }),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 40),
            child: TextField(
              key: ValueKey('mock-pair-replace-$i'),
              controller: p.replace,
              autocorrect: false,
              style: mono.copyWith(fontSize: 13.5, color: scheme.onSurface),
              onChanged: (_) => _changed(),
              decoration: InputDecoration(
                isDense: true,
                labelText: t.mockReplaceWith,
                helperText: p.regex ? t.mockRegexGroupsHelp : null,
                helperMaxLines: 2,
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                key: ValueKey('mock-pair-regex-$i'),
                label: Text(t.mockRegex),
                selected: p.regex,
                onSelected: (v) => setState(() {
                  p.regex = v;
                  _error = null;
                }),
              ),
              FilterChip(
                key: ValueKey('mock-pair-case-$i'),
                label: Text(t.mockIgnoreCase),
                selected: p.ignoreCase,
                onSelected: (v) => setState(() {
                  p.ignoreCase = v;
                  _error = null;
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// What mock rules did to a flow, for the request's screen: which rule answered or rewrote it
/// (a tap opens the rule), the delay, rules that matched but were skipped and why, and the
/// original request or response where a rewrite changed it.
class MockTraceSection extends StatelessWidget {
  const MockTraceSection({super.key, required this.trace, required this.response});
  final MockTrace trace;

  /// The response tab (the mock, the response rewrite, the delay) or the request tab.
  final bool response;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = mockColor(context);
    final m = trace.mark;
    Widget rule(String text, int id) => InkWell(
      key: ValueKey('mock-trace-rule-$id'),
      onTap: () => openMockRule(context, id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(mocksIcon, size: 16, color: c),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(color: c, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
    Widget line(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
    );
    final items = <Widget>[];
    if (response) {
      if (m.mockRule != null) items.add(rule(t.mockTraceAnswered(_name(m.mockRule!)), m.mockRule!));
      if (m.responseRule != null) {
        items.add(rule(t.mockTraceResponseRewritten(_name(m.responseRule!)), m.responseRule!));
        final orig = trace.originalStatus;
        if (orig != null) items.add(line(t.mockTraceOriginalStatus(orig)));
        if (trace.responseBodyChanged) items.add(line(t.mockTraceBodyChanged));
      }
      if (trace.delayMs.toInt() > 0) items.add(line(t.mockTraceDelay(formatDuration(trace.delayMs.toInt()))));
      for (final s in trace.skipped) {
        items.add(line(t.mockTraceSkipped(_name(s.ruleId), mockSkipReason(s.reason))));
      }
    } else if (m.requestRule != null) {
      items.add(rule(t.mockTraceRequestRewritten(_name(m.requestRule!)), m.requestRule!));
      if (trace.requestBodyChanged) items.add(line(t.mockTraceBodyChanged));
    }
    if (items.isEmpty) return const SizedBox.shrink();
    final orig = trace.originalRequest;
    final headers = trace.originalResponseHeaders;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Section(
          key: ValueKey(response ? 'mock-trace-response' : 'mock-trace-request'),
          title: t.mockTraceTitle,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: items),
        ),
        if (!response && orig != null)
          Section(
            key: const ValueKey('mock-trace-original-request'),
            title: t.mockTraceOriginalRequest,
            initiallyOpen: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText.rich(
                  TextSpan(
                    style: mono,
                    children: [
                      TextSpan(
                        text: '${orig.method} ',
                        style: TextStyle(color: methodColor(context, orig.method), fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: orig.url),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                HeadersTable(headers: orig.headers),
                if (orig.body.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    inlineText(orig.body) ?? t.mockBodyBinary(formatSize(orig.body.length)),
                    maxLines: 20,
                    overflow: TextOverflow.ellipsis,
                    style: mono.copyWith(fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        if (response && m.responseRule != null && headers.isNotEmpty)
          Section(
            key: const ValueKey('mock-trace-original-response'),
            title: t.mockTraceOriginalHeaders,
            initiallyOpen: false,
            child: HeadersTable(headers: headers),
          ),
      ],
    );
  }

  /// "#3 Balance" or "#3".
  static String _name(int id) {
    final r = capture.mocks.rules.where((r) => r.id == id).firstOrNull;
    final name = r?.name.trim() ?? '';
    return name.isEmpty ? '#$id' : '#$id $name';
  }
}
