import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../collections.dart';
import '../findings.dart' show maskedSecret;
import '../l10n.dart';
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart';
import '../widgets/common.dart';
import '../widgets/highlight.dart';

/// Variables of a collection: what to make of captured requests while they are saved, and the list
/// of those a collection has. The core finds them and puts them in (collections/proposals.rs).

/// Which of [found] become variables of the collection [name]; an empty list for "without", null
/// when the screen was left.
Future<List<VariableProposal>?> chooseVariables(BuildContext context, String id, String name, List<VariableProposal> found) =>
    Navigator.of(context).push<List<VariableProposal>>(
      MaterialPageRoute(
        builder: (_) => ChooseVariablesScreen(id: id, name: name, found: found),
      ),
    );

Future<void> openVariables(BuildContext context, String id) =>
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => VariablesScreen(id: id)));

/// The name as it is written in a request.
String asWritten(String key) => '{{$key}}';

String _placeText(VariablePlace p) => switch (p.kind) {
  'base' => t.address,
  'query' => t.collVarInUrl(p.name),
  // The core has the names of headers in small letters.
  _ => p.name.split('-').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join('-'),
};

/// The longest name of a variable that can be typed.
final _nameLimit = LengthLimitingTextInputFormatter(120);

/// Why [key] can be no name of a variable; null when it can.
String? _wrongName(String key, bool Function(String) taken) {
  if (key.contains(RegExp(r'[{}]'))) return t.collVarBadName;
  return taken(key) ? t.collVarTaken : null;
}

/// A value as it is saved: a break at its end came along with a copied token.
String _valueOf(TextEditingController c) => c.text.replaceFirst(RegExp(r'[\r\n]+$'), '');

TextStyle _keyStyle(BuildContext context) =>
    mono.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: CodeStyles.of(Theme.of(context).look).colors.key);

// ---------------------------------------------------------------- choosing

class ChooseVariablesScreen extends StatefulWidget {
  const ChooseVariablesScreen({super.key, required this.id, required this.name, required this.found});
  final String id;
  final String name;
  final List<VariableProposal> found;

  @override
  State<ChooseVariablesScreen> createState() => _ChooseVariablesScreenState();
}

class _ChooseVariablesScreenState extends State<ChooseVariablesScreen> {
  late final _rows = [...widget.found];
  late final _on = [for (final p in widget.found) p.ticked];

  /// The names the collection has already: only what is known there may use one.
  Set<String> _there = const {};

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    try {
      final all = await core.collectionVariables(id: widget.id);
      if (mounted) setState(() => _there = {for (final v in all) v.key});
    } catch (e) {
      // The core refuses a taken name as well.
      debugPrint('variables: $e');
    }
  }

  bool _taken(int row, String key) =>
      (_there.contains(key) && !(_rows[row].known && key == _rows[row].key)) ||
      [
        for (var i = 0; i < _rows.length; i++)
          if (i != row && _on[i]) _rows[i].key,
      ].contains(key);

  Future<void> _edit(int i) async {
    final done = await showModalBottomSheet<({bool on, String key, String value})>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _ProposalSheet(proposal: _rows[i], taken: (key) => _taken(i, key)),
    );
    if (done == null || !mounted) return;
    setState(() {
      _on[i] = done.on;
      if (done.on) _rows[i] = _with(_rows[i], done.key, done.value);
    });
  }

  void _toggle(int i, bool on) {
    // Another one got the same name while this one was off.
    if (on && _taken(i, _rows[i].key)) {
      unawaited(_edit(i));
      return;
    }
    setState(() => _on[i] = on);
  }

  Widget _row(int i) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = _rows[i];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('variable-row-${p.key}'),
        onTap: () => _edit(i),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
          child: Row(
            children: [
              Checkbox(
                key: ValueKey('variable-on-${p.key}'),
                semanticLabel: p.key,
                visualDensity: VisualDensity.standard,
                value: _on[i],
                onChanged: (v) => _toggle(i, v ?? false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(p.key, style: _keyStyle(context)),
                        if (p.update) Pill(t.collVarUpdate, color: scheme.tertiary),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.secret ? maskedSecret(p.value) : p.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: mono.copyWith(color: scheme.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [for (final x in p.places.take(3)) '${_placeText(x)} · ${t.requestsN(x.requests)}'].join(', '),
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  Widget _head(String title, int n) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          ),
          Text(t.count(n), style: plain.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final offered = [
      for (var i = 0; i < widget.found.length; i++)
        if (widget.found[i].ticked) i,
    ];
    final more = [
      for (var i = 0; i < widget.found.length; i++)
        if (!widget.found[i].ticked) i,
    ];
    final chosen = [
      for (var i = 0; i < _rows.length; i++)
        if (_on[i]) _rows[i],
    ];
    return HidingScaffold(
      appBar: AppBar(title: screenTitle(t.collVars)),
      body: (context) => ListView(
        key: const ValueKey('variables-choose'),
        padding: clearOfBars(context, const EdgeInsets.fromLTRB(10, 4, 10, 20)),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              t.collVarsPick(widget.name),
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          if (offered.isNotEmpty) _head(t.collVarsOffer, offered.length),
          for (final i in offered) _row(i),
          if (more.isNotEmpty) _head(t.collVarsMore, more.length),
          for (final i in more) _row(i),
        ],
      ),
      form: true,
      foot: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const ValueKey('variables-save'),
                onPressed: chosen.isEmpty ? null : () => Navigator.pop(context, chosen),
                child: Text(t.collVarsSave(chosen.length)),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const ValueKey('variables-none'),
                onPressed: () => Navigator.pop(context, const <VariableProposal>[]),
                child: Text(t.collVarsNone),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

VariableProposal _with(VariableProposal p, String key, String value) => VariableProposal(
  key: key,
  value: value,
  found: p.found,
  ticked: p.ticked,
  secret: p.secret,
  known: p.known,
  update: p.update,
  requests: p.requests,
  places: p.places,
);

/// One variable to be: its name, its value and what it changes in the request.
class _ProposalSheet extends StatefulWidget {
  const _ProposalSheet({required this.proposal, required this.taken});
  final VariableProposal proposal;
  final bool Function(String key) taken;

  @override
  State<_ProposalSheet> createState() => _ProposalSheetState();
}

class _ProposalSheetState extends State<_ProposalSheet> {
  late final _name = TextEditingController(text: widget.proposal.key)..addListener(() => setState(() {}));
  late final _value = TextEditingController(text: widget.proposal.value);

  @override
  void dispose() {
    _name.dispose();
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final p = widget.proposal;
    final place = p.places.first;
    final key = _name.text.trim();
    final wrong = _wrongName(key, widget.taken);
    final lead = switch (place.kind) {
      'base' => '',
      'query' => '${place.name}=',
      _ => '${_placeText(place)}: ${place.prefix.isEmpty ? '' : place.prefix[0].toUpperCase() + place.prefix.substring(1)}',
    };
    final before = p.secret ? maskedSecret(p.found) : p.found;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            key: const ValueKey('variable-sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_placeText(place), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey('variable-name'),
                controller: _name,
                // The requests that have it know it by this name.
                readOnly: p.known,
                inputFormatters: [_nameLimit],
                style: mono.copyWith(fontSize: 14),
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: t.name,
                  errorText: wrong,
                  filled: p.known,
                  suffixIcon: p.known ? const Icon(Icons.lock_outline, size: 20) : null,
                  helperText: p.known ? t.collVarNameFixed : null,
                  helperMaxLines: 4,
                ),
              ),
              const SizedBox(height: 16),
              _ValueField(controller: _value, secret: p.secret),
              if (p.update) ...[const SizedBox(height: 8), Text(t.collVarOld, style: theme.textTheme.bodySmall?.copyWith(color: muted))],
              const SizedBox(height: 16),
              Text(t.collVarBefore, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(
                '$lead$before',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: mono.copyWith(fontSize: 13, color: muted, decoration: TextDecoration.lineThrough),
              ),
              const SizedBox(height: 4),
              Text.rich(TextSpan(children: variableSpans(context, '$lead${asWritten(key)}')), style: mono.copyWith(fontSize: 13)),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('variable-skip'),
                      onPressed: () => Navigator.pop(context, (on: false, key: p.key, value: p.value)),
                      child: FittedBox(fit: BoxFit.scaleDown, child: Text(t.collVarSkip)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('variable-done'),
                      onPressed: key.isEmpty || wrong != null
                          ? null
                          : () => Navigator.pop(context, (on: true, key: key, value: _valueOf(_value))),
                      child: Text(t.done),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The value of a variable; a secret one is covered until the eye or the field is tapped.
class _ValueField extends StatefulWidget {
  const _ValueField({required this.controller, required this.secret});
  final TextEditingController controller;
  final bool secret;

  @override
  State<_ValueField> createState() => _ValueFieldState();
}

class _ValueFieldState extends State<_ValueField> {
  late bool _hidden = widget.secret;

  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _hidden = !_hidden);
    if (_hidden) _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('variable-value'),
    controller: widget.controller,
    focusNode: _focus,
    obscureText: _hidden,
    readOnly: _hidden,
    // To edit it is to see it: a covered field is of one line and would join the lines of what is
    // pasted into it. A tap only: "Next" in the field above does not show it.
    onTap: () {
      if (_hidden) setState(() => _hidden = false);
    },
    minLines: 1,
    maxLines: _hidden ? 1 : 4,
    // A long one wraps. Enter ends it; a key or a JSON pasted here keeps its lines.
    keyboardType: TextInputType.text,
    textInputAction: TextInputAction.done,
    style: mono.copyWith(fontSize: 14),
    autocorrect: false,
    enableSuggestions: false,
    decoration: InputDecoration(
      border: const OutlineInputBorder(),
      labelText: t.value,
      suffixIcon: !widget.secret
          ? null
          : IconButton(
              key: const ValueKey('variable-eye'),
              tooltip: _hidden ? t.showValue : t.hideValue,
              onPressed: _toggle,
              icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            ),
    ),
  );
}

// ---------------------------------------------------------------- the list of a collection

class VariablesScreen extends StatefulWidget {
  const VariablesScreen({super.key, required this.id});
  final String id;

  @override
  State<VariablesScreen> createState() => _VariablesScreenState();
}

class _VariablesScreenState extends State<VariablesScreen> {
  List<CollectionVariable>? _list;
  String? _error;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    collections.addListener(_read);
    unawaited(_read());
  }

  @override
  void dispose() {
    collections.removeListener(_read);
    super.dispose();
  }

  void _show(List<CollectionVariable>? list, String? error) => setState(() {
    _list = list;
    _error = error;
  });

  /// Again after every change of the collections: the web page has these too.
  Future<void> _read() async {
    try {
      final next = await core.collectionVariables(id: widget.id);
      if (mounted) _show(next, null);
    } catch (e) {
      if (mounted) _show(null, collectionErrorText(e));
    }
  }

  /// Reads them anew, so that a change made on the web page meanwhile stays, and saves what [f]
  /// makes of them; null when the name got taken meanwhile.
  Future<void> _save(List<CollectionVariable>? Function(List<CollectionVariable> now) f) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final now = await core.collectionVariables(id: widget.id);
      final next = f(now);
      if (next == null) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(t.collVarTaken)));
        return await _read();
      }
      await core.collectionSetVariables(id: widget.id, variables: next);
      await collections.refresh();
      await _read();
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(collectionErrorText(e))));
    }
  }

  /// Where [v], the [at]th of the list on the screen, is in [now]; -1 when it is gone. An imported
  /// collection may have several of one name, so the name alone does not tell which one it is.
  static int _find(List<CollectionVariable> now, CollectionVariable v, int at) {
    bool same(CollectionVariable x) => x.key == v.key && x.value == v.value && x.disabled == v.disabled;
    if (at < now.length && same(now[at])) return at;
    final other = now.indexWhere(same);
    if (other >= 0) return other;
    final named = [for (var i = 0; i < now.length; i++) if (now[i].key == v.key) i];
    return named.length == 1 ? named.single : -1;
  }

  Future<void> _edit([CollectionVariable? v, int place = -1]) async {
    final done = await showDialog<CollectionVariable>(
      context: context,
      builder: (_) => _VariableDialog(variable: v, taken: (key) => key != v?.key && (_list ?? const []).any((x) => x.key == key)),
    );
    if (done == null || !mounted) return;
    await _save((now) {
      final at = v == null ? -1 : _find(now, v, place);
      final renamed = at < 0 || done.key != v!.key;
      if (renamed && now.any((x) => x.key == done.key)) return null;
      return at < 0 ? [...now, done] : [...now.take(at), done, ...now.skip(at + 1)];
    });
  }

  Future<void> _delete(CollectionVariable v, int place) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        key: const ValueKey('variable-delete-confirm'),
        title: Text(t.collDeleteTitle(v.key)),
        scrollable: true,
        content: v.uses == 0 ? null : Text(t.collVarDeleteText(v.uses)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            key: const ValueKey('variable-delete-yes'),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error, foregroundColor: Theme.of(c).colorScheme.onError),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.delete),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    await _save((now) {
      final at = _find(now, v, place);
      return at < 0 ? now : ([...now]..removeAt(at));
    });
  }

  Widget _tile(CollectionVariable v, int place) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('variable-${v.key}'),
        onTap: () => _edit(v, place),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
          child: Row(
            children: [
              Expanded(
                child: Opacity(
                  opacity: v.disabled ? 0.6 : 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(v.key, style: _keyStyle(context)),
                      const SizedBox(height: 2),
                      Text(
                        v.secret && !_open ? maskedSecret(v.value) : v.value,
                        maxLines: _open ? 4 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: mono.copyWith(color: scheme.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [t.requestsN(v.uses), if (v.disabled) t.collVarOff].join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                key: ValueKey('variable-delete-${v.key}'),
                style: IconButton.styleFrom(visualDensity: VisualDensity.standard),
                tooltip: t.delete,
                color: scheme.onSurfaceVariant,
                onPressed: () => _delete(v, place),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final list = _list;
    return HidingScaffold(
      appBar: AppBar(
        title: screenTitle(t.collVars),
        actions: [
          if (list != null && list.any((v) => v.secret))
            IconButton(
              key: const ValueKey('variables-eye'),
              tooltip: _open ? t.hideValue : t.showValue,
              onPressed: () => setState(() => _open = !_open),
              icon: Icon(_open ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            ),
          if (list != null)
            IconButton(key: const ValueKey('variables-add'), tooltip: t.collVarAdd, onPressed: _edit, icon: const Icon(Icons.add)),
        ],
      ),
      body: (context) => list == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_error!, textAlign: TextAlign.center),
                    ),
            )
          : ListView(
              padding: clearOfBars(context, const EdgeInsets.fromLTRB(10, 4, 10, 32)),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                  child: Text(
                    [if (list.isEmpty) '${t.collVarsEmpty}.', t.collVarsHint(asWritten(list.firstOrNull?.key ?? 'token'))].join(' '),
                    style: muted,
                  ),
                ),
                for (final (i, v) in list.indexed) _tile(v, i),
                if (list.any((v) => v.secret))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
                    child: Text(t.collVarsFresh, style: muted),
                  ),
              ],
            ),
    );
  }
}

class _VariableDialog extends StatefulWidget {
  const _VariableDialog({required this.variable, required this.taken});

  /// Null for a new one.
  final CollectionVariable? variable;
  final bool Function(String key) taken;

  @override
  State<_VariableDialog> createState() => _VariableDialogState();
}

class _VariableDialogState extends State<_VariableDialog> {
  late final _name = TextEditingController(text: widget.variable?.key)..addListener(() => setState(() {}));
  late final _value = TextEditingController(text: widget.variable?.value);
  late bool _on = !(widget.variable?.disabled ?? false);

  @override
  void dispose() {
    _name.dispose();
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.variable;
    final key = _name.text.trim();
    final wrong = _wrongName(key, widget.taken);
    return AlertDialog(
      key: const ValueKey('variable-dialog'),
      title: Text(v == null ? t.collVarAdd : v.key),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            // The label of the field stands half over its frame.
            padding: const EdgeInsets.only(top: 6),
            child: TextField(
              key: const ValueKey('variable-name'),
              controller: _name,
              autofocus: v == null,
              inputFormatters: [_nameLimit],
              style: mono.copyWith(fontSize: 14),
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(border: const OutlineInputBorder(), labelText: t.name, errorText: wrong),
            ),
          ),
          const SizedBox(height: 16),
          _ValueField(controller: _value, secret: v?.secret ?? false),
          if (v != null)
            SwitchListTile(
              key: const ValueKey('variable-switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(t.collVarOn),
              value: _on,
              onChanged: (on) => setState(() => _on = on),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(
          key: const ValueKey('variable-dialog-save'),
          onPressed: key.isEmpty || wrong != null
              ? null
              : () => Navigator.pop(
                  context,
                  CollectionVariable(key: key, value: _valueOf(_value), disabled: !_on, was: v?.key, secret: false, uses: 0),
                ),
          child: Text(t.interceptSave),
        ),
      ],
    );
  }
}
