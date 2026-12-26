import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../json_text.dart';
import 'common.dart';
import 'highlight.dart';

/// Collapsible JSON tree: objects and arrays open on tap, children are built only when open.
/// [value] is a [JsonNode] (shown as it is written), or maps and lists made for the tree.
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
    final isObject = v is Map || (v is JsonNode && v.isObject);
    final isContainer = isObject || v is List || (v is JsonNode && v.isArray);
    final indent = EdgeInsets.only(left: widget.depth == 0 ? 0 : 14);
    final key = widget.name == null
        ? const <InlineSpan>[]
        : [
            TextSpan(text: widget.name, style: TextStyle(color: c.key, fontWeight: FontWeight.w600)),
            TextSpan(text: ': ', style: TextStyle(color: c.punct)),
          ];
    if (!isContainer) {
      final string = v is JsonNode && v.isString ? v.string : (v is String ? v : null);
      final (text, color) = switch (string ?? v) {
        JsonNode n => (n.source, const {'true', 'false', 'null'}.contains(n.source) ? c.literal : c.number),
        String s => ('"$s"', c.string),
        num n => ('$n', c.number),
        bool b => ('$b', c.literal),
        null => ('null', c.literal),
        _ => ('$v', c.punct),
      };
      return Padding(
        padding: indent.add(const EdgeInsets.symmetric(vertical: 1)),
        child: GestureDetector(
          onLongPress: () => Clipboard.setData(ClipboardData(text: string ?? text)),
          child: SelectableText.rich(TextSpan(style: mono, children: [...key, TextSpan(text: text, style: TextStyle(color: color))])),
        ),
      );
    }
    final (entries, count) = switch (v) {
      JsonNode n => ([for (final (i, e) in n.shown.$1.indexed) (e.name ?? '$i', e as Object?)], n.shown.$2),
      Map m => ([for (final e in m.entries.take(JsonNode.shownLimit)) (e.key.toString(), e.value as Object?)], m.length),
      _ => ([for (final (i, e) in (v as List).take(JsonNode.shownLimit).indexed) ('$i', e as Object?)], v.length),
    };
    final open = isObject ? '{' : '[';
    final close = isObject ? '}' : ']';
    final summary = isObject ? '$count keys' : '$count items';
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
          for (final (k, child) in entries) _Node(name: k, value: child, depth: widget.depth + 1),
          if (count > entries.length) Padding(padding: const EdgeInsets.only(left: 14), child: Text('… ${count - entries.length}', style: mono)),
          Padding(padding: const EdgeInsets.only(left: 4), child: Text(close, style: mono.copyWith(color: c.punct))),
        ],
      ]),
    );
  }
}
