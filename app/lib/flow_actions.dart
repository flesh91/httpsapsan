import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n.dart';
import 'main.dart';
import 'screens/collections.dart';
import 'screens/compose.dart';
import 'screens/flow_detail.dart';
import 'screens/mocks.dart';
import 'src/rust/api.dart' as core;
import 'src/rust/api/model.dart';

/// Sends the flow's request again and opens the result.
Future<void> replayFlow(BuildContext context, int id) async {
  final messenger = ScaffoldMessenger.of(context);
  final nav = Navigator.of(context);
  messenger.showSnackBar(
    SnackBar(content: Text(t.sending), duration: const Duration(seconds: 1)),
  );
  try {
    final newId = await core.replayFlow(id: id);
    nav.push(MaterialPageRoute(builder: (_) => FlowDetailScreen(id: newId)));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('$e')));
  }
}

Future<void> editAndSend(BuildContext context, int id) async {
  final request = await core.composeFrom(id: id);
  if (request == null || !context.mounted) return;
  Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ComposeScreen(initial: request, sourceId: id)));
}

Future<void> copyCurl(BuildContext context, int id) async {
  final c = await core.flowCurl(id: id);
  if (c == null) return;
  await Clipboard.setData(ClipboardData(text: c));
  if (context.mounted)
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.copied('cURL'))));
}

/// Long press on a row: everything that can be done with one flow. "Only this host / app" filter
/// the traffic list: [filters] false leaves them out (a list those filters do not apply to).
Future<void> showFlowActions(BuildContext context, FlowSummary f, {bool filters = true}) async {
  final id = f.id.toInt();
  final http = f.method.isNotEmpty;
  await showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (sheet) {
      void close() => Navigator.pop(sheet);
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  '${f.method} ${f.host}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  f.path,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(
                  f.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                ),
                title: Text(f.pinned ? t.unpin : t.pin),
                onTap: () {
                  close();
                  capture.pin(id, !f.pinned);
                },
              ),
              if (http) ...[
                ListTile(
                  leading: const Icon(Icons.replay),
                  title: Text(t.replay),
                  onTap: () {
                    close();
                    replayFlow(context, id);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: Text(t.editAndSend),
                  onTap: () {
                    close();
                    editAndSend(context, id);
                  },
                ),
                if (f.protocol != 'WebSocket')
                  ListTile(
                    key: const ValueKey('flow-action-mock'),
                    leading: const Icon(mocksIcon),
                    title: Text(t.mockFromRequest),
                    onTap: () {
                      close();
                      createMockFromFlow(context, id);
                    },
                  ),
                if (f.protocol != 'WebSocket')
                  ListTile(
                    key: const ValueKey('flow-action-collection'),
                    leading: const Icon(collectionsIcon),
                    title: Text(t.collSaveTo),
                    onTap: () {
                      close();
                      saveFlowToCollection(context, f);
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.terminal),
                  title: Text(t.copyCurl),
                  onTap: () {
                    close();
                    copyCurl(context, id);
                  },
                ),
              ],
              if (filters)
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: Text(t.onlyThisHost),
                  subtitle: Text(f.host),
                  onTap: () {
                    close();
                    capture.filter.hosts..clear()..add(f.host);
                    capture.filterChanged();
                  },
                ),
              ListTile(
                leading: const Icon(Icons.track_changes),
                title: Text(t.addToScope),
                subtitle: Text(f.host),
                onTap: () {
                  close();
                  capture.addToScope(f.host);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t.addedToScope(f.host))),
                  );
                },
              ),
              if (filters && f.app != null)
                ListTile(
                  leading: const Icon(Icons.apps),
                  title: Text(t.onlyThisApp),
                  subtitle: Text(f.app!.label),
                  onTap: () {
                    close();
                    capture.filter.apps..clear()..add(f.app!.package);
                    capture.filterChanged();
                  },
                ),
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(sheet).colorScheme.error,
                ),
                title: Text(
                  t.delete,
                  style: TextStyle(color: Theme.of(sheet).colorScheme.error),
                ),
                onTap: () {
                  close();
                  capture.delete(id);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

