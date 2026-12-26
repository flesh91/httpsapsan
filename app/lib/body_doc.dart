import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'body_file.dart';
import 'json_text.dart';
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
  const PreparedBody({required this.pretty, this.json, this.xml, this.pb, this.parts, this.highlightSkipped = false});
  final CodeDoc pretty;

  /// The body's own text as a tree, when it is JSON.
  final JsonNode? json;
  bool get isJson => json != null;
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
  final raw = decodeText(bytes, req.contentType);
  final head = raw.trimLeft();
  JsonNode? json;
  var graphql = false;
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
        // Parsed only to know that it is JSON (and what of); what is shown comes from the text.
        graphql = isGraphqlRequest(jsonDecode(head));
        json = JsonNode.of(head);
        // The first level is read here, not on the UI thread when the tree opens.
        json.shown;
      } catch (_) {}
    } else if (bytes.length <= _parseLimit &&
        head.startsWith('<') &&
        !ct.contains('html') &&
        !head.substring(0, math.min(14, head.length)).toLowerCase().startsWith('<!doctype html')) {
      xml = parseXml(head);
    }
    if (json != null && graphql) {
      (text, segments) = graphqlDocument(json);
    } else if (json != null && _blowsUp(bytes)) {
      // Formatting would multiply the body (deep nesting: two spaces a level on every line),
      // a few kilobytes into hundreds of megabytes: show it as it came, still coloured.
      text = raw;
      lang = Lang.json;
    } else if (json != null) {
      text = indentJson(head, readable: true);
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
CodeDoc textDoc(BodyRequest req) => CodeDoc.build(decodeText(req.bytes, req.contentType));

final _charset = RegExp(r'''charset\s*=\s*["']?([\w.:-]+)''', caseSensitive: false);

/// A body's bytes as text, in the charset its Content-Type names: windows-1251, windows-1252 or
/// latin1 (read as windows-1252, as browsers do); anything else is UTF-8.
String decodeText(Uint8List bytes, String contentType) {
  final high = switch (_charset.firstMatch(contentType)?[1]?.toLowerCase()) {
    'windows-1251' || 'cp1251' || 'x-cp1251' => _cp1251,
    'windows-1252' || 'cp1252' || 'x-cp1252' || 'iso-8859-1' || 'iso8859-1' || 'iso_8859-1' || 'latin1' || 'l1' => _cp1252,
    _ => null,
  };
  if (high == null) return utf8.decode(bytes, allowMalformed: true);
  final units = Uint16List(bytes.length);
  for (var i = 0; i < bytes.length; i++) {
    final b = bytes[i];
    // The rest of windows-1251 is the alphabet in order, of windows-1252 latin1 itself.
    units[i] = b < 0x80 ? b : (b - 0x80 < high.length ? high[b - 0x80] : (identical(high, _cp1251) ? b - 0xc0 + 0x410 : b));
  }
  return String.fromCharCodes(units);
}

/// The characters from 0x80 on, up to where a rule gives the rest.
const _cp1251 = [
  0x0402, 0x0403, 0x201a, 0x0453, 0x201e, 0x2026, 0x2020, 0x2021, 0x20ac, 0x2030, 0x0409, 0x2039, 0x040a, 0x040c, 0x040b, 0x040f, //
  0x0452, 0x2018, 0x2019, 0x201c, 0x201d, 0x2022, 0x2013, 0x2014, 0x0098, 0x2122, 0x0459, 0x203a, 0x045a, 0x045c, 0x045b, 0x045f, //
  0x00a0, 0x040e, 0x045e, 0x0408, 0x00a4, 0x0490, 0x00a6, 0x00a7, 0x0401, 0x00a9, 0x0404, 0x00ab, 0x00ac, 0x00ad, 0x00ae, 0x0407, //
  0x00b0, 0x00b1, 0x0406, 0x0456, 0x0491, 0x00b5, 0x00b6, 0x00b7, 0x0451, 0x2116, 0x0454, 0x00bb, 0x0458, 0x0405, 0x0455, 0x0457, //
];
const _cp1252 = [
  0x20ac, 0x0081, 0x201a, 0x0192, 0x201e, 0x2026, 0x2020, 0x2021, 0x02c6, 0x2030, 0x0160, 0x2039, 0x0152, 0x008d, 0x017d, 0x008f, //
  0x0090, 0x2018, 0x2019, 0x201c, 0x201d, 0x2022, 0x2013, 0x2014, 0x02dc, 0x2122, 0x0161, 0x203a, 0x0153, 0x009d, 0x017e, 0x0178, //
];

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
(String, List<(int, int, Lang)>) graphqlDocument(JsonNode json) {
  final out = StringBuffer();
  final segments = <(int, int, Lang)>[];
  void seg(String s, Lang l) {
    final a = out.length;
    out.write(s);
    segments.add((a, out.length, l));
  }

  final ops = json.isArray ? json.all : [json];
  for (var i = 0; i < ops.length; i++) {
    final fields = ops[i].all;
    if (i > 0) out.write('\n\n');
    if (ops.length > 1) {
      seg('# operation ${i + 1}', Lang.graphql);
      out.write('\n');
    }
    // Of a repeated "query" servers read the last.
    final query = fields.lastWhere((f) => f.name == 'query');
    seg(formatGraphql(query.string), Lang.graphql);
    for (final f in fields) {
      if (identical(f, query) || f.source == 'null' || (f.isObject && f.shown.$2 == 0)) continue;
      out.write('\n\n');
      seg('# ${f.name}', Lang.graphql);
      out.write('\n');
      seg(indentJson(f.source, readable: true), Lang.json);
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
