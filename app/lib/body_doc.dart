import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'body_file.dart';
import 'protobuf.dart';
import 'syntax.dart';
import 'widgets/xml.dart';

/// Reading a body for the viewers, without Flutter: a large one is prepared in an isolate.

/// A formatted body up to this many characters is highlighted at once; a longer one is shown
/// in plain text until the user asks for colours.
const highlightLimit = 2 * 1024 * 1024;

/// JSON and XML up to this size are parsed (for the formatted view and the tree).
const _parseLimit = 8 * 1024 * 1024;

/// Hex shows this many bytes.
const hexLimit = 65536;

/// Bodies below this size are prepared on the UI thread (unless formatting would blow them
/// up, see [prepareInline]); larger ones in an isolate.
const inlineLimit = 256 * 1024;

/// Formatted text up to this many characters is made on the UI thread.
const _inlineFormatted = 1024 * 1024;

/// A body to prepare: its bytes and its Content-Type as sent (a multipart boundary keeps its
/// case; the type itself is compared in lower case).
class BodyRequest {
  const BodyRequest(this.bytes, this.contentType, {this.highlightAll = false});
  final Uint8List bytes;
  final String contentType;

  /// Highlight even past [highlightLimit].
  final bool highlightAll;
}

/// A body read for the viewers: its JSON, XML or protobuf reading for the tree, and the
/// document of the formatted view.
class PreparedBody {
  const PreparedBody({required this.pretty, this.json, this.isJson = false, this.xml, this.pb, this.parts, this.highlightSkipped = false});
  final CodeDoc pretty;
  final Object? json;
  final bool isJson;
  final List<XmlNode>? xml;
  final PbBody? pb;

  /// The parts of a multipart body, read on its bytes.
  final List<MultipartPart>? parts;

  /// The formatted text is past [highlightLimit] and shown without colours.
  final bool highlightSkipped;
}

/// Whether [bytes] can be prepared on the UI thread: small, and not JSON that its indent would
/// blow up (nesting thousands deep costs two spaces a level on every line).
bool prepareInline(Uint8List bytes) {
  if (bytes.length >= inlineLimit) return false;
  return jsonPrettySize(bytes) <= _inlineFormatted;
}

/// About how long [bytes] get once formatted as JSON with two spaces a level (as
/// JsonEncoder.withIndent writes them): the text plus a line break and the indent for every
/// value and closing bracket. Without parsing: brackets and commas outside strings, in one
/// pass. Bytes that do not start like JSON are counted as they are.
int jsonPrettySize(Uint8List bytes) {
  var i = 0;
  while (i < bytes.length && (bytes[i] == 0x20 || bytes[i] == 0x09 || bytes[i] == 0x0a || bytes[i] == 0x0d)) {
    i++;
  }
  if (i >= bytes.length || (bytes[i] != 0x7b && bytes[i] != 0x5b)) return bytes.length;
  var size = bytes.length;
  var depth = 0;
  var inString = false;
  for (; i < bytes.length; i++) {
    final c = bytes[i];
    if (inString) {
      if (c == 0x5c) {
        i++;
      } else if (c == 0x22) {
        inString = false;
      }
      continue;
    }
    switch (c) {
      case 0x22:
        inString = true;
      case 0x7b || 0x5b:
        depth++;
        size += 1 + 2 * depth; // the first value's line
      case 0x7d || 0x5d:
        if (depth > 0) depth--;
        size += 1 + 2 * depth; // the closing bracket's line
      case 0x2c:
        size += 1 + 2 * depth; // the next value's line
      case 0x3a:
        size++; // ": "
    }
  }
  return size;
}

PreparedBody prepareBody(BodyRequest req) {
  final bytes = req.bytes;
  final ct = req.contentType.toLowerCase();
  final raw = utf8.decode(bytes, allowMalformed: true);
  final head = raw.trimLeft();
  Object? json;
  var isJson = false;
  List<XmlNode>? xml;
  final pb = isProtobufType(ct) ? decodeProtobufBody(bytes, ct) : null;
  String text;
  var lang = Lang.plain;
  String? boundary;
  List<(int, int, Lang)>? segments;
  if (pb != null) {
    // Field numbers only: without the .proto file there are no names.
    text = protobufToText(pb);
    lang = Lang.protobuf;
  } else {
    if (bytes.length <= _parseLimit && (head.startsWith('{') || head.startsWith('['))) {
      try {
        json = jsonDecode(head);
        isJson = true;
      } catch (_) {}
    } else if (bytes.length <= _parseLimit &&
        head.startsWith('<') &&
        !ct.contains('html') &&
        !head.substring(0, math.min(14, head.length)).toLowerCase().startsWith('<!doctype html')) {
      xml = parseXml(head);
    }
    if (isJson && isGraphqlRequest(json)) {
      (text, segments) = graphqlDocument(json);
    } else if (isJson && _blowsUp(bytes)) {
      // Formatting would multiply the body (deep nesting: two spaces a level on every line),
      // a few kilobytes into hundreds of megabytes: show it as it came, still coloured.
      text = raw;
      lang = Lang.json;
    } else if (isJson) {
      text = const JsonEncoder.withIndent('  ').convert(json);
      lang = Lang.json;
    } else if (xml != null) {
      text = prettyXml(xml);
      lang = Lang.markup;
    } else {
      text = raw;
      lang = langFor(ct, head.substring(0, math.min(64, head.length)));
      boundary = boundaryOf(req.contentType);
    }
  }
  final highlight = req.highlightAll || text.length <= highlightLimit;
  final doc = highlight
      ? CodeDoc.build(text, lang: lang, boundary: boundary, segments: segments)
      : CodeDoc.build(text);
  return PreparedBody(
    pretty: doc,
    json: json,
    isJson: isJson,
    xml: xml,
    pb: pb,
    parts: ct.startsWith('multipart/') ? parseMultipart(bytes, req.contentType) : null,
    highlightSkipped: !highlight && (lang != Lang.plain || segments != null),
  );
}

/// Formatted JSON would be past [highlightLimit] and many times the body: the indent, not
/// the data, makes it big.
bool _blowsUp(Uint8List bytes) {
  final size = jsonPrettySize(bytes);
  return size > highlightLimit && size > 8 * bytes.length;
}

/// The body as it came, with line numbers but no colours.
CodeDoc textDoc(Uint8List bytes) => CodeDoc.build(utf8.decode(bytes, allowMalformed: true));

/// Offset, 16 bytes in hex, the same bytes as ASCII; the first [hexLimit] bytes.
CodeDoc hexDoc(Uint8List bytes) {
  final out = StringBuffer();
  final n = bytes.length > hexLimit ? hexLimit : bytes.length;
  for (var i = 0; i < n; i += 16) {
    final row = bytes.sublist(i, i + 16 > n ? n : i + 16);
    out.write(i.toRadixString(16).padLeft(8, '0'));
    out.write('  ');
    out.write(row.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ').padRight(48));
    out.write('  ');
    out.writeln(String.fromCharCodes(row.map((b) => b >= 32 && b < 127 ? b : 46)));
  }
  if (bytes.length > n) out.writeln('… ${bytes.length - n}');
  return CodeDoc.build(out.toString());
}

final _gqlStart = RegExp(r'^(query|mutation|subscription|fragment)\b');

/// A GraphQL request: `{"query": "…", "variables": {…}}`, or a batch of them.
bool isGraphqlRequest(Object? json) {
  bool one(Object? o) {
    if (o is! Map || o['query'] is! String) return false;
    var q = (o['query'] as String).trimLeft();
    while (q.startsWith('#')) {
      final eol = q.indexOf('\n');
      q = eol < 0 ? '' : q.substring(eol + 1).trimLeft();
    }
    return q.startsWith('{') || _gqlStart.hasMatch(q);
  }

  return one(json) || (json is List && json.isNotEmpty && json.every(one));
}

/// A GraphQL request shown as its query, laid out, and the other fields (variables,
/// operationName, extensions) as JSON under '#' comments. Returns the text and the ranges of
/// each language in it.
(String, List<(int, int, Lang)>) graphqlDocument(Object? json) {
  final out = StringBuffer();
  final segments = <(int, int, Lang)>[];
  void seg(String s, Lang l) {
    final a = out.length;
    out.write(s);
    segments.add((a, out.length, l));
  }

  final ops = json is List ? json : [json];
  for (var i = 0; i < ops.length; i++) {
    final op = ops[i] as Map;
    if (i > 0) out.write('\n\n');
    if (ops.length > 1) {
      seg('# operation ${i + 1}', Lang.graphql);
      out.write('\n');
    }
    seg(formatGraphql(op['query'] as String), Lang.graphql);
    for (final e in op.entries) {
      final v = e.value;
      if (e.key == 'query' || v == null || (v is Map && v.isEmpty)) continue;
      out.write('\n\n');
      seg('# ${e.key}', Lang.graphql);
      out.write('\n');
      seg(const JsonEncoder.withIndent('  ').convert(v), Lang.json);
    }
  }
  return (out.toString(), segments);
}

/// A GraphQL document sent on one line, laid out with a field per line and two spaces per
/// level; one that already has line breaks is kept as written.
String formatGraphql(String query) {
  if (query.contains('\n')) return query.trim();
  final toks = _gqlLex(query);
  final out = StringBuffer();
  var depth = 0;
  var paren = 0;
  var lineStart = true;
  var blank = false;
  var prev = '';
  var prev2 = '';
  bool wordy(String t) => t.isNotEmpty && !'{}()[]:=!|&,'.contains(t[0]) && t != '...';
  void br() {
    out.write('\n');
    lineStart = true;
  }

  void emit(String t, {bool space = false}) {
    if (lineStart) {
      if (blank) out.write('\n');
      blank = false;
      out.write('  ' * depth);
      lineStart = false;
    } else if (space) {
      out.write(' ');
    }
    out.write(t);
    prev2 = prev;
    prev = t;
  }

  for (final t in toks) {
    if (t == ',') {
      // Commas only separate arguments; between fields the line break does.
      if (paren > 0) emit(',');
      continue;
    }
    if (paren > 0 && (t == '{' || t == '}')) {
      // An input object inside the arguments stays on the line.
      emit(t, space: t == '{' && !(prev == '(' || prev == '[' || prev == '{'));
      continue;
    }
    if (t == '{') {
      emit('{', space: true);
      depth++;
      br();
      continue;
    }
    if (t == '}') {
      depth = math.max(0, depth - 1);
      if (!lineStart) br();
      emit('}');
      br();
      if (depth == 0) blank = true;
      continue;
    }
    // A new field at the selection level goes on its own line.
    final selection = paren == 0 && depth > 0;
    final continues = prev == ':' || prev == '...' || prev == '=' || (prev == 'on' && prev2 == '...') || prev == '{' || prev.isEmpty;
    if (selection && !lineStart && (wordy(t) || t == '...') && !t.startsWith('@') && !continues) br();
    final bool space;
    if (t == ')' || t == ']' || t == ':' || t == '!' || t == '(') {
      space = false;
    } else if (prev == '(' || prev == '[' || (prev == '{' && paren > 0) || (prev == '...' && t != 'on')) {
      space = false;
    } else {
      space = true;
    }
    emit(t, space: space);
    if (t == '(') paren++;
    if (t == ')') paren = math.max(0, paren - 1);
  }
  return out.toString().trimRight();
}

List<String> _gqlLex(String q) {
  final out = <String>[];
  var i = 0;
  final n = q.length;
  bool nameChar(int c) => (c >= 0x61 && c <= 0x7a) || (c >= 0x41 && c <= 0x5a) || (c >= 0x30 && c <= 0x39) || c == 0x5f;
  while (i < n) {
    final c = q.codeUnitAt(i);
    if (c == 0x20 || c == 0x09 || c == 0x0d) {
      i++;
    } else if (c == 0x23) {
      out.add(q.substring(i));
      break;
    } else if (c == 0x22) {
      var j = i + 1;
      if (q.startsWith('"""', i)) {
        final e = q.indexOf('"""', i + 3);
        j = e < 0 ? n : e + 3;
      } else {
        while (j < n && q.codeUnitAt(j) != 0x22) {
          if (q.codeUnitAt(j) == 0x5c) j++;
          j++;
        }
        j = math.min(n, j + 1);
      }
      out.add(q.substring(i, j));
      i = j;
    } else if (q.startsWith('...', i)) {
      out.add('...');
      i += 3;
    } else if ((c >= 0x30 && c <= 0x39) || c == 0x2d) {
      var j = i + 1;
      while (j < n && (nameChar(q.codeUnitAt(j)) || q.codeUnitAt(j) == 0x2e || q.codeUnitAt(j) == 0x2b || q.codeUnitAt(j) == 0x2d)) {
        j++;
      }
      out.add(q.substring(i, j));
      i = j;
    } else if (nameChar(c) || c == 0x24 || c == 0x40) {
      var j = i + 1;
      while (j < n && nameChar(q.codeUnitAt(j))) {
        j++;
      }
      out.add(q.substring(i, j));
      i = j;
    } else {
      out.add(String.fromCharCode(c));
      i++;
    }
  }
  return out;
}
