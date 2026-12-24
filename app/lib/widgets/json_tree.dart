import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'highlight.dart';

/// Collapsible JSON tree: objects and arrays open on tap, children are built only when open.
class JsonTree extends StatelessWidget {
  const JsonTree({super.key, required this.value});
  final Object? value;

  @override
  Widget build(BuildContext context) => _Node(name: null, value: value, depth: 0, startOpen: true);
}

class _Node extends StatefulWidget {
  const _Node({required this.name, required this.value, required this.depth, this.startOpen = false});
  final String? name;
  final Object? value;
  final int depth;
  final bool startOpen;

  @override
  State<_Node> createState() => _NodeState();
}

class _NodeState extends State<_Node> {
  late bool _open = widget.startOpen || widget.depth < 1;

  @override
  Widget build(BuildContext context) {
    final c = CodeColors(Theme.of(context).look);
    final v = widget.value;
    final isContainer = v is Map || v is List;
    final indent = EdgeInsets.only(left: widget.depth == 0 ? 0 : 14);
    final key = widget.name == null
        ? const <InlineSpan>[]
        : [
            TextSpan(text: widget.name, style: TextStyle(color: c.key, fontWeight: FontWeight.w600)),
            TextSpan(text: ': ', style: TextStyle(color: c.punct)),
          ];
    if (!isContainer) {
      final (text, color) = switch (v) {
        String s => ('"$s"', c.string),
        num n => ('$n', c.number),
        bool b => ('$b', c.literal),
        null => ('null', c.literal),
        _ => ('$v', c.punct),
      };
      return Padding(
        padding: indent.add(const EdgeInsets.symmetric(vertical: 1)),
        child: GestureDetector(
          onLongPress: () => Clipboard.setData(ClipboardData(text: v is String ? v : text)),
          child: SelectableText.rich(TextSpan(style: mono, children: [...key, TextSpan(text: text, style: TextStyle(color: color))])),
        ),
      );
    }
    final entries = v is Map ? v.entries.map((e) => (e.key.toString(), e.value)).toList() : [for (var i = 0; i < (v as List).length; i++) ('$i', v[i])];
    final open = v is Map ? '{' : '[';
    final close = v is Map ? '}' : ']';
    final summary = v is Map ? '${entries.length} keys' : '${entries.length} items';
    return Padding(
      padding: indent,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(_open ? Icons.arrow_drop_down : Icons.arrow_right, size: 18, color: c.punct),
              Flexible(
                child: Text.rich(TextSpan(style: mono, children: [
                  ...key,
                  TextSpan(text: open, style: TextStyle(color: c.punct)),
                  if (!_open) TextSpan(text: ' $summary ', style: TextStyle(color: c.comment, fontStyle: FontStyle.italic)),
                  if (!_open) TextSpan(text: close, style: TextStyle(color: c.punct)),
                ])),
              ),
            ]),
          ),
        ),
        if (_open) ...[
          for (final (k, child) in entries.take(2000)) _Node(name: k, value: child, depth: widget.depth + 1),
          if (entries.length > 2000) Padding(padding: const EdgeInsets.only(left: 14), child: Text('… ${entries.length - 2000}', style: mono)),
          Padding(padding: const EdgeInsets.only(left: 4), child: Text(close, style: mono.copyWith(color: c.punct))),
        ],
      ]),
    );
  }
}
