import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'format.dart';
import 'l10n.dart';
import 'main.dart';
import 'screens/collections.dart';
import 'screens/compose.dart';
import 'screens/flow_detail.dart';
import 'screens/mocks.dart';
import 'src/rust/api.dart' as core;
import 'src/rust/api/model.dart';
import 'widgets/undo_bar.dart';

/// The requests being sent again now: a second tap does not send one twice.
final replaying = ValueNotifier<Set<int>>(const {});

/// Sends the flow's request again and opens the result, unless the user went on to another screen
/// meanwhile: then it only says that it was sent. That it is on its way [replaying] shows.
Future<void> replayFlow(BuildContext context, int id, {ModalRoute<Object?>? from}) async {
  if (replaying.value.contains(id)) return;
  replaying.value = {...replaying.value, id};
  final messenger = ScaffoldMessenger.of(context);
  final nav = Navigator.of(context);
  final route = from ?? ModalRoute.of(context);
  void open(int id, {bool repeated = false}) => nav.push(MaterialPageRoute(builder: (_) => FlowDetailScreen(id: id, repeated: repeated)));
  void say(SnackBar bar) => showAfterUndo(messenger, bar);

  // After an "Undo" it would come late.
  if (!undoShown(messenger)) say(SnackBar(content: Text(t.sending), duration: const Duration(seconds: 1)));
  try {
    final newId = await core.replayFlow(id: id);
    if (route == null || route.isCurrent) {
      open(newId, repeated: true);
    } else {
      say(SnackBar(
        content: Text(t.sent),
        action: SnackBarAction(label: t.show, onPressed: () => nav.mounted ? open(newId) : null),
        persist: false,
      ));
    }
  } catch (e) {
    say(SnackBar(content: Text(coreErrorText(e))));
  } finally {
    replaying.value = {...replaying.value}..remove(id);
  }
}

/// The counts offered for repeating a request, besides one.
const replayCounts = [5, 10, 25, 50, 100];

/// Asks how many times to repeat the request: one of [replayCounts], or a number of the user's own.
/// Null if the user backed out.
Future<int?> pickReplayCount(BuildContext context) async {
  final picked = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(t.replayCountTitle, style: Theme.of(sheet).textTheme.titleMedium),
            ),
          ),
          for (final n in replayCounts)
            ListTile(
              leading: const Icon(Icons.repeat),
              title: Text('×$n'),
              onTap: () => Navigator.pop(sheet, n),
            ),
          ListTile(
            leading: const Icon(Icons.tune),
            title: Text(t.replayCustom),
            onTap: () => Navigator.pop(sheet, -1),
          ),
        ],
      ),
    ),
  );
  if (picked == null) return null;
  if (picked != -1) return picked;
  if (!context.mounted) return null;
  return _askCustomCount(context);
}

Future<int?> _askCustomCount(BuildContext context) async {
  final controller = TextEditingController();
  final n = await showDialog<int>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(t.replayCustomTitle),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onSubmitted: (_) => Navigator.pop(c, int.tryParse(controller.text)),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(MaterialLocalizations.of(c).cancelButtonLabel)),
        FilledButton(onPressed: () => Navigator.pop(c, int.tryParse(controller.text)), child: Text(MaterialLocalizations.of(c).okButtonLabel)),
      ],
    ),
  );
  controller.dispose();
  return (n != null && n >= 1) ? n : null;
}

/// Sends the flow's request [count] times, one after another, with a dialog that shows the
/// progress and can stop it. A [count] of one is a plain [replayFlow].
Future<void> replayFlowTimes(BuildContext context, int id, int count) async {
  if (count <= 1) return replayFlow(context, id);
  if (replaying.value.contains(id)) return;
  replaying.value = {...replaying.value, id};
  final messenger = ScaffoldMessenger.of(context);
  final nav = Navigator.of(context);
  var done = 0, ok = 0;
  var cancelled = false, closed = false;
  void Function(void Function())? refresh;
  BuildContext? dialogContext;
  int? lastId;
  void closeDialog() {
    if (closed) return;
    closed = true;
    final c = dialogContext;
    if (c != null && Navigator.of(c).canPop()) Navigator.of(c).pop();
  }

  unawaited(showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: StatefulBuilder(builder: (c, setD) {
        dialogContext = c;
        refresh = setD;
        return AlertDialog(
          title: Text(t.replayTimes),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(value: done / count),
              const SizedBox(height: 16),
              Text(t.replayProgress(done, count)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                cancelled = true;
                closeDialog();
              },
              child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
            ),
          ],
        );
      }),
    ),
  ).then((_) => closed = true));

  try {
    for (var i = 0; i < count && !cancelled; i++) {
      try {
        lastId = await core.replayFlow(id: id);
        ok++;
      } catch (_) {}
      done++;
      if (!closed) {
        try {
          refresh?.call(() {});
        } catch (_) {}
      }
    }
  } finally {
    replaying.value = {...replaying.value}..remove(id);
    closeDialog();
  }
  final last = lastId;
  showAfterUndo(
    messenger,
    SnackBar(
      content: Text(t.replayDoneN(ok, count)),
      action: last != null
          ? SnackBarAction(
              label: t.show,
              onPressed: () => nav.mounted ? nav.push(MaterialPageRoute(builder: (_) => FlowDetailScreen(id: last))) : null,
            )
          : null,
    ),
  );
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
        .showSnackBar(SnackBar(content: Text(c.contains('--data-binary @body.bin') ? t.curlBodyFile : t.copied('cURL'))));
}

/// Long press on a row: everything that can be done with one flow. "Only this host / app" filter
/// the traffic list: [filters] false leaves them out (a list those filters do not apply to).
Future<void> showFlowActions(BuildContext context, FlowSummary f, {bool filters = true}) async {
  final id = f.id.toInt();
  final http = f.method.isNotEmpty;
  final route = ModalRoute.of(context);
  // The row may leave the list while the menu is open: what is chosen there is done all the same.
  context = Navigator.of(context).context;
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
                    replayFlow(context, id, from: route);
                  },
                ),
                ListTile(
                  key: const ValueKey('flow-action-replay-times'),
                  leading: const Icon(Icons.repeat),
                  title: Text(t.replayTimes),
                  onTap: () async {
                    close();
                    final n = await pickReplayCount(context);
                    if (n != null && context.mounted) replayFlowTimes(context, id, n);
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

