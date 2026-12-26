import 'package:flutter/material.dart';

import '../l10n.dart';

/// Asks before "back" throws away what was typed on an editor's screen. A screen that closes
/// itself (saved, decided, deleted) does it with Navigator.pop, which is not asked about.
class LeaveGuard extends StatelessWidget {
  const LeaveGuard({super.key, required this.changed, required this.child});

  /// Whether there is something to lose. Looked at when the user goes back: typing in a field does
  /// not rebuild the screen.
  final bool Function() changed;
  final Widget child;

  Future<void> _back(BuildContext context) async {
    final route = ModalRoute.of(context);
    if (changed() && !await askLeave(context)) return;
    // The screen may have closed by itself meanwhile.
    if (context.mounted && (route?.isCurrent ?? true)) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _back(context);
    },
    child: child,
  );
}

/// "Discard the changes?": true to discard them.
Future<bool> askLeave(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        key: const ValueKey('leave-confirm'),
        title: Text(t.leaveEditTitle),
        scrollable: true,
        content: Text(t.leaveEditText),
        actions: [
          TextButton(key: const ValueKey('leave-stay'), onPressed: () => Navigator.pop(dialog, false), child: Text(t.leaveEditStay)),
          FilledButton(key: const ValueKey('leave-discard'), onPressed: () => Navigator.pop(dialog, true), child: Text(t.leaveEditLeave)),
        ],
      ),
    ) ??
    false;
