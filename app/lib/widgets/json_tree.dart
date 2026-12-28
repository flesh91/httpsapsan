import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../base64_tool.dart';
import '../json_text.dart';
import '../l10n.dart';
import '../screens/base64.dart';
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

  /// The leaf is a string of base64 that decodes to text: a button opens it in the base64 window.
  late bool _isBase64 = _checkBase64();

  String? get _leafString {
    final v = widget.value;
    return v is JsonNode && v.isString ? v.string : (v is String ? v : null);
  }

  bool _checkBase64() {
    final s = _leafString;
    return s != null && looksLikeBase64(s);
  }

  @override
  void didUpdateWidget(covariant _Node old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _isBase64 = _checkBase64();
  }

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
      final leaf = SelectableText.rich(
        TextSpan(style: mono, children: [...key, TextSpan(text: text, style: TextStyle(color: color))]),
      );
      return Padding(
        padding: indent.add(const EdgeInsets.symmetric(vertical: 1)),
        child: GestureDetector(
          onLongPress: () => Clipboard.setData(ClipboardData(text: string ?? text)),
          child: _isBase64 && string != null
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: leaf),
                  IconButton(
                    tooltip: t.base64Open,
                    icon: const Icon(Icons.data_object, size: 18),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 32, height: 28),
                    color: c.comment,
                    onPressed: () => openBase64(context, value: string.trim()),
                  ),
                ])
              : leaf,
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
