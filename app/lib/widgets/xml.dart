import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'highlight.dart';
import 'json_tree.dart';

/// A small, forgiving XML reader for viewing bodies (SOAP, RSS, plists, configs).
sealed class XmlNode {}

class XmlElement extends XmlNode {
  XmlElement(this.name, this.attributes);
  final String name;
  final List<(String, String)> attributes;
  final List<XmlNode> children = [];

  /// Only text inside (no child elements): shown as "name: value".
  String? get simpleText {
    if (children.isEmpty) return '';
    if (children.every((c) => c is XmlText)) return children.map((c) => (c as XmlText).text).join();
    return null;
  }
}

class XmlText extends XmlNode {
  XmlText(this.text, {this.cdata = false});
  final String text;
  final bool cdata;
}

class XmlComment extends XmlNode {
  XmlComment(this.text);
  final String text;
}

/// `<?xml …?>`, `<!DOCTYPE …>`.
class XmlDecl extends XmlNode {
  XmlDecl(this.text);
  final String text;
}

final _attrRe = RegExp(r'''([^\s=/>]+)\s*=\s*("([^"]*)"|'([^']*)')''');

String decodeEntities(String s) => s.replaceAllMapped(RegExp(r'&(#x[0-9a-fA-F]+|#[0-9]+|lt|gt|amp|quot|apos);'), (m) {
      final e = m.group(1)!;
      if (e.startsWith('#x')) return String.fromCharCode(int.parse(e.substring(2), radix: 16));
      if (e.startsWith('#')) return String.fromCharCode(int.parse(e.substring(1)));
      return const {'lt': '<', 'gt': '>', 'amp': '&', 'quot': '"', 'apos': "'"}[e]!;
    });

String _escape(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

/// Top-level nodes, or null when the text is not XML.
List<XmlNode>? parseXml(String s) {
  final root = <XmlNode>[];
  final stack = <XmlElement>[];
  void add(XmlNode n) => stack.isEmpty ? root.add(n) : stack.last.children.add(n);
  var i = 0;
  var elements = 0;
  while (i < s.length) {
    final lt = s.indexOf('<', i);
    final textEnd = lt < 0 ? s.length : lt;
    if (textEnd > i) {
      final text = s.substring(i, textEnd);
      if (text.trim().isNotEmpty) {
        if (stack.isEmpty) return null; // text outside any element: not XML
        add(XmlText(decodeEntities(text.trim())));
      }
    }
    if (lt < 0) break;
    if (s.startsWith('<!--', lt)) {
      final end = s.indexOf('-->', lt);
      if (end < 0) return null;
      add(XmlComment(s.substring(lt + 4, end).trim()));
      i = end + 3;
    } else if (s.startsWith('<![CDATA[', lt)) {
      final end = s.indexOf(']]>', lt);
      if (end < 0) return null;
      add(XmlText(s.substring(lt + 9, end), cdata: true));
      i = end + 3;
    } else if (s.startsWith('<?', lt) || s.startsWith('<!', lt)) {
      final end = s.indexOf('>', lt);
      if (end < 0) return null;
      add(XmlDecl(s.substring(lt, end + 1)));
      i = end + 1;
    } else if (s.startsWith('</', lt)) {
      final end = s.indexOf('>', lt);
      if (end < 0) return null;
      final name = s.substring(lt + 2, end).trim();
      final at = stack.lastIndexWhere((e) => e.name == name);
      if (at < 0) return null;
      stack.removeRange(at, stack.length);
      i = end + 1;
    } else {
      // Find the end of the tag, skipping '>' inside quoted attribute values.
      var j = lt + 1;
      String? quote;
      while (j < s.length) {
        final ch = s[j];
        if (quote != null) {
          if (ch == quote) quote = null;
        } else if (ch == '"' || ch == "'") {
          quote = ch;
        } else if (ch == '>') {
          break;
        }
        j++;
      }
      if (j >= s.length) return null;
      var inner = s.substring(lt + 1, j);
      final selfClosing = inner.endsWith('/');
      if (selfClosing) inner = inner.substring(0, inner.length - 1);
      final nameEnd = inner.indexOf(RegExp(r'\s'));
      final name = nameEnd < 0 ? inner.trim() : inner.substring(0, nameEnd);
      if (name.isEmpty || !RegExp(r'^[A-Za-z_][\w:.\-]*$').hasMatch(name)) return null;
      final attrs = [
        for (final m in _attrRe.allMatches(nameEnd < 0 ? '' : inner.substring(nameEnd)))
          (m.group(1)!, decodeEntities(m.group(3) ?? m.group(4) ?? '')),
      ];
      final el = XmlElement(name, attrs);
      add(el);
      elements++;
      if (!selfClosing) stack.add(el);
      i = j + 1;
    }
  }
  return elements == 0 ? null : root;
}

/// XML carried inside a text value, if it is one.
List<XmlNode>? nestedXml(String text) {
  final t = text.trim();
  if (!t.startsWith('<') || t.length > 2 * 1024 * 1024) return null;
  return parseXml(t);
}

/// Indented XML text for the highlighted view.
String prettyXml(List<XmlNode> nodes) {
  final out = StringBuffer();
  String attrs(XmlElement e, String pad) {
    final parts = e.attributes.map((a) => '${a.$1}="${_escape(a.$2).replaceAll('"', '&quot;')}"');
    if (e.attributes.length <= 3) return parts.map((p) => ' $p').join();
    // Many attributes: one per line, aligned under the tag.
    return parts.map((p) => '\n$pad    $p').join();
  }

  void write(XmlNode n, int depth) {
    final pad = '  ' * depth;
    switch (n) {
      case XmlDecl d:
        out.writeln('$pad${d.text}');
      case XmlComment c:
        out.writeln('$pad<!-- ${c.text} -->');
      case XmlText t:
        out.writeln(t.cdata ? '$pad<![CDATA[${t.text}]]>' : '$pad${_escape(t.text)}');
      case XmlElement e:
        final simple = e.simpleText;
        final inner = simple == null ? null : nestedXml(simple);
        if (e.children.isEmpty) {
          out.writeln('$pad<${e.name}${attrs(e, pad)}/>');
        } else if (inner != null) {
          // Escaped XML inside a text value (typical for ASMX/SOAP): show it as XML.
          out.writeln('$pad<${e.name}${attrs(e, pad)}>');
          for (final c in inner) {
            write(c, depth + 1);
          }
          out.writeln('$pad</${e.name}>');
        } else if (simple != null && simple.length <= 120 && !simple.contains('\n')) {
          out.writeln('$pad<${e.name}${attrs(e, pad)}>${_escape(simple)}</${e.name}>');
        } else {
          out.writeln('$pad<${e.name}${attrs(e, pad)}>');
          for (final c in e.children) {
            write(c, depth + 1);
          }
          out.writeln('$pad</${e.name}>');
        }
    }
  }

  for (final n in nodes) {
    write(n, 0);
  }
  return out.toString().trimRight();
}

/// Collapsible XML tree: elements open on tap; an element holding only text is one
/// "name: value" line.
class XmlTree extends StatelessWidget {
  const XmlTree({super.key, required this.nodes});
  final List<XmlNode> nodes;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final n in nodes) _XmlNodeView(node: n, depth: 0)],
      );
}

class _XmlNodeView extends StatefulWidget {
  const _XmlNodeView({required this.node, required this.depth});
  final XmlNode node;
  final int depth;

  @override
  State<_XmlNodeView> createState() => _XmlNodeViewState();
}

class _XmlNodeViewState extends State<_XmlNodeView> {
  late bool _open = widget.depth < 3;

  List<InlineSpan> _attrs(XmlElement e, CodeColors c) => [
        for (final (k, v) in e.attributes) ...[
          TextSpan(text: ' $k', style: TextStyle(color: c.attr)),
          TextSpan(text: '=', style: TextStyle(color: c.punct)),
          TextSpan(text: '"$v"', style: TextStyle(color: c.string)),
        ],
      ];

  @override
  Widget build(BuildContext context) {
    final c = CodeColors(Theme.of(context).look);
    final pad = EdgeInsets.only(left: widget.depth == 0 ? 0 : 14);
    final n = widget.node;
    switch (n) {
      case XmlDecl d:
        return Padding(padding: pad, child: Text(d.text, style: mono.copyWith(color: c.comment)));
      case XmlComment cm:
        return Padding(padding: pad, child: Text('<!-- ${cm.text} -->', style: mono.copyWith(color: c.comment, fontStyle: FontStyle.italic)));
      case XmlText t:
        return Padding(padding: pad, child: SelectableText(t.text, style: mono.copyWith(color: c.string)));
      case XmlElement e:
        final simple = e.simpleText;
        final inner = simple == null ? null : nestedXml(simple);
        final json = simple == null || inner != null ? null : _nestedJson(simple);
        final manyAttrs = e.attributes.length > 2;
        if (simple != null && inner == null && json == null && !manyAttrs) {
          // Leaf: the element name is the key, its text the value.
          return Padding(
            padding: pad.add(const EdgeInsets.only(left: 18, top: 1, bottom: 1)),
            child: GestureDetector(
              onLongPress: () => Clipboard.setData(ClipboardData(text: simple)),
              child: SelectableText.rich(TextSpan(style: mono, children: [
                TextSpan(text: e.name, style: TextStyle(color: c.key, fontWeight: FontWeight.w700)),
                ..._attrs(e, c),
                TextSpan(text: ': ', style: TextStyle(color: c.punct)),
                simple.isEmpty
                    ? TextSpan(text: '∅', style: TextStyle(color: c.comment))
                    : TextSpan(text: simple, style: TextStyle(color: _valueColor(simple, c))),
              ])),
            ),
          );
        }
        final children = <Widget>[
          // Many attributes read better as name: value rows.
          if (manyAttrs)
            for (final (k, v) in e.attributes)
              Padding(
                padding: const EdgeInsets.only(left: 32, top: 1, bottom: 1),
                child: GestureDetector(
                  onLongPress: () => Clipboard.setData(ClipboardData(text: v)),
                  child: SelectableText.rich(TextSpan(style: mono, children: [
                    TextSpan(text: '@$k', style: TextStyle(color: c.attr, fontWeight: FontWeight.w600)),
                    TextSpan(text: ': ', style: TextStyle(color: c.punct)),
                    v.isEmpty
                        ? TextSpan(text: '∅', style: TextStyle(color: c.comment))
                        : TextSpan(text: v, style: TextStyle(color: _valueColor(v, c))),
                  ])),
                ),
              ),
          if (inner != null)
            for (final child in inner) _XmlNodeView(node: child, depth: widget.depth + 1)
          else if (json != null)
            Padding(padding: const EdgeInsets.only(left: 28), child: JsonTree(value: json.$1))
          else if (simple != null && simple.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 32),
              child: SelectableText(simple, style: mono.copyWith(color: _valueColor(simple, c))),
            )
          else
            for (final child in e.children.take(2000)) _XmlNodeView(node: child, depth: widget.depth + 1),
        ];
        final count = inner != null
            ? inner.whereType<XmlElement>().length
            : e.children.whereType<XmlElement>().length + (manyAttrs ? e.attributes.length : 0);
        return Padding(
          padding: pad,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 1),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(_open ? Icons.arrow_drop_down : Icons.arrow_right, size: 18, color: c.punct),
                  Flexible(
                    child: Text.rich(TextSpan(style: mono, children: [
                      TextSpan(text: e.name, style: TextStyle(color: c.tag, fontWeight: FontWeight.w700)),
                      if (!manyAttrs) ..._attrs(e, c),
                      if (inner != null) TextSpan(text: '  ‹XML›', style: TextStyle(color: c.comment, fontStyle: FontStyle.italic)),
                      if (json != null) TextSpan(text: '  ‹JSON›', style: TextStyle(color: c.comment, fontStyle: FontStyle.italic)),
                      if (!_open) TextSpan(text: '  ($count)', style: TextStyle(color: c.comment, fontStyle: FontStyle.italic)),
                    ])),
                  ),
                ]),
              ),
            ),
            if (_open) ...children,
          ]),
        );
    }
  }
  /// JSON carried inside a text value; a record so that a decoded `null` still counts.
  static (Object?,)? _nestedJson(String text) {
    final t = text.trim();
    if (!(t.startsWith('{') || t.startsWith('['))) return null;
    try {
      return (jsonDecode(t),);
    } catch (_) {
      return null;
    }
  }

  static Color _valueColor(String v, CodeColors c) {
    if (num.tryParse(v.trim()) != null) return c.number;
    if (const {'true', 'false', 'null', 'nil'}.contains(v.trim().toLowerCase())) return c.literal;
    return c.string;
  }
}
