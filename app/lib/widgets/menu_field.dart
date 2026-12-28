import 'package:flutter/material.dart';

/// A value chosen from a menu that drops DOWN under the field.
///
/// Material's [DropdownButton] always opens its menu OVER the field; this uses a
/// [PopupMenuButton] instead, so it honours the app's popupMenuTheme
/// (position: under) like every other menu in the app. [T] must be non-null,
/// because a [PopupMenuButton] reads a null selection as a dismissal: use a
/// sentinel value for an "unset" entry (see the method field in the mock editor).
class MenuField<T extends Object> extends StatelessWidget {
  const MenuField({super.key, required this.value, required this.labels, required this.onChanged, this.fill = true});

  final T value;

  /// Each value and the widget that shows it, in the menu's order. The one that
  /// matches [value] is also shown in the field itself.
  final Map<T, Widget> labels;
  final ValueChanged<T> onChanged;

  /// Stretch to fill the width, with the caret at the far end (a form field).
  /// When false, hug the current label and caret so the whole tappable area,
  /// and therefore the menu that opens under it, sits right beneath them
  /// (a settings row, where the field shares a line with a title).
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final current = labels[value] ?? const SizedBox.shrink();
    return PopupMenuButton<T>(
      initialValue: value,
      tooltip: '',
      padding: EdgeInsets.zero,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final e in labels.entries) PopupMenuItem<T>(value: e.key, child: e.value),
      ],
      child: fill
          ? Row(children: [Expanded(child: current), const Icon(Icons.arrow_drop_down)])
          : Row(mainAxisSize: MainAxisSize.min, children: [Flexible(child: current), const Icon(Icons.arrow_drop_down)]),
    );
  }
}
