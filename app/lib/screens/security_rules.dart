import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../format.dart';
import '../findings.dart' show groupFindings;
import '../widgets/leave_guard.dart';
import '../host.dart';
import '../intercept.dart' show parseHosts;
import '../l10n.dart';
import '../main.dart';
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart' show FindingVerdict, RuleFault, RuleFaultKind;
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/undo_bar.dart';
import 'findings.dart';

/// The user's and community security rules (security_rules.rs): a list, an editor, import and
/// export as JSON. Under them the built-in rules, read only: the very file the analyzer runs by
/// (core/src/builtin_rules.json), with an id for each rule. Any rule can be the start of one's own:
/// a built-in one that is a pattern gives its pattern, another one its check (`based_on`).

const _places = ['url', 'request_header', 'request_body', 'response_header', 'response_body'];

String _placeLabel(String p) => switch (p) {
  'url' => t.ruleWhereUrl,
  'request_header' => t.ruleWhereReqHeader,
  'request_body' => t.ruleWhereReqBody,
  'response_header' => t.ruleWhereRespHeader,
  _ => t.ruleWhereRespBody,
};

String _levelLabel(String l) => switch (l) {
  'high' => t.riskHigh,
  'low' => t.riskLow,
  _ => t.riskMedium,
};

Tone _levelTone(BuildContext c, String l) => switch (l) {
  'high' => tonesOf(c).danger,
  'low' => tonesOf(c).neutral,
  _ => tonesOf(c).warning,
};

/// The rule's match in short, as it reads in the editor and the list.
String _pattern(Map<String, dynamic> r) => _basedOn(r) != null
    ? [
        '${_basedOn(r)}',
        for (final k in _wordKeys)
          if (r[k] case final List<dynamic> v) '$k: ${v.join(', ')}',
      ].join(' · ')
    : (r['regex']?.toString().isNotEmpty ?? false)
    ? 'regex: ${r['regex']}'
    : '${t.ruleContains}: ${r['contains'] ?? ''}';

/// The built-in rules, the lists they name (`$password_fields`) put in their place.
List<Map<String, dynamic>> builtinRules(String text) {
  final file = jsonDecode(text) as Map<String, dynamic>;
  final lists = file['lists'] as Map<String, dynamic>;
  Object? full(Object? v) => v is List
      ? [
          for (final x in v)
            if (x is String && x.startsWith(r'$')) ...(lists[x.substring(1)] as List) else x,
        ]
      : v;
  return [
    for (final r in file['rules'] as List) {for (final e in (r as Map<String, dynamic>).entries) e.key: full(e.value)},
  ];
}

/// One line of what a built-in rule goes by.
String _gist(Map<String, dynamic> r) {
  if (r['regex'] case final String x) return 'regex: $x';
  for (final k in ['fields', 'objects', 'name_contains', 'headers']) {
    if (r[k] case final List<dynamic> v) return '$k: ${v.join(', ')}';
  }
  return (r['conditions'] as List? ?? const []).join('; ');
}

/// The lists of a built-in rule that one's own rule may have in its own words.
const _wordKeys = ['fields', 'values', 'value_parts', 'objects', 'headers', 'name_contains', 'path_without'];

/// By the id of a built-in rule, those of its lists that can be changed: made only of the file's
/// lists, as the core wants them (findings.rs, `Base`).
Map<String, List<String>> ruleWords(String text) => {
  for (final r in ((jsonDecode(text) as Map<String, dynamic>)['rules'] as List).cast<Map<String, dynamic>>())
    r['id'] as String: [
      for (final k in _wordKeys)
        if (r[k] case final List<dynamic> v when v.every((x) => x is String && x.startsWith(r'$'))) k,
    ],
};

/// The host patterns of a field that the core compares with a host's name alone: [parseHosts]
/// without the ports, and an IPv6 address without its brackets.
({List<String> hosts, List<String> bad}) nameHosts(String text) {
  final (:hosts, :bad) = parseHosts(text);
  String name(String h) => h.startsWith('[')
      ? h.substring(1, h.indexOf(']'))
      : ':'.allMatches(h).length == 1
      ? h.substring(0, h.indexOf(':'))
      : h;
  return (hosts: {for (final h in hosts) name(h)}.toList(), bad: bad);
}

String? _basedOn(Map<String, dynamic>? r) => switch (r?['based_on']) {
  final String id when id.isNotEmpty => id,
  _ => null,
};

/// The start of one's own rule from a built-in one: its pattern where that is all there is to it,
/// else its check.
Map<String, dynamic> ownFrom(Map<String, dynamic> r) => {
  'title': r['title'],
  'level': r['level'],
  if (r['regex'] != null && r['conditions'] == null && r['headers'] == null) ...{
    'regex': r['regex'],
    'places': r['places'] ?? const <String>[],
  } else
    'based_on': r['id'],
};

/// The rule as the core has it [now] with what the editor changed [from] one [to] another: the rest
/// of it may have been changed on the web page meanwhile. The two kinds of a pattern go together.
Map<String, dynamic> mergeRule(Map<String, dynamic> now, Map<String, dynamic> from, Map<String, dynamic> to) {
  String of(Object? v) => v == null || v == '' || (v is List && v.isEmpty) ? '' : jsonEncode(v);
  final out = {...now};
  const pattern = ['contains', 'regex'];
  for (final keys in [
    pattern,
    for (final k in {...from.keys, ...to.keys})
      if (!pattern.contains(k)) [k],
  ]) {
    if (keys.every((k) => of(from[k]) == of(to[k]))) continue;
    for (final k in keys) {
      to.containsKey(k) ? out[k] = to[k] : out.remove(k);
    }
  }
  return out;
}

enum _Sort { id, name, level }

class SecurityRulesScreen extends StatefulWidget {
  const SecurityRulesScreen({super.key});

  @override
  State<SecurityRulesScreen> createState() => _SecurityRulesScreenState();
}

class _SecurityRulesScreenState extends State<SecurityRulesScreen> {
  List<Map<String, dynamic>> _rules = [];
  final _builtin = builtinRules(core.builtinRules());

  /// The built-in rules turned on or off, by id.
  Map<String, dynamic> _switches = {};
  final _search = TextEditingController();
  bool _searching = false;
  bool _loading = true;

  /// Only those turned on or only those turned off; null for all.
  bool? _onOnly;
  String? _levelOnly;
  _Sort _sort = _Sort.id;

  /// Rules shown of each list, a page more with every tap.
  static const _page = 20;
  int _mineShown = _page, _builtinShown = _page;

  /// The card of the rule just added, to scroll to it.
  final _added = GlobalKey();
  Object? _addedId;
  final _scroll = ScrollController();

  /// Another choice of rules starts from its first page.
  void _choose(void Function() change) => setState(() {
    change();
    _mineShown = _builtinShown = _page;
  });

  void _toggleSearch() => _choose(() {
    _searching = !_searching;
    if (!_searching) _search.clear();
  });

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    // The web page may change them while the screen is open.
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _load());
  }

  Timer? _poll;

  /// The rules and switches as last read, and how many changes were made here since the start.
  String _read = '';
  int _changes = 0;

  /// What was read before a change made here says nothing of what is there now.
  void _changed() {
    _changes++;
    _read = '';
  }

  List<Map<String, dynamic>> _parse(String text) => (jsonDecode(text) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  Future<void> _load() async {
    final changes = _changes;
    final rules = await core.securityRules();
    // One made here meanwhile is newer than what was read.
    if (!mounted || changes != _changes) return;
    final switches = core.ruleSwitches();
    if (!_loading && '$rules$switches' == _read) return;
    setState(() {
      _read = '$rules$switches';
      _rules = _parse(rules);
      _switches = jsonDecode(switches) as Map<String, dynamic>;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  /// Low built-in rules are off until turned on.
  bool _on(Map<String, dynamic> r, {required bool mine}) =>
      mine ? r['enabled'] != false : (_switches[r['id']] as bool?) ?? r['level'] != 'low';

  Future<void> _turn(Map<String, dynamic> r, bool on, {required bool mine}) async {
    if (mine) {
      await _save(
        (all) => [
          for (final x in all) x['id'] == r['id'] ? {...x, 'enabled': on} : x,
        ],
      );
      return;
    }
    final id = r['id'] as String;
    try {
      await core.setRuleEnabled(id: id, enabled: on);
      _changed();
      if (mounted) setState(() => _switches[id] = on);
    } catch (e) {
      if (mounted) _say(coreErrorText(e));
    }
  }

  /// By the title, the id and all that is in the rule: "stripe", "HS-13", "username".
  List<Map<String, dynamic>> _found(List<Map<String, dynamic>> rules) {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return rules;
    return [
      for (final r in rules)
        if (r.values.any((v) => '$v'.toLowerCase().contains(q))) r,
    ];
  }

  /// Those the chips leave, in the chosen order. One's own have no numbers: they stay as added.
  List<Map<String, dynamic>> _chosen(List<Map<String, dynamic>> rules, {required bool mine}) {
    final out = [
      for (final r in rules)
        if ((_onOnly == null || _on(r, mine: mine) == _onOnly) && (_levelOnly == null || '${r['level']}' == _levelOnly)) r,
    ];
    const levels = ['high', 'medium', 'low'];
    int name(Map<String, dynamic> a, Map<String, dynamic> b) => '${a['title']}'.toLowerCase().compareTo('${b['title']}'.toLowerCase());
    int level(Map<String, dynamic> a, Map<String, dynamic> b) => levels.indexOf('${a['level']}').compareTo(levels.indexOf('${b['level']}'));
    switch (_sort) {
      case _Sort.id:
        break;
      case _Sort.name:
        out.sort(name);
      case _Sort.level:
        // Within a level the order stays: sort() alone does not promise it.
        final at = {for (final (i, r) in out.indexed) r: i};
        out.sort((a, b) => level(a, b) != 0 ? level(a, b) : at[a]!.compareTo(at[b]!));
    }
    return out;
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// Every change starts from the core's copy: the web page may have changed the rules since this
  /// screen read them.
  Future<bool> _save(List<Map<String, dynamic>> Function(List<Map<String, dynamic>> all) change) async {
    try {
      final rules = change(_parse(await core.securityRules()));
      await core.setSecurityRules(json: jsonEncode(rules));
      _changed();
      if (!mounted) return false;
      setState(() => _rules = rules);
      return true;
    } catch (e) {
      if (mounted) _say(coreErrorText(e));
      return false;
    }
  }

  /// Opens the editor. [template] prefills from an example but saves as a brand-new rule.
  /// [unsaved]: it has changes made in the editor it is copied from.
  Future<void> _edit({Map<String, dynamic>? rule, bool template = false, bool unsaved = false}) async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => RuleEditScreen(rule: rule, template: template, unsaved: unsaved),
      ),
    );
    if (result == null || !mounted) return;
    if (result.isEmpty) return _delete(rule!);
    // Asked for a copy: it opens as it was in the editor, and the rule itself is left alone.
    if (result.remove(_copyKey) case final bool changed) return _edit(rule: result, template: true, unsaved: changed);
    final edited = rule != null && !template;
    final ok = await _save((all) {
      final i = edited ? all.indexWhere((r) => r['id'] == rule['id']) : -1;
      return i < 0 ? [...all, result] : (all..[i] = mergeRule(all[i], rule!, result));
    });
    if (!ok || !mounted) return;
    // A new one the search or the chips would hide looks as if it was not saved.
    if (!edited && _chosen(_found([result]), mine: true).isEmpty) {
      _choose(() {
        _searching = false;
        _search.clear();
        _onOnly = _levelOnly = null;
      });
    }
    if (!edited) unawaited(_showAdded(result));
    if (!template) return;
    // Both would find the same: that is said, with a way out.
    final base = _builtin
        .where((b) => b['id'] == result['based_on'] || (result['regex'] != null && b['regex'] == result['regex']))
        .firstOrNull;
    if (base == null || !_on(base, mine: false)) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text(t.ruleBuiltinOn('${base['id']}')),
          action: SnackBarAction(label: t.ruleTurnOff, onPressed: () => unawaited(_turn(base, false, mine: false))),
        ),
      );
  }

  /// A new rule goes to the end of the list, maybe past its first page.
  Future<void> _showAdded(Map<String, dynamic> rule) async {
    final at = _chosen(_found(_rules), mine: true).indexWhere((r) => r['id'] == rule['id']);
    setState(() {
      _addedId = rule['id'];
      if (at >= _mineShown) _mineShown = at + 1;
    });
    final frames = WidgetsBinding.instance;
    await frames.endOfFrame;
    if (!mounted) return;
    if (_added.currentContext == null) _scroll.jumpTo(0);
    // The list builds only what is near: down to it from the top, a screen at a time.
    while (true) {
      await frames.endOfFrame;
      if (!mounted) return;
      final card = _added.currentContext;
      if (card != null && card.mounted) return Scrollable.ensureVisible(card, alignment: 0.5);
      final p = _scroll.position;
      if (p.pixels >= p.maxScrollExtent) return;
      _scroll.jumpTo(math.min(p.pixels + p.viewportDimension, p.maxScrollExtent));
    }
  }

  Future<void> _delete(Map<String, dynamic> rule) async {
    var at = 0;
    Map<String, dynamic>? gone;
    final ok = await _save((all) {
      at = all.indexWhere((r) => r['id'] == rule['id']);
      if (at >= 0) gone = all.removeAt(at);
      return all;
    });
    if (!ok || !mounted) return;
    unawaited(showUndo(
        ScaffoldMessenger.of(context),
        SnackBar(
          persist: false,
          content: Text(t.ruleDeleted),
          action: SnackBarAction(
            label: t.undo,
            onPressed: () => unawaited(_save((all) => gone == null ? all : (all..insert(at.clamp(0, all.length), gone!)))),
          ),
        ),
      ));
  }

  Future<void> _export() async {
    if (_rules.isEmpty) return _say(t.rulesNone);
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(_rules)));
    try {
      final path = await Host.saveFile('httpsapsan-rules.json', bytes);
      if (mounted) _say(t.savedTo(path));
    } catch (e) {
      if (mounted) _say(coreErrorText(e));
    }
  }

  Future<void> _import() async {
    final PickedFile? file;
    try {
      file = await Host.pickFile();
    } catch (e) {
      debugPrint('pickFile: $e');
      if (mounted) _say(t.fileReadFailed);
      return;
    }
    if (file == null || !mounted) return;
    List<Map<String, dynamic>> incoming;
    try {
      incoming = _parse(utf8.decode(file.bytes));
    } catch (e) {
      return _say(t.rulesBadFile);
    }
    var added = 0;
    final ok = await _save((all) {
      final have = {for (final r in all) r['id']};
      final fresh = [
        for (final r in incoming)
          if (!have.contains(r['id'])) r,
      ];
      added = fresh.length;
      return [...all, ...fresh];
    });
    if (ok) _say(t.rulesImported(added));
  }

  Widget _ruleCard(BuildContext context, Map<String, dynamic> r, {required bool mine}) {
    final theme = Theme.of(context);
    final on = _on(r, mine: mine);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: mine ? null : theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: mine
            ? () => _edit(rule: r)
            : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (page) => BuiltinRuleScreen(
                    rule: r,
                    onCopy: () {
                      Navigator.of(page).pop();
                      unawaited(_edit(rule: ownFrom(r), template: true));
                    },
                  ),
                ),
              ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          child: Row(
            children: [
              Expanded(
                child: Opacity(
                  opacity: on ? 1 : 0.6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text('${r['title']}', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(width: 8),
                          Pill(_levelLabel('${r['level']}'), tone: _levelTone(context, '${r['level']}')),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (!mine) Text('${r['id']}', style: plain.copyWith(fontSize: 11, color: theme.colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 2),
                      Text(
                        mine ? _pattern(r) : _gist(r),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: mono.copyWith(fontSize: 12, color: theme.colorScheme.onSurface),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Semantics(
                label: '${r['title']}',
                child: Switch(
                  key: ValueKey('rule-switch-${r['id']}'),
                  value: on,
                  onChanged: (v) => unawaited(_turn(r, v, mine: mine)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The findings marked false: with all of them marked the overview has no way to them, and a mark
  /// made by mistake could not be taken off.
  Widget _falseOnes() => ListenableBuilder(
    listenable: capture,
    builder: (context, _) {
      final n = groupFindings(capture.findings.where((f) => f.verdict == FindingVerdict.falsePositive)).length;
      if (n == 0) return const SizedBox.shrink();
      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          key: const ValueKey('rules-false'),
          leading: const Icon(findingsIcon),
          title: Text(t.findings),
          subtitle: Text('${t.findingsFalse}: $n'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FindingsScreen(onlyFalse: true))),
        ),
      );
    },
  );

  /// The name of a list and how many are in it; under a search or a filter, how many are left.
  Widget _header(BuildContext context, String title, List<Map<String, dynamic>> all, int left, {required bool mine, required bool asked}) {
    final theme = Theme.of(context);
    final on = all.where((r) => _on(r, mine: mine)).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          if (all.isNotEmpty)
            Text(
              asked ? t.rulesShown(left, all.length) : t.rulesCount(on, all.length),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }

  Widget _chips(BuildContext context) {
    final all = [for (final r in _found(_rules)) _on(r, mine: true), for (final r in _found(_builtin)) _on(r, mine: false)];
    final on = all.where((x) => x).length;
    return Row(
      children: [
        Expanded(
          child: QuickChips(
            children: [
              QuickChip(
                t.allHostsN(all.length),
                key: const ValueKey('rules-all'),
                on: _onOnly == null,
                onTap: () => _choose(() => _onOnly = null),
              ),
              QuickChip(
                t.rulesOnN(on),
                key: const ValueKey('rules-on'),
                on: _onOnly == true,
                onTap: () => _choose(() => _onOnly = _onOnly == true ? null : true),
              ),
              QuickChip(
                t.rulesOffN(all.length - on),
                key: const ValueKey('rules-off'),
                on: _onOnly == false,
                onTap: () => _choose(() => _onOnly = _onOnly == false ? null : false),
              ),
              const SizedBox(width: 6),
              for (final l in ['high', 'medium', 'low'])
                QuickChip(
                  _levelLabel(l),
                  key: ValueKey('rules-$l'),
                  tone: _levelTone(context, l),
                  on: _levelOnly == l,
                  onTap: () => _choose(() => _levelOnly = _levelOnly == l ? null : l),
                ),
            ],
          ),
        ),
        PopupMenuButton<_Sort>(
          key: const ValueKey('rules-sort'),
          tooltip: t.rulesSort,
          icon: Icon(Icons.sort, color: _sort == _Sort.id ? null : accentOf(context)),
          onSelected: (v) => _choose(() => _sort = v),
          itemBuilder: (_) => [
            for (final (v, label) in [(_Sort.id, t.rulesSortId), (_Sort.name, t.rulesSortName), (_Sort.level, t.rulesSortLevel)])
              CheckedPopupMenuItem(value: v, checked: _sort == v, child: Text(label)),
          ],
        ),
      ],
    );
  }

  /// The rules of one list up to its page, and the button for the next one.
  List<Widget> _cards(BuildContext context, List<Map<String, dynamic>> rules, int shown, {required bool mine}) => [
    for (final r in rules.take(shown))
      KeyedSubtree(key: mine && r['id'] == _addedId ? _added : null, child: _ruleCard(context, r, mine: mine)),
    if (rules.length > shown)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: OutlinedButton(
          key: ValueKey(mine ? 'rules-more-mine' : 'rules-more'),
          onPressed: () => setState(() => mine ? _mineShown += _page : _builtinShown += _page),
          child: Text(t.rulesMoreN(rules.length - shown)),
        ),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = HeaderColors.of(context);
    final asked = _search.text.trim().isNotEmpty || _onOnly != null || _levelOnly != null;
    final mine = _chosen(_found(_rules), mine: true);
    final builtin = _chosen(_found(_builtin), mine: false);
    return PopScope(
      // An open search closes first, as on the other screens.
      canPop: !_searching,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _toggleSearch();
      },
      child: Scaffold(
        appBar: AppBar(
          title: _searching
              ? TextField(
                  key: const ValueKey('rules-search'),
                  controller: _search,
                  autofocus: true,
                  style: TextStyle(color: colors.fg),
                  cursorColor: colors.accent,
                  decoration: InputDecoration(
                    hintText: t.rulesSearchHint,
                    hintStyle: TextStyle(color: colors.muted),
                    border: InputBorder.none,
                  ),
                  onChanged: (_) => _choose(() {}),
                )
              : screenTitle(t.rulesTitle),
          actions: [
            IconButton(
              key: const ValueKey('search-button'),
              tooltip: _searching ? MaterialLocalizations.of(context).closeButtonTooltip : MaterialLocalizations.of(context).searchFieldLabel,
              onPressed: _toggleSearch,
              icon: Icon(_searching ? Icons.close : Icons.search),
            ),
            if (!_searching) ...[
              IconButton(tooltip: t.rulesImport, onPressed: _import, icon: const Icon(Icons.file_upload_outlined)),
              IconButton(tooltip: t.rulesExport, onPressed: _export, icon: const Icon(Icons.file_download_outlined)),
            ],
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(), icon: const Icon(Icons.add), label: Text(t.ruleAdd)),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  _chips(context),
                  Expanded(
                    child: ListView(
                      controller: _scroll,
                      padding: EdgeInsets.fromLTRB(10, 0, 10, 88 + MediaQuery.paddingOf(context).bottom),
                      children: [
                        if (asked && mine.isEmpty && builtin.isEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 24, 6, 6),
                            child: Text(
                              t.noMatches,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ),
                        if (!asked) _falseOnes(),
                        if (mine.isNotEmpty) _header(context, t.rulesMine, _rules, mine.length, mine: true, asked: asked),
                        if (_rules.isEmpty && !asked)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                            child: Text(
                              t.rulesNoneText,
                              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ),
                        ..._cards(context, mine, _mineShown, mine: true),
                        if (builtin.isNotEmpty) _header(context, t.rulesBuiltin, _builtin, builtin.length, mine: false, asked: asked),
                        if (!asked)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                            child: Text(
                              t.rulesBuiltinNote,
                              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ),
                        ..._cards(context, builtin, _builtinShown, mine: false),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// A built-in rule as it is written, read only.
class BuiltinRuleScreen extends StatelessWidget {
  const BuiltinRuleScreen({super.key, required this.rule, required this.onCopy});
  final Map<String, dynamic> rule;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = const JsonEncoder.withIndent('  ').convert(rule);
    return Scaffold(
      appBar: AppBar(
        title: Text('${rule['id']}'),
        actions: [
          IconButton(
            tooltip: t.copy,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.copied('${rule['id']}'))));
            },
            icon: const Icon(Icons.copy_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text('${rule['title']}', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          if (rule['level'] == 'low') ...[const SizedBox(height: 8), Text(t.ruleNotReported, style: theme.textTheme.bodyMedium)],
          const SizedBox(height: 14),
          Container(
            decoration: cardPanel(context),
            padding: const EdgeInsets.all(14),
            child: SelectableText(text, style: mono.copyWith(fontSize: 13)),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(onPressed: onCopy, icon: const Icon(Icons.add), label: Text(t.ruleMakeOwn)),
        ],
      ),
    );
  }
}

/// A mistake in a regex in the user's language, with its place.
String regexFault(RuleFault f) {
  final what = switch (f.kind) {
    RuleFaultKind.groupUnclosed => t.regexGroupUnclosed,
    RuleFaultKind.groupUnopened => t.regexGroupUnopened,
    RuleFaultKind.classUnclosed => t.regexClassUnclosed,
    RuleFaultKind.nothingToRepeat => t.regexNothingToRepeat,
    RuleFaultKind.lookAround => t.regexLookAround,
    RuleFaultKind.backReference => t.regexBackReference,
    RuleFaultKind.escape => t.regexEscape,
    RuleFaultKind.tooBig => t.regexTooBig,
    RuleFaultKind.regex => t.regexBad(f.reason),
    RuleFaultKind.rule => f.reason,
  };
  return f.at == null ? what : t.regexAt(what, f.at!);
}

/// In what the editor gives back: open a copy of this instead of saving it, and whether it has
/// changes that were not saved.
const _copyKey = '_copy';

/// The name of a segment: it shrinks rather than break in the middle of a word.
Widget _oneLine(String text) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, softWrap: false));

/// Adds or edits one rule. A template prefills from an example and saves as a new rule.
class RuleEditScreen extends StatefulWidget {
  const RuleEditScreen({super.key, this.rule, this.template = false, this.unsaved = false});
  final Map<String, dynamic>? rule;
  final bool template;

  /// [rule] itself has changes that are saved nowhere: leaving asks even with nothing typed here.
  final bool unsaved;

  @override
  State<RuleEditScreen> createState() => _RuleEditScreenState();
}

class _RuleEditScreenState extends State<RuleEditScreen> {
  late final _title = TextEditingController(text: '${widget.rule?['title'] ?? ''}');
  late final _host = TextEditingController(text: '${widget.rule?['host'] ?? ''}');
  late final _method = TextEditingController(text: '${widget.rule?['method'] ?? ''}');
  late final _pattern = TextEditingController(
    text: '${widget.rule?['regex']?.toString().isNotEmpty ?? false ? widget.rule!['regex'] : widget.rule?['contains'] ?? ''}',
  );
  late final _why = TextEditingController(text: '${widget.rule?['why'] ?? ''}');
  late final _fix = TextEditingController(text: '${widget.rule?['fix'] ?? ''}');
  late String _level = '${widget.rule?['level'] ?? 'medium'}';
  late bool _regex = widget.rule?['regex']?.toString().isNotEmpty ?? false;
  late bool _ignoreCase = widget.rule?['ignore_case'] == true;
  late final Set<String> _where = {for (final p in (widget.rule?['places'] as List?) ?? const []) p as String};

  /// The built-in rule whose check this one runs, and its lists that can be changed.
  late final Map<String, dynamic>? _base = switch (_basedOn(widget.rule)) {
    final String id => builtinRules(core.builtinRules()).where((r) => r['id'] == id).firstOrNull ?? {'id': id},
    null => null,
  };
  late final Map<String, TextEditingController> _words = {
    if (_base case final base?)
      for (final k in ruleWords(core.builtinRules())[base['id']] ?? const <String>[])
        k: TextEditingController(text: ((widget.rule![k] ?? base[k]) as List).join(', ')),
  };

  bool get _isNew => widget.rule == null || widget.template;

  late final _fields = [_title, _host, _method, _pattern, _why, _fix, ..._words.values];

  /// All that can be changed here, to tell whether something was.
  String get _now => jsonEncode([for (final c in _fields) c.text, _level, _regex, _ignoreCase, _where.toList()..sort()]);
  late final String _opened;

  @override
  void initState() {
    super.initState();
    _opened = _now;
  }

  bool get _changed => widget.unsaved || _now != _opened;

  Future<void> _leave() async {
    if (await askLeave(context) && mounted) Navigator.of(context).pop();
  }

  /// What is wrong with the regex, under its field.
  String? _regexError;
  Timer? _typing;

  /// Checked a moment after the last letter: half a regex is a mistake while it is being typed.
  void _typed() {
    _typing?.cancel();
    if (_regexError != null) return _checkRegex();
    _typing = Timer(const Duration(milliseconds: 700), _checkRegex);
  }

  void _checkRegex() {
    if (!mounted) return;
    final f = !_regex || _pattern.text.isEmpty
        ? null
        : core.checkSecurityRule(json: jsonEncode({'id': 'r', 'title': 'r', 'level': 'low', 'regex': _pattern.text}));
    setState(() => _regexError = f == null ? null : regexFault(f));
  }

  @override
  void dispose() {
    _typing?.cancel();
    for (final c in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  /// The words of a list, when they are not those of the built-in rule: then its own go on, with
  /// what later versions add to them.
  List<String>? _ownWords(String key) {
    final words = [
      for (final w in _words[key]!.text.split(RegExp(r'[,\n]')))
        if (w.trim().isNotEmpty) w.trim(),
    ];
    return words.isEmpty || words.join(',') == (_base![key] as List).join(',') ? null : words;
  }

  /// Asks first; an empty rule tells the list to delete it.
  Future<void> _askDelete() async {
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.mockDeleteTitle),
        content: Text('${widget.rule!['title']}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.cancel)),
          FilledButton(key: const ValueKey('rule-delete-yes'), onPressed: () => Navigator.pop(context, true), child: Text(t.ruleDelete)),
        ],
      ),
    );
    if (go == true && mounted) Navigator.of(context).pop(<String, dynamic>{});
  }

  void _save({bool copy = false}) {
    final title = _title.text.trim();
    final pattern = _pattern.text;
    if (title.isEmpty || (_base == null && pattern.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_base == null ? t.ruleNeedsPattern : t.ruleNeedsTitle)));
      return;
    }
    // As the core compares them: an address pasted whole would never match.
    final (:hosts, :bad) = parseHosts(_host.text);
    if (bad.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.hostInvalid(bad.join(', ')))));
      return;
    }
    final rule = <String, dynamic>{
      'id': _isNew ? 'r${DateTime.now().microsecondsSinceEpoch}' : widget.rule!['id'],
      'title': title,
      'level': _level,
      'unproven': widget.rule?['unproven'] ?? true,
      if (_why.text.trim().isNotEmpty) 'why': _why.text.trim(),
      if (_fix.text.trim().isNotEmpty) 'fix': _fix.text.trim(),
      if (hosts.isNotEmpty) 'host': hosts.join(', '),
      if (_method.text.trim().isNotEmpty) 'method': _method.text.trim().toUpperCase(),
      if (_base case final base?) ...{
        'based_on': base['id'],
        for (final k in _words.keys) k: ?_ownWords(k),
      } else ...{
        'places': _where.toList(),
        if (_regex) 'regex': pattern else 'contains': pattern,
        'ignore_case': _ignoreCase,
      },
      if (!_isNew) 'enabled': widget.rule!['enabled'] != false,
    };
    // With a mistake the editor stays open with all that was typed.
    if (core.checkSecurityRule(json: jsonEncode(rule)) case final f?) {
      if (f.kind == RuleFaultKind.rule) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.reason)));
      } else {
        setState(() => _regexError = regexFault(f));
      }
      return;
    }
    Navigator.of(context).pop({...rule, if (copy) _copyKey: _changed});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget field(
      TextEditingController c,
      String label, {
      String? hint,
      String? helper,
      String? error,
      ValueChanged<String>? onChanged,
      int? lines = 1,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: c,
        maxLines: lines,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          errorText: error,
          errorMaxLines: 4,
          hintText: hint,
          helperText: helper,
          helperMaxLines: 3,
          border: const OutlineInputBorder(),
        ),
      ),
    );
    return ListenableBuilder(
      listenable: Listenable.merge(_fields),
      builder: (context, screen) => PopScope(
        canPop: !_changed,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) unawaited(_leave());
        },
        child: screen!,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: screenTitle(_isNew ? t.ruleAdd : t.ruleEdit),
          actions: [
            if (!_isNew) IconButton(tooltip: t.ruleDelete, onPressed: _askDelete, icon: const Icon(Icons.delete_outline)),
            IconButton(tooltip: MaterialLocalizations.of(context).saveButtonLabel, onPressed: () => _save(), icon: const Icon(Icons.check)),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            field(_title, t.ruleTitleLabel),
            Text(t.ruleLevel, style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                for (final l in ['low', 'medium', 'high']) ButtonSegment(value: l, label: _oneLine(_levelLabel(l))),
              ],
              selected: {_level},
              onSelectionChanged: (s) => setState(() => _level = s.first),
            ),
            const SizedBox(height: 16),
            if (_base case final base?) ...[
              Text(t.ruleBasedOn('${base['id']}'), style: theme.textTheme.labelLarge),
              const SizedBox(height: 2),
              Text(t.ruleBasedOnText, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              if (base['conditions'] case final List<dynamic> c) ...[
                const SizedBox(height: 8),
                Text(c.map((x) => '• $x').join('\n'), style: mono.copyWith(fontSize: 12)),
              ],
              const SizedBox(height: 14),
              for (final MapEntry(:key, value: c) in _words.entries) field(c, key, helper: t.ruleWordsHint, lines: null),
            ] else ...[
              Text(t.rulePatternKind, style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, label: _oneLine(t.ruleContains)),
                  ButtonSegment(value: true, label: _oneLine(t.ruleRegex)),
                ],
                selected: {_regex},
                onSelectionChanged: (s) {
                  _regex = s.first;
                  _checkRegex();
                },
              ),
              const SizedBox(height: 10),
              field(_pattern, _regex ? t.ruleRegex : t.ruleContains, lines: _regex ? 2 : 1, error: _regexError, onChanged: (_) => _typed()),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.ruleIgnoreCase),
                value: _ignoreCase,
                onChanged: (v) => setState(() => _ignoreCase = v),
              ),
              const SizedBox(height: 10),
              Text(t.ruleWhere, style: theme.textTheme.labelLarge),
              const SizedBox(height: 2),
              Text(t.ruleWhereHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final p in _places)
                    FilterChip(
                      label: Text(_placeLabel(p)),
                      selected: _where.contains(p),
                      onSelected: (on) => setState(() => on ? _where.add(p) : _where.remove(p)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            field(_host, t.ruleHost, hint: t.interceptHostHint),
            field(_method, t.ruleMethod, hint: 'GET / POST'),
            field(_why, t.ruleWhyLabel, lines: 2),
            field(_fix, t.ruleFixLabel, lines: 2),
            if (!_isNew)
              OutlinedButton.icon(
                key: const ValueKey('rule-copy'),
                onPressed: () => _save(copy: true),
                icon: const Icon(Icons.add),
                label: Text(t.ruleMakeOwn),
              ),
          ],
        ),
      ),
    );
  }
}
