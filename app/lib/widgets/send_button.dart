import 'package:flutter/material.dart';

const double _disc = 30;
const double _gap = 4;

/// Sends the request of the composer: a small sister of the capture button, a pill with a play
/// sign on a darker disc.
class SendButton extends StatelessWidget {
  const SendButton({super.key, required this.label, required this.onPressed, this.busy = false});

  final String label;
  final VoidCallback? onPressed;

  /// While the request is on its way: a spinner on the disc, and no taps.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final off = busy || onPressed == null;
    return FilledButton(
      onPressed: off ? null : onPressed,
      style: FilledButton.styleFrom(
        shape: const StadiumBorder(),
        // The disc has the same gap at the left, above and below, so that it repeats the round end
        // of the pill; a denser layout must not change the height alone.
        visualDensity: VisualDensity.standard,
        minimumSize: const Size(0, _disc + 2 * _gap),
        padding: const EdgeInsetsDirectional.fromSTEB(_gap, _gap, 16, _gap),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          key: const ValueKey('send-disc'),
          width: _disc,
          height: _disc,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: off ? scheme.onSurface.withValues(alpha: 0.08) : Color.alphaBlend(Colors.black.withValues(alpha: 0.28), scheme.primary),
          ),
          child: busy
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.play_arrow_rounded, size: 20),
        ),
        const SizedBox(width: 8),
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}
