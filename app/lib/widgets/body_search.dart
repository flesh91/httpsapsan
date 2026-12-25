import 'package:flutter/material.dart';

import '../l10n.dart';
import 'common.dart';

/// The search field above a body: the query, which match of how many, arrows to step through
/// them and a button to clear. It takes the whole width; when the counter and the arrows would
/// leave the query less than about ten characters (a narrow phone, a large system font) they
/// move to a line under the field.
class BodySearchField extends StatelessWidget {
  const BodySearchField({
    super.key,
    required this.controller,
    required this.query,
    required this.count,
    required this.current,
    required this.onChanged,
    required this.onSubmitted,
    required this.onStep,
    required this.onClear,
  });

  final TextEditingController controller;

  /// The query the matches are for (the field may already hold newer text).
  final String query;
  final int count;
  final int current;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final ValueChanged<int> onStep;
  final VoidCallback onClear;

  static const _button = 32.0;
  static const _prefix = 36.0;
  static const _padding = 16.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final has = query.isNotEmpty;
    final scaler = MediaQuery.textScalerOf(context);
    // The counter follows a large font only part of the way.
    final counterScale = scaler.clamp(maxScaleFactor: 1.3);
    final inputStyle = plain.copyWith(fontSize: 13);
    final counterStyle = plain.copyWith(fontSize: 11.5, color: count == 0 ? scheme.error : scheme.onSurfaceVariant);
    final counterText = count == 0 ? '0/0' : '${current + 1}/$count';

    Widget button(String tip, IconData icon, VoidCallback onPressed) => IconButton(
          tooltip: tip,
          constraints: const BoxConstraints.tightFor(width: _button, height: _button),
          padding: EdgeInsets.zero,
          iconSize: 18,
          icon: Icon(icon),
          onPressed: onPressed,
        );
    // Without matches there is nothing to step through.
    final counter = <Widget>[
      Semantics(
        label: count == 0 ? t.noMatches : null,
        child: Text(counterText, textScaler: counterScale, style: counterStyle, maxLines: 1),
      ),
      if (count > 0) ...[
        button(t.prevMatch, Icons.keyboard_arrow_up, () => onStep(-1)),
        button(t.nextMatch, Icons.keyboard_arrow_down, () => onStep(1)),
      ] else
        const SizedBox(width: 4),
    ];

    return LayoutBuilder(builder: (context, c) {
      var below = false;
      if (has && c.maxWidth.isFinite) {
        double widthOf(String s, TextStyle style, TextScaler scale) {
          final tp = TextPainter(text: TextSpan(text: s, style: style), textScaler: scale, textDirection: TextDirection.ltr, maxLines: 1)
            ..layout();
          final w = tp.width;
          tp.dispose();
          return w;
        }

        final suffix = widthOf(counterText, counterStyle, counterScale) + (count > 0 ? 2 * _button : 4) + _button + 2;
        final room = c.maxWidth - _prefix - _padding - suffix;
        below = room < widthOf('0000000000', inputStyle, scaler);
      }
      final outline = OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.base), borderSide: BorderSide(color: scheme.outline));
      // The field stays the first child whether or not the counter moves under it, so typing
      // keeps the focus.
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: controller,
          style: inputStyle,
          textInputAction: TextInputAction.search,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          decoration: InputDecoration(
            isDense: true,
            hintText: t.searchInBody,
            prefixIcon: const Icon(Icons.search, size: 18),
            prefixIconConstraints: const BoxConstraints(minWidth: _prefix),
            filled: true,
            fillColor: scheme.surfaceContainerLowest,
            contentPadding: const EdgeInsets.symmetric(horizontal: _padding / 2, vertical: 10),
            border: outline,
            enabledBorder: outline,
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.base), borderSide: BorderSide(color: scheme.primary, width: 1.5)),
            suffixIcon: !has
                ? null
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    if (!below) ...counter,
                    button(t.clearSearch, Icons.close, onClear),
                    const SizedBox(width: 2),
                  ]),
          ),
        ),
        if (below) Row(mainAxisAlignment: MainAxisAlignment.end, children: counter),
      ]);
    });
  }
}
