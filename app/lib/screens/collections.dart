import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show Int64List;

import '../capture.dart' show latestPerEndpoint;
import '../collections.dart';
import '../format.dart';
import '../host.dart';
import '../l10n.dart';
import '../main.dart' show capture;
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart';
import '../widgets/common.dart';
import '../widgets/highlight.dart' show variableSpans;
import 'compose.dart';
import 'variables.dart';

/// Collections of requests on the phone: the list of them with import and export, a collection as
/// a tree of folders (a host each) with their requests, and "Save to collection" for a captured
/// request or the one in the editor. The core keeps them; see collections.dart.

void openCollections(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CollectionsScreen()));

/// The icon of collections everywhere: the menus and the lists.
const collectionsIcon = Icons.folder_copy_outlined;

/// The largest file the core takes (MAX_DOC in collections.rs).
const _importMb = 20;

void _say(ScaffoldMessengerState messenger, String text) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// Runs [f] and says what went wrong, if anything did. True when it was done.
Future<bool> _try(BuildContext context, Future<void> Function() f) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await f();
    return true;
  } catch (e) {
    _say(messenger, collectionErrorText(e));
    return false;
  }
}

// ---------------------------------------------------------------- dialogs

/// Asks for a name; null when the dialog was closed without one.
Future<String?> _askName(BuildContext context, {required String title, required String label, required String done, String name = ''}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(title: title, label: label, done: done, name: name),
    );

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.label, required this.done, required this.name});
  final String title;
  final String label;
  final String done;
  final String name;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.name)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.name.length)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const ValueKey('collection-name-dialog'),
    title: Text(widget.title),
    scrollable: true,
    content: Padding(
      // The label of the field stands half over its frame.
      padding: const EdgeInsets.only(top: 6),
      child: TextField(
        key: const ValueKey('collection-name'),
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        // As much as the core keeps.
        inputFormatters: [LengthLimitingTextInputFormatter(200)],
        onSubmitted: (_) => _done(),
        decoration: InputDecoration(border: const OutlineInputBorder(), labelText: widget.label),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
      FilledButton(
        key: const ValueKey('collection-name-done'),
        onPressed: _name.text.trim().isEmpty ? null : _done,
        child: Text(widget.done),
      ),
    ],
  );
}

Future<bool> _askDelete(BuildContext context, String name, String text) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        key: const ValueKey('collection-delete-confirm'),
        title: Text(t.collDeleteTitle(name)),
        scrollable: true,
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            key: const ValueKey('collection-delete-yes'),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error, foregroundColor: Theme.of(c).colorScheme.onError),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.delete),
          ),
        ],
      ),
    ) ??
    false;

/// The collection to save into; [fresh]: made just now, so it goes when nothing is saved after all.
typedef _Chosen = ({String id, String name, bool fresh});

/// Makes a collection of the name asked for; null when there is none.
Future<_Chosen?> _create(BuildContext context, {String? done, String name = ''}) async {
  final picked = await _askName(context, title: t.collNew, label: t.collName, done: done ?? t.collCreate, name: name);
  if (picked == null || !context.mounted) return null;
  String? id;
  await _try(context, () async {
    id = await core.collectionCreate(name: picked);
    await collections.refresh();
  });
  return id == null ? null : (id: id!, name: picked, fresh: true);
}

// ---------------------------------------------------------------- saving into a collection

/// Which collection to save into: one of the list or a new one, which is all there is to choose
/// while there are none. [what] is the request, for the head of the sheet; [name] is offered for a
/// new collection.
Future<_Chosen?> _choose(BuildContext context, String what, {String name = ''}) async {
  await collections.refresh();
  if (!context.mounted) return null;
  final list = collections.list ?? const <CollectionInfo>[];
  if (list.isEmpty) return _create(context, done: t.interceptSave, name: name);
  // An empty id: a new one.
  final picked = await showModalBottomSheet<_Chosen>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          key: const ValueKey('collection-chooser'),
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(t.collSaveTo, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(what, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey('collection-choose-new'),
              leading: const Icon(Icons.add),
              title: Text(t.collNew),
              onTap: () => Navigator.pop(sheet, (id: '', name: '', fresh: true)),
            ),
            for (final c in list)
              ListTile(
                key: ValueKey('collection-choose-${c.id}'),
                leading: const Icon(collectionsIcon),
                title: Text(c.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(t.requestsN(c.count)),
                onTap: () => Navigator.pop(sheet, (id: c.id, name: c.name, fresh: false)),
              ),
          ],
        ),
      ),
    ),
  );
  if (picked == null || !context.mounted) return null;
  return picked.id.isEmpty ? _create(context, done: t.interceptSave, name: name) : picked;
}

/// Which variables to make of these requests on their way into [to]: null when it was left without
/// saving, and then a collection made for them goes too. Nothing is asked when there is only the
/// address of a single request to offer.
Future<List<VariableProposal>?> _askVariables(BuildContext context, _Chosen to, List<int> ids) =>
    _pickVariables(context, to, () => core.collectionPropose(id: to.id, flowIds: Int64List.fromList(ids)), several: ids.length > 1);

Future<List<VariableProposal>?> _pickVariables(
  BuildContext context,
  _Chosen to,
  Future<List<VariableProposal>> Function() find, {
  bool several = false,
}) async {
  List<VariableProposal>? found;
  await _try(context, () async => found = await find());
  final all = found;
  if (all == null || !context.mounted) return null;
  final worth = several || all.length > 1 || all.any((p) => p.known);
  if (all.isEmpty || !worth) return const [];
  final picked = await chooseVariables(context, to.id, to.name, all);
  if (picked == null && to.fresh && context.mounted) {
    await _try(context, () async {
      await core.collectionDelete(id: to.id);
      await collections.refresh();
    });
  }
  return picked;
}

/// "Save to collection" for a captured request; the core puts it into the folder of its host.
Future<void> saveFlowToCollection(BuildContext context, FlowSummary f) async {
  final messenger = ScaffoldMessenger.of(context);
  final to = await _choose(context, '${f.method} ${f.host}${f.path}');
  if (to == null || !context.mounted) return;
  final variables = await _askVariables(context, to, [f.id.toInt()]);
  if (variables == null || !context.mounted) return;
  await _try(context, () async {
    final r = await core.collectionAddFlows(id: to.id, flowIds: Int64List.fromList([f.id.toInt()]), variables: variables);
    final said = switch (r) {
      CollectionAdded(withoutBody: > 0) => t.collSavedNoBody(to.name),
      CollectionAdded(added: > 0) => t.collSavedTo(to.name),
      CollectionAdded(same: > 0) => t.collAlreadyIn(to.name),
      // The menu offers this for HTTP requests only, so this one is no longer among the captured.
      _ => t.collFlowGone,
    };
    _say(messenger, [said, if (r.variables > 0) t.collSavedVarsN(r.variables)].join(' · '));
    await collections.refresh();
  });
}

/// Long press on a host: what can be done with all of it. Nothing for one with no HTTP requests.
Future<void> showHostActions(BuildContext context, String host) async {
  final endpoints = latestPerEndpoint(capture.sessionFlows, host).length;
  if (endpoints == 0) return;
  // The host's card may leave the list meanwhile.
  context = Navigator.of(context).context;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                host,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(t.endpointsN(endpoints)),
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey('host-action-collection'),
              leading: const Icon(collectionsIcon),
              title: Text(t.collSaveTo),
              onTap: () {
                Navigator.pop(sheet);
                saveHostToCollection(context, host);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// "Save to collection" for a host: its latest request of every endpoint. A new collection is
/// offered the host as its name.
Future<void> saveHostToCollection(BuildContext context, String host) async {
  final messenger = ScaffoldMessenger.of(context);
  final to = await _choose(context, '$host · ${t.endpointsN(latestPerEndpoint(capture.sessionFlows, host).length)}', name: host);
  if (to == null || !context.mounted) return;
  // Read now: more may have come while the collection was chosen.
  final ids = [for (final f in latestPerEndpoint(capture.sessionFlows, host)) f.id.toInt()];
  final variables = await _askVariables(context, to, ids);
  if (variables == null || !context.mounted) return;
  await _try(context, () async {
    final r = await core.collectionAddFlows(id: to.id, flowIds: Int64List.fromList(ids), variables: variables);
    _say(messenger, switch (r) {
      CollectionAdded(added: > 0) => [
        t.collSavedTo(to.name),
        t.requestsN(r.added),
        if (r.variables > 0) t.collSavedVarsN(r.variables),
        if (r.withoutBody > 0) t.collNoBodyN(r.withoutBody),
      ].join(' · '),
      CollectionAdded(same: > 0) => [t.collAllIn(to.name), if (r.variables > 0) t.collSavedVarsN(r.variables)].join(' · '),
      _ => t.collFlowGone,
    });
    await collections.refresh();
  });
}

/// "Save to collection" for the request in the editor: where it is now and how it was saved (with
/// variables of the collection in it), or null when it was not saved. [cut]: its body was left
/// out, for it was not recorded whole.
Future<({CollectionPlace place, CollectionRequest request})?> saveRequestToCollection(BuildContext context, CollectionRequest request, {bool cut = false}) async {
  final messenger = ScaffoldMessenger.of(context);
  final to = await _choose(context, '${request.method} ${request.url}');
  if (to == null || !context.mounted) return null;
  final picked = await _pickVariables(
    context,
    to,
    () async => to.fresh ? const [] : knownVariables(request, await core.collectionVariables(id: to.id)),
  );
  if (picked == null || !context.mounted) return null;
  final kept = withVariables(request, picked);
  ({CollectionPlace place, CollectionRequest request})? saved;
  await _try(context, () async {
    final item = await core.collectionItemSave(id: to.id, request: kept);
    final place = (collection: to.id, item: item, name: defaultRequestName(kept.method, kept.url), autoName: true);
    saved = (place: place, request: kept);
    // A value changed on the way is the variable's from now on.
    final changed = {for (final p in picked) if (p.value != p.found) p.key: p.value};
    if (changed.isNotEmpty) {
      final now = await core.collectionVariables(id: to.id);
      await core.collectionSetVariables(id: to.id, variables: [
        for (final v in now)
          v.disabled || !changed.containsKey(v.key)
              ? v
              : CollectionVariable(key: v.key, value: changed[v.key]!, disabled: false, was: v.was, secret: v.secret, uses: v.uses),
      ]);
    }
    _say(messenger, [cut ? t.collSavedNoBody(to.name) : t.collSavedTo(to.name), if (changed.isNotEmpty) t.collSavedVarsN(changed.length)].join(' · '));
    await collections.refresh();
  });
  return saved;
}

/// Without the body and what is said about it.
CollectionRequest withoutBody(CollectionRequest r) => CollectionRequest(
  method: r.method,
  url: r.url,
  headers: [
    for (final h in r.headers)
      if (h.name.toLowerCase() != 'content-encoding') h,
  ],
  queryOff: r.queryOff,
  body: Uint8List(0),
  http1Only: r.http1Only,
  files: false,
);

/// Puts the edited [request] in the place of the one at [place], which is where it stays.
Future<CollectionPlace> updateInCollection(CollectionPlace place, CollectionRequest request) async {
  final auto = defaultRequestName(request.method, request.url);
  // Only a changed one: it may have got another name on the web page meanwhile.
  final name = place.autoName && !isDefaultName(place.name, request.method, request.url) ? auto : null;
  await core.collectionItemSave(id: place.collection, item: place.item, name: name, request: request);
  unawaited(collections.refresh());
  return (collection: place.collection, item: place.item, name: name ?? place.name, autoName: place.autoName);
}

/// A request is being read: a second tap opens no second editor.
bool _opening = false;

/// Opens a request of a collection in the editor.
Future<void> openCollectionRequest(BuildContext context, String collection, CollectionNode node) async {
  if (_opening) return;
  _opening = true;
  await _try(context, () async {
    final request = await core.collectionItemCompose(id: collection, item: node.id);
    final place = (collection: collection, item: node.id, name: node.name, autoName: isDefaultName(node.name, node.method, node.url));
    // Left meanwhile.
    if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ComposeScreen.saved(saved: request, place: place),
        ),
      ),
    );
  });
  _opening = false;
}

// ---------------------------------------------------------------- actions of a collection

Future<void> _rename(BuildContext context, CollectionInfo c) async {
  final name = await _askName(context, title: t.collRename, label: t.collName, done: t.collRename, name: c.name);
  if (name == null || name == c.name || !context.mounted) return;
  await _try(context, () async {
    await core.collectionRename(id: c.id, name: name);
    await collections.refresh();
  });
}

/// Whether an export has the values of the variables; null when it was called off.
Future<bool?> _askValues(BuildContext context) => showDialog<bool>(
  context: context,
  builder: (c) => AlertDialog(
    key: const ValueKey('collection-export-values'),
    title: Text(t.collExportTitle),
    scrollable: true,
    content: Text(t.collExportText),
    actions: [
      TextButton(onPressed: () => Navigator.pop(c), child: Text(t.cancel)),
      TextButton(key: const ValueKey('collection-export-with'), onPressed: () => Navigator.pop(c, true), child: Text(t.collExportWith)),
      FilledButton(
        key: const ValueKey('collection-export-empty'),
        onPressed: () => Navigator.pop(c, false),
        child: Text(t.collExportEmpty),
      ),
    ],
  ),
);

Future<void> _export(BuildContext context, CollectionInfo c) => _try(context, () async {
  final messenger = ScaffoldMessenger.of(context);
  var values = true;
  // Tokens are among them: whoever gets the file could use them.
  if ((await core.collectionVariables(id: c.id)).any((v) => v.value.isNotEmpty)) {
    if (!context.mounted) return;
    final picked = await _askValues(context);
    if (picked == null) return;
    values = picked;
  }
  final json = await core.collectionExport(id: c.id, values: values);
  final name = c.name.replaceAll(RegExp(r'[\x00-\x1f\x7f/\\:*?"<>|]'), '_').characters.take(60).toString();
  final path = await Host.saveFile('$name.postman_collection.json', Uint8List.fromList(utf8.encode(json)));
  _say(messenger, t.savedTo(path));
});

/// True when it was deleted.
Future<bool> _delete(BuildContext context, CollectionInfo c) async {
  if (!await _askDelete(context, c.name, t.collDeleteText(c.count)) || !context.mounted) return false;
  return _try(context, () async {
    await core.collectionDelete(id: c.id);
    await collections.refresh();
  });
}

/// The "⋮" of a collection, in the list and over its tree.
class _CollectionMenu extends StatelessWidget {
  const _CollectionMenu({super.key, required this.collection, this.color, this.onDeleted});
  final CollectionInfo collection;
  final Color? color;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    // The dense theme would make it smaller than a finger.
    style: IconButton.styleFrom(visualDensity: VisualDensity.standard),
    iconColor: color,
    onSelected: (v) async {
      switch (v) {
        case 'rename':
          await _rename(context, collection);
        case 'variables':
          await openVariables(context, collection.id);
        case 'export':
          await _export(context, collection);
        case 'delete':
          if (await _delete(context, collection)) onDeleted?.call();
      }
    },
    itemBuilder: (_) => [
      PopupMenuItem(value: 'rename', child: Text(t.collRename)),
      PopupMenuItem(value: 'variables', child: Text(t.collVars)),
      PopupMenuItem(value: 'export', child: Text(t.collExport)),
      PopupMenuItem(value: 'delete', child: Text(t.delete)),
    ],
  );
}

/// Keeps [collections] fresh while a screen shows them: the web page may change them too.
mixin _Fresh<W extends StatefulWidget> on State<W> {
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    unawaited(collections.refresh());
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => collections.refresh());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}

// ---------------------------------------------------------------- the list

/// The collections by name: a tap opens one; a new one, import and what can be done with each.
class CollectionsScreen extends StatefulWidget {
  const CollectionsScreen({super.key});

  @override
  State<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends State<CollectionsScreen> with _Fresh {
  Future<void> _import() => _try(context, () async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await Host.pickFile();
      if (picked == null) return;
      final c = await core.collectionImport(json: utf8.decode(picked.bytes));
      _say(messenger, t.collImported(c.name, c.count));
      await collections.refresh();
    } on FormatException {
      _say(messenger, t.collErrNotJson);
    } on PlatformException catch (e) {
      debugPrint('pickFile: ${e.code}: ${e.message}');
      _say(messenger, e.code == 'too_large' ? t.collErrTooLarge(_importMb) : t.fileReadFailed);
    }
  });

  List<Widget> get _buttons => [
    FilledButton.tonalIcon(
      key: const ValueKey('collections-new'),
      style: FilledButton.styleFrom(visualDensity: VisualDensity.standard),
      onPressed: () => _create(context),
      icon: const Icon(Icons.add),
      label: Text(t.collNew),
    ),
    OutlinedButton.icon(
      key: const ValueKey('collections-import'),
      style: OutlinedButton.styleFrom(visualDensity: VisualDensity.standard),
      onPressed: _import,
      icon: const Icon(Icons.file_open_outlined),
      label: Text(t.collImport),
    ),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: collections,
    builder: (context, _) {
      final list = collections.list;
      return HidingScaffold(
        appBar: AppBar(title: screenTitle(t.collections)),
        body: (context) => switch (list) {
          null => const Center(child: CircularProgressIndicator()),
          [] => EmptyState(
            icon: collectionsIcon,
            title: t.collEmptyTitle,
            text: t.collEmptyText,
            extra: Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: _buttons),
          ),
          _ => ListView.builder(
            padding: clearOfBars(context, const EdgeInsets.fromLTRB(10, 8, 10, 32)),
            itemCount: list.length + 1,
            itemBuilder: (context, i) => i < list.length
                ? _CollectionTile(key: ValueKey('collection-${list[i].id}'), collection: list[i])
                : Padding(
                    padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                    child: Wrap(spacing: 10, runSpacing: 10, children: _buttons),
                  ),
          ),
        },
      );
    },
  );
}

class _CollectionTile extends StatelessWidget {
  const _CollectionTile({super.key, required this.collection});
  final CollectionInfo collection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CollectionScreen(id: collection.id))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
          child: Row(
            children: [
              Icon(collectionsIcon, color: scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      collection.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(t.requestsN(collection.count), style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              _CollectionMenu(key: ValueKey('collection-menu-${collection.id}'), collection: collection, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- the tree

/// One collection: its folders, which fold, and the requests in them. A tap opens a request in the
/// editor, a long press offers to rename or delete.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key, required this.id});
  final String id;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> with _Fresh {
  /// A collection with more requests opens with its folders folded: the hosts are seen at once.
  static const _openUpTo = 30;

  /// Folders the user folded or unfolded, over [_openAtFirst].
  final _turned = <String>{};
  bool? _openAtFirst;

  bool _isOpen(String folder) => (_openAtFirst ?? true) != _turned.contains(folder);

  Future<void> _itemActions(CollectionNode n, int requests) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) {
        final error = Theme.of(sheet).colorScheme.error;
        final url = splitRequestUrl(n.url);
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(
                    n.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    n.folder ? t.requestsN(requests) : '${url.host}${url.path}${url.query}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const ValueKey('collection-item-rename'),
                  leading: const Icon(Icons.drive_file_rename_outline),
                  title: Text(t.collRename),
                  onTap: () => Navigator.pop(sheet, 'rename'),
                ),
                ListTile(
                  key: const ValueKey('collection-item-delete'),
                  leading: Icon(Icons.delete_outline, color: error),
                  title: Text(t.delete, style: TextStyle(color: error)),
                  onTap: () => Navigator.pop(sheet, 'delete'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (action == null || !mounted) return;
    if (action == 'rename') {
      final name = await _askName(context, title: t.collRename, label: t.name, done: t.collRename, name: n.name);
      if (name == null || name == n.name || !mounted) return;
      await _try(context, () async {
        await core.collectionItemRename(id: widget.id, item: n.id, name: name);
        await collections.refresh();
      });
      return;
    }
    if (!await _askDelete(context, n.name, n.folder ? t.collDeleteFolderText(requests) : t.collDeleteRequestText) || !mounted) return;
    await _try(context, () async {
      await core.collectionItemDelete(id: widget.id, item: n.id);
      await collections.refresh();
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: collections,
    builder: (context, _) {
      final c = collections.of(widget.id);
      if (c == null) {
        return Scaffold(
          appBar: AppBar(),
          // Deleted on the web page while it was open here.
          body: Center(
            child: collections.list == null
                ? const CircularProgressIndicator()
                : Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(t.collError('The collection is not there'), textAlign: TextAlign.center),
                  ),
          ),
        );
      }
      _openAtFirst ??= c.count <= _openUpTo;
      final rows = _rowsOf(c.nodes, _isOpen);
      final theme = Theme.of(context);
      return HidingScaffold(
        appBar: AppBar(
          title: Text(c.name),
          actions: [
            _CollectionMenu(
              key: const ValueKey('collection-menu'),
              collection: c,
              onDeleted: () {
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          ],
        ),
        body: (context) => rows.isEmpty
            ? ListView(
                padding: clearOfBars(context, const EdgeInsets.fromLTRB(16, 16, 16, 32)),
                children: [Text(t.collNoRequests, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant))],
              )
            : ListView.builder(
                padding: clearOfBars(context, const EdgeInsets.fromLTRB(10, 4, 10, 32)),
                itemCount: rows.length,
                itemBuilder: (context, i) {
                  final r = rows[i];
                  final n = r.node;
                  return n.folder
                      ? _FolderRow(
                          key: ValueKey('collection-folder-${n.id}'),
                          row: r,
                          open: _isOpen(n.id),
                          onTap: () => setState(() => _turned.contains(n.id) ? _turned.remove(n.id) : _turned.add(n.id)),
                          onLongPress: () => _itemActions(n, r.requests),
                        )
                      : _RequestRow(
                          key: ValueKey('collection-request-${n.id}'),
                          row: r,
                          onTap: () => openCollectionRequest(context, c.id, n),
                          onLongPress: () => _itemActions(n, 0),
                        );
                },
              ),
      );
    },
  );
}

/// A line of the tree: how deep it is, the name of the folder it is in, and how many requests a
/// folder has with those in its folders.
typedef _TreeRow = ({CollectionNode node, int depth, String? folder, int requests});

/// The lines to show of [nodes] (a folder comes before what is in it): without what is in a folder
/// that is not [open].
List<_TreeRow> _rowsOf(List<CollectionNode> nodes, bool Function(String folder) open) {
  final counts = <String, int>{};
  for (final n in nodes.reversed) {
    final parent = n.parent;
    if (parent != null) counts[parent] = (counts[parent] ?? 0) + (n.folder ? counts[n.id] ?? 0 : 1);
  }
  final rows = <_TreeRow>[];
  // The folders whose content shows.
  final shown = <String, ({int depth, String name})>{};
  for (final n in nodes) {
    final parent = n.parent == null ? null : shown[n.parent];
    if (n.parent != null && parent == null) continue;
    final depth = parent == null ? 0 : parent.depth + 1;
    if (n.folder && open(n.id)) shown[n.id] = (depth: depth, name: n.name);
    rows.add((node: n, depth: depth, folder: parent?.name, requests: counts[n.id] ?? 0));
  }
  return rows;
}

/// How far a line is moved in; deep folders stop moving, or a narrow phone would have no room.
double _indent(int depth) => 16.0 * (depth > 5 ? 5 : depth);

class _FolderRow extends StatelessWidget {
  const _FolderRow({super.key, required this.row, required this.open, required this.onTap, required this.onLongPress});
  final _TreeRow row;
  final bool open;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: _indent(row.depth), top: row.depth == 0 ? 6 : 0),
      child: Semantics(
        expanded: open,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.base),
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 10, 6),
              child: Row(
                children: [
                  Icon(open ? Icons.expand_more : Icons.chevron_right, size: 20, color: scheme.outline),
                  const SizedBox(width: 4),
                  Icon(open ? Icons.folder_open_outlined : Icons.folder_outlined, size: 20, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      row.node.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    t.count(row.requests),
                    semanticsLabel: t.requestsN(row.requests),
                    style: plain.copyWith(fontSize: 11.5, color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A request as in the traffic: the method and the path; under them the name it was given and the
/// host, when the folder does not say it.
class _RequestRow extends StatelessWidget {
  const _RequestRow({super.key, required this.row, required this.onTap, required this.onLongPress});
  final _TreeRow row;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final n = row.node;
    final url = splitRequestUrl(n.url);
    // The address is in a variable, and the folder has the name of the host.
    final baseOfFolder = RegExp(r'^\{\{[^{}]+\}\}$').hasMatch(url.host) && (row.folder?.contains('.') ?? false);
    final under = [
      if (!isDefaultName(n.name, n.method, n.url)) n.name,
      if (url.host.isNotEmpty && url.host.toLowerCase() != row.folder?.trim().toLowerCase() && !baseOfFolder) url.host,
    ].join(' · ');
    return Card(
      margin: EdgeInsetsDirectional.fromSTEB(_indent(row.depth), 3, 0, 3),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  // The badge is on the first line of a path that wraps, at any text size.
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Pill(n.method, tone: methodTone(context, n.method)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(children: variableSpans(context, url.path, shown: breakable)),
                            if (url.query.isNotEmpty)
                              TextSpan(
                                children: variableSpans(context, url.query, shown: breakable),
                                style: TextStyle(fontWeight: FontWeight.w400, color: scheme.onSurfaceVariant),
                              ),
                          ],
                        ),
                        semanticsLabel: '${url.path}${url.query}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: plain.copyWith(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurface),
                      ),
                    ),
                  ],
                ),
                if (under.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    under,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
