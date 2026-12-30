import 'package:flutter/material.dart';

import '../l10n.dart';

class _Undos {
  /// On screen, or on their way in or out of it.
  int open = 0;

  /// The last message that came meanwhile.
  SnackBar? late;
}

final _undos = Expando<_Undos>();

/// Whether an "Undo" is on the screen of [messenger]: nothing may take it away before its time.
bool undoShown(ScaffoldMessengerState messenger) => (_undos[messenger]?.open ?? 0) > 0;

/// Shows [bar], which offers "Undo", in the place of the message on screen.
Future<SnackBarClosedReason> showUndo(ScaffoldMessengerState messenger, SnackBar bar) async {
  final undos = _undos[messenger] ??= _Undos();
  messenger.hideCurrentSnackBar();
  undos.open++;
  final reason = await messenger.showSnackBar(bar).closed;
  undos.open--;
  final late = undos.late;
  if (undos.open == 0 && late != null) {
    undos.late = null;
    if (messenger.mounted) messenger.showSnackBar(late);
  }
  return reason;
}

/// Shows [bar] at once in the place of the message on screen, but only after an "Undo": it waits
/// outside of the queue, so that the "Undo" of the next swipe comes before it.
void showAfterUndo(ScaffoldMessengerState messenger, SnackBar bar) {
  if (!messenger.mounted) return;
  if (undoShown(messenger)) {
    _undos[messenger]!.late = bar;
    return;
  }
  messenger
    ..removeCurrentSnackBar()
    ..showSnackBar(bar);
}

/// Says what a swipe took away and offers Undo. [gone] deletes it for good once that is over: the
/// snack bar went, or the screen it was swiped on was left.
void offerUndo(BuildContext context, String text, {required VoidCallback undo, required VoidCallback gone}) {
  final messenger = ScaffoldMessenger.of(context);
  var offered = true;
  showUndo(
    messenger,
    SnackBar(
      content: Text(text),
      persist: false,
      action: SnackBarAction(label: t.undo, onPressed: undo),
    ),
  ).then((reason) {
    if (offered && reason != SnackBarClosedReason.action) gone();
    offered = false;
  });
  ModalRoute.of(context)?.popped.then((_) {
    if (!offered) return;
    offered = false;
    gone();
    messenger.hideCurrentSnackBar();
  });
}
