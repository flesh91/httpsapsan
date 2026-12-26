import 'package:flutter/material.dart';

import '../src/rust/api/model.dart';
import '../syntax.dart';
import '../theme.dart';

/// Colours for highlighted text, one set per look. The dark set follows the usual dark JSON
/// viewers (VS Code Dark+): light-blue keys, salmon strings, light-green numbers,
/// orange-brown true/false/null, grey punctuation. The light set keeps the same roles in
/// darker hues (VS Code Light+). The warm set: sand keys, olive strings, dusty pink numbers.
class CodeColors {
  const CodeColors._({
    required this.key,
    required this.string,
    required this.number,
    required this.literal,
    required this.keyword,
    required this.punct,
    required this.tag,
    required this.attr,
    required this.comment,
    required this.function,
    required this.escape,
    required this.type,
  });

  factory CodeColors(Look look) => switch (look) {
        Look.light => _light,
        Look.dark => _dark,
        Look.warm => _warm,
        Look.dracula => _dracula,
      };

  static const _light = CodeColors._(
    key: Color(0xFF0451A5),
    string: Color(0xFFA31515),
    number: Color(0xFF097F54),
    literal: Color(0xFFA85B00),
    keyword: Color(0xFF0000FF),
    punct: Color(0xFF6B6B6B),
    tag: Color(0xFF800000),
    attr: Color(0xFFE00000),
    comment: Color(0xFF008000),
    function: Color(0xFF795E26),
    escape: Color(0xFFE00000),
    type: Color(0xFF247891),
  );

  static const _dark = CodeColors._(
    key: Color(0xFF9CDCFE),
    string: Color(0xFFCE9178),
    number: Color(0xFFB5CEA8),
    literal: Color(0xFFCC7832),
    keyword: Color(0xFF569CD6),
    punct: Color(0xFF9DA5B4),
    tag: Color(0xFF4EC9B0),
    attr: Color(0xFF9CDCFE),
    comment: Color(0xFF6A9955),
    function: Color(0xFFDCDCAA),
    escape: Color(0xFFD7BA7D),
    type: Color(0xFF4EC9B0),
  );

  static const _warm = CodeColors._(
    key: Color(0xFF86BFD0),
    string: Color(0xFFE8B874),
    number: Color(0xFFA9D07E),
    literal: Color(0xFFEF8F86),
    keyword: Color(0xFFD9A3CF),
    punct: Color(0xFF9E9E92),
    tag: Color(0xFFEF8F86),
    attr: Color(0xFF86BFD0),
    comment: Color(0xFF8E8E82),
    function: Color(0xFFA9D07E),
    escape: Color(0xFFEF8F86),
    type: Color(0xFFD9A3CF),
  );

  static const _dracula = CodeColors._(
    key: Color(0xFF8BE9FD),
    string: Color(0xFFF1FA8C),
    number: Color(0xFFBD93F9),
    literal: Color(0xFFBD93F9),
    keyword: Color(0xFFFF79C6),
    punct: Color(0xFFB4B9D2),
    tag: Color(0xFFFF79C6),
    attr: Color(0xFF50FA7B),
    comment: Color(0xFF8F9BCB),
    function: Color(0xFF50FA7B),
    escape: Color(0xFFFF79C6),
    type: Color(0xFF8BE9FD),
  );

  final Color key, string, number, literal, keyword, punct, tag, attr, comment, function, escape, type;

  /// The colour of a token kind; null for plain text (the text colour).
  Color? of(Tok kind) => switch (kind) {
        Tok.plain => null,
        Tok.key => key,
        Tok.string => string,
        Tok.number => number,
        Tok.literal => literal,
        Tok.keyword => keyword,
        Tok.punct => punct,
        Tok.tag => tag,
        Tok.attr => attr,
        Tok.comment => comment,
        Tok.function => function,
        Tok.escape => escape,
        Tok.type => type,
      };
}

const _mono = TextStyle(fontFamily: 'JetBrains Mono', fontSize: 12, height: 1.35);

/// No ligatures of the code font: "==" stays two characters.
const exactCharacters = [FontFeature.disable('calt'), FontFeature.disable('liga')];

/// Text styles of the code view for one theme and font size: the base style and one per token
/// kind, made once and shared.
class CodeStyles {
  CodeStyles._(Look look, this.fontSize)
      : colors = CodeColors(look),
        // Not inherited: the surrounding text style (Material's letter spacing, say) would
        // change the character width the rows are measured with.
        base = TextStyle(
          inherit: false,
          fontFamily: 'JetBrains Mono',
          fontSize: fontSize,
          height: 1.35,
          letterSpacing: 0,
          wordSpacing: 0,
          // The exact characters, as they came: no "=>" drawn as an arrow.
          fontFeatures: exactCharacters,
          color: lookTheme(look).colorScheme.onSurface,
        ),
        match = switch (look) {
          Look.light || Look.dark => Brand.electricCyan,
          Look.warm => lookTheme(look).colorScheme.tertiary,
          Look.dracula => lookTheme(look).colorScheme.primary,
        }.withValues(alpha: 0.28),
        // The current match is amber with dark text over every token: the token colours
        // (salmon strings, orange-brown literals) would sink into an orange background.
        current = look.isDark ? const Color(0xFFFFD54F) : const Color(0xFFFFB300),
        currentText = const Color(0xFF14181F) {
    for (final k in Tok.values) {
      final c = colors.of(k);
      _byKind.add(c == null ? null : TextStyle(color: c, fontStyle: k == Tok.comment ? FontStyle.italic : null));
    }
  }

  static final _cache = <(Look, double), CodeStyles>{};

  factory CodeStyles.of(Look look, {double fontSize = 12}) => _cache[(look, fontSize)] ??= CodeStyles._(look, fontSize);

  final CodeColors colors;
  final double fontSize;
  final TextStyle base;

  /// Backgrounds of search matches: every one, and the one the arrows are on; the text of
  /// the current one.
  final Color match, current, currentText;
  final List<TextStyle?> _byKind = [];

  TextStyle? style(int kind) => _byKind[kind];
}

/// The text of [d] from [start] to [end] as styled spans; search [matches] (starts, each
/// [matchLength] long) get a background, the [current] one a stronger one with its own text
/// colour. With [pictures] (a row of the code view) characters that would break the row are
/// drawn as their control pictures.
TextSpan codeSpan(CodeDoc d, int start, int end, CodeStyles st,
    {List<int> matches = const [], int matchLength = 0, int current = -1, bool pictures = true}) {
  if (end <= start) return const TextSpan(text: '');
  final out = <TextSpan>[];
  var run = d.runAt(start);
  var m = -1;
  if (matches.isNotEmpty && matchLength > 0) {
    // The first match that ends after start.
    var lo = 0, hi = matches.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (matches[mid] + matchLength > start) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    m = lo < matches.length ? lo : -1;
  }
  var p = start;
  while (p < end) {
    final runEnd = run < d.ends.length ? (d.ends[run] < end ? d.ends[run] : end) : end;
    var q = runEnd;
    var style = run < d.kinds.length ? st.style(d.kinds[run]) : null;
    if (m >= 0 && m < matches.length) {
      final ms = matches[m];
      final me = ms + matchLength;
      if (ms <= p) {
        if (me < q) q = me;
        style = m == current
            ? (style ?? const TextStyle()).copyWith(backgroundColor: st.current, color: st.currentText)
            : (style ?? const TextStyle()).copyWith(backgroundColor: st.match);
      } else if (ms < q) {
        q = ms;
      }
    }
    final text = d.text.substring(p, q);
    out.add(TextSpan(text: pictures ? _shown(text) : text, style: style));
    p = q;
    while (run < d.ends.length && d.ends[run] <= p) {
      run++;
    }
    while (m >= 0 && m < matches.length && matches[m] + matchLength <= p) {
      m++;
    }
  }
  return out.length == 1 ? out.first : TextSpan(children: out);
}

// Characters that would break a row in two (and hide its second half) are drawn as their
// control pictures; one character for one, so offsets into the text still hold.
final _breaking = RegExp('[\r\u000B\u000C\u0085\u2028\u2029]');
const _pictures = {'\r': '\u240D', '\u000B': '\u240B', '\u000C': '\u240C', '\u0085': '\u2424', '\u2028': '\u2424', '\u2029': '\u2424'};

String _shown(String s) => s.contains(_breaking) ? s.replaceAllMapped(_breaking, (m) => _pictures[m[0]]!) : s;

/// The whole of [d] as one styled span, in [st]'s base style: several lines in one text, so
/// line breaks (CR included) stay line breaks and copy as themselves.
TextSpan docSpan(CodeDoc d, CodeStyles st) {
  final inner = codeSpan(d, 0, d.text.length, st, pictures: false);
  return TextSpan(style: st.base, children: [inner]);
}

/// A short text of unknown type (a WebSocket text frame) in the code colours: JSON, also after
/// a Socket.IO packet type such as `42[…]`, XML or HTML by how it starts; anything else, or a
/// text longer than [limit], plain.
TextSpan messageSpan(String text, CodeStyles st, {int limit = 64 * 1024}) {
  final head = text.trimLeft();
  var i = 0;
  while (i < head.length && i < 8 && head.codeUnitAt(i) >= 0x30 && head.codeUnitAt(i) <= 0x39) {
    i++;
  }
  final end = i + 64 < head.length ? i + 64 : head.length;
  final lang = text.length > limit ? Lang.plain : langFor('', head.substring(i, end));
  return docSpan(CodeDoc.build(text, lang: lang), st);
}

/// A text in an editor longer than this is not coloured, nor one of more pieces than
/// [editPiecesMax]: every key lays the whole of it out anew, and the time grows faster than the
/// number of pieces (JSON of short values gets there at about 20 KB).
const editHighlightMax = 64 * 1024;
const editPiecesMax = 4000;

/// A text field's controller that colours its text as the body viewer does (JSON, XML, HTML,
/// forms...), by [contentType] or by how the text starts; a large one is plain.
class CodeTextController extends TextEditingController {
  CodeTextController({super.text, required this.contentType});
  String Function() contentType;

  // The text as it was last read: the cursor and the selection rebuild the span as well.
  CodeDoc? _doc;
  String? _docType;
  bool _plain = false;

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final text = this.text;
    if (text.isEmpty || text.length > editHighlightMax) {
      return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    }
    final st = CodeStyles.of(Theme.of(context).look);
    final type = contentType();
    var doc = _doc;
    if (doc == null || doc.text != text || _docType != type) {
      doc = _doc = CodeDoc.build(text, lang: langFor(type.toLowerCase(), text.trimLeft()), boundary: boundaryOf(type));
      _docType = type;
      _plain = _pieces(doc, 0, text.length, st).length > editPiecesMax;
    }
    if (_plain) return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    TextSpan part(int from, int to) => TextSpan(children: _pieces(doc!, from, to, st));
    // The word the keyboard is composing is underlined, in the colours of the rest: most
    // keyboards compose all the time, and the colours would go with every word typed.
    final word = value.composing;
    if (withComposing && value.isComposingRangeValid && !word.isCollapsed) {
      return TextSpan(style: style, children: [
        part(0, word.start),
        TextSpan(style: const TextStyle(decoration: TextDecoration.underline), children: [part(word.start, word.end)]),
        part(word.end, text.length),
      ]);
    }
    return TextSpan(style: style, children: [part(0, text.length)]);
  }
}

/// The runs of [d] from [start] to [end] as spans, each with the blanks after it: a field lays out
/// its whole text at every key, and the time goes by the number of spans.
List<TextSpan> _pieces(CodeDoc d, int start, int end, CodeStyles st) {
  final out = <TextSpan>[];
  if (end <= start) return out;
  var from = start;
  var kind = -1;
  for (var run = d.runAt(start), p = start; p < end; run++) {
    final to = run < d.ends.length && d.ends[run] < end ? d.ends[run] : end;
    final k = run < d.kinds.length ? d.kinds[run] : Tok.plain.index;
    if (kind >= 0 && k != kind && !_blank(d.text, p, to)) {
      out.add(TextSpan(text: d.text.substring(from, p), style: st.style(kind)));
      from = p;
      kind = k;
    } else if (kind < 0) {
      kind = k;
    }
    p = to;
  }
  out.add(TextSpan(text: d.text.substring(from, end), style: st.style(kind)));
  return out;
}

bool _blank(String s, int from, int to) {
  for (var i = from; i < to; i++) {
    final c = s.codeUnitAt(i);
    if (c != 0x20 && c != 0x0a && c != 0x09 && c != 0x0d) return false;
  }
  return true;
}

/// A variable of a collection in a text: "{{token}}".
final _variableRe = RegExp(r'\{\{[^{}\r\n]{1,200}\}\}');

/// How a variable looks in the editor and the lists.
TextStyle variableStyle(BuildContext context) {
  final c = CodeStyles.of(Theme.of(context).look).colors.key;
  return TextStyle(color: c, backgroundColor: c.withValues(alpha: 0.16));
}

/// [text] with its variables marked; [shown] is put over every piece of it.
List<TextSpan> variableSpans(BuildContext context, String text, {String Function(String)? shown}) {
  String show(String s) => shown == null ? s : shown(s);
  final mark = variableStyle(context);
  final out = <TextSpan>[];
  var at = 0;
  for (final m in _variableRe.allMatches(text)) {
    if (m.start > at) out.add(TextSpan(text: show(text.substring(at, m.start))));
    out.add(TextSpan(text: show(m[0]!), style: mark));
    at = m.end;
  }
  if (at < text.length) out.add(TextSpan(text: show(text.substring(at))));
  return out;
}

/// The controller of a field that may have variables of a collection in it: the URL.
class VariableTextController extends TextEditingController {
  VariableTextController({super.text});

  /// The colour of the rest; null leaves the field's.
  Color? colorOf(BuildContext context) => null;

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final base = (style ?? const TextStyle()).copyWith(color: colorOf(context));
    if (!text.contains('{{')) return super.buildTextSpan(context: context, style: base, withComposing: withComposing);
    return TextSpan(style: base, children: variableSpans(context, text));
  }
}

/// The controller of a header or parameter value, in the colour the viewer shows it in.
class ValueTextController extends VariableTextController {
  ValueTextController({super.text});

  @override
  Color? colorOf(BuildContext context) => valueColor(text, CodeStyles.of(Theme.of(context).look).colors);
}

final _numberRe = RegExp(r'^-?\d+(\.\d+)?([eE][+-]?\d+)?$');

/// The colour of a header or parameter value: numbers and true/false/null in theirs, the rest
/// as strings.
Color valueColor(String value, CodeColors c) {
  final v = value.trim();
  if (_numberRe.hasMatch(v)) return c.number;
  if (v == 'true' || v == 'false' || v == 'null') return c.literal;
  return c.string;
}

/// Headers as a two-column table: name in the key colour, value in the value colours, rows
/// divided.
class HeadersTable extends StatelessWidget {
  const HeadersTable({super.key, required this.headers});
  final List<Header> headers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = CodeColors(theme.look);
    if (headers.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(children: [
        for (var i = 0; i < headers.length; i++)
          Container(
            decoration: BoxDecoration(
              color: i.isOdd ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5) : null,
              border: i == 0 ? null : Border(top: BorderSide(color: theme.dividerColor, width: 0.5)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 130,
                child: SelectableText(headers[i].name, style: _mono.copyWith(color: c.key, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Expanded(child: SelectableText(headers[i].value, style: _mono.copyWith(color: valueColor(headers[i].value, c)))),
            ]),
          ),
      ]),
    );
  }
}
