import 'dart:math' as math;
import 'dart:typed_data';

/// Syntax highlighting without Flutter: tokenizers for the body formats, the document the
/// code view shows (text, token runs, line index, indents) and its layout in visual rows.
/// Nothing here touches the UI, so a large body can be prepared in an isolate.

/// Kinds of highlighted tokens; CodeColors gives each one a colour.
enum Tok { plain, key, string, number, literal, keyword, punct, tag, attr, comment, function, escape, type }

/// The formats the highlighter knows.
enum Lang { plain, json, sse, markup, form, multipart, javascript, css, graphql, protobuf }

/// Token runs being collected. Each run goes from the end of the previous one to its own end,
/// so together they cover the text without gaps and their texts join back into it.
class Runs {
  Uint8List _kinds = Uint8List(1024);
  Int32List _ends = Int32List(1024);
  int _n = 0;

  int get length => _n;

  /// Where the runs so far end.
  int get end => _n == 0 ? 0 : _ends[_n - 1];

  /// Extends the coverage to [to] with [kind]; a run of the same kind just grows.
  void add(Tok kind, int to) {
    if (to <= end) return;
    final k = kind.index;
    if (_n > 0 && _kinds[_n - 1] == k) {
      _ends[_n - 1] = to;
      return;
    }
    if (_n == _kinds.length) {
      _kinds = Uint8List(_n * 2)..setRange(0, _n, _kinds);
      _ends = Int32List(_n * 2)..setRange(0, _n, _ends);
    }
    _kinds[_n] = k;
    _ends[_n] = to;
    _n++;
  }

  /// A token at [from, to); what lies before it stays plain.
  void tok(Tok kind, int from, int to) {
    add(Tok.plain, from);
    add(kind, to);
  }

  (Uint8List, Int32List) finish(int length) {
    add(Tok.plain, length);
    return (_kinds.sublist(0, _n), _ends.sublist(0, _n));
  }
}

// Character classes, on UTF-16 code units.
bool _isDigit(int c) => c >= 0x30 && c <= 0x39;
bool _isHex(int c) => _isDigit(c) || (c >= 0x61 && c <= 0x66) || (c >= 0x41 && c <= 0x46);
bool _isLetter(int c) => (c >= 0x61 && c <= 0x7a) || (c >= 0x41 && c <= 0x5a);
bool _isUpper(int c) => c >= 0x41 && c <= 0x5a;
bool _isIdentStart(int c) => _isLetter(c) || c == 0x5f || c == 0x24 || c >= 0x80;
bool _isIdent(int c) => _isIdentStart(c) || _isDigit(c);
bool _isSpace(int c) => c == 0x20 || c == 0x09 || c == 0x0a || c == 0x0d;

int _skipSpaces(String s, int i, int to) {
  while (i < to && _isSpace(s.codeUnitAt(i))) {
    i++;
  }
  return i;
}

bool _nextIs(String s, int i, int to, int c) {
  final k = _skipSpaces(s, i, to);
  return k < to && s.codeUnitAt(k) == c;
}

int _lineEnd(String s, int i, int to) {
  final e = _indexOfCode(s, 0x0a, i, to);
  return e < 0 ? to : e;
}

/// The first [code] in [from, to), or -1. It never looks past [to]: a tokenizer that searches
/// line by line or part by part stays linear.
int _indexOfCode(String s, int code, int from, int to) {
  for (var i = from; i < to; i++) {
    if (s.codeUnitAt(i) == code) return i;
  }
  return -1;
}

/// The first [needle] that lies wholly inside [from, to), or -1; never looks past [to].
int _indexOf(String s, String needle, int from, int to) {
  final first = needle.codeUnitAt(0);
  final last = to - needle.length;
  for (var i = from; i <= last; i++) {
    if (s.codeUnitAt(i) == first && s.startsWith(needle, i)) return i;
  }
  return -1;
}

/// End (exclusive) of a quoted string opening at [i]: after the closing [quote], or at the end
/// of the line when it is not closed (unless [multiline]). A backslash escapes the next char.
int _stringEnd(String s, int i, int to, int quote, {bool multiline = false}) {
  var j = i + 1;
  while (j < to) {
    final c = s.codeUnitAt(j);
    if (c == 0x5c) {
      j += 2;
      continue;
    }
    if (c == quote) return j + 1;
    if (c == 0x0a && !multiline) return j;
    j++;
  }
  return to;
}

/// A string literal at [from, to) as [kind], its escape sequences apart.
void _string(String s, int from, int to, Tok kind, Runs r) {
  r.add(Tok.plain, from);
  var i = from;
  while (i < to) {
    if (s.codeUnitAt(i) == 0x5c && i + 1 < to) {
      r.add(kind, i);
      var e = i + 2;
      final n = s.codeUnitAt(i + 1);
      // An escaped character outside the BMP is a surrogate pair: its halves stay in one run.
      if ((n & 0xFC00) == 0xD800 && e < to && (s.codeUnitAt(e) & 0xFC00) == 0xDC00) e++;
      final hex = n == 0x75 ? 4 : (n == 0x78 ? 2 : 0); // \uXXXX, \xXX
      for (var k = 0; k < hex && e < to && _isHex(s.codeUnitAt(e)); k++) {
        e++;
      }
      r.add(Tok.escape, e > to ? to : e);
      i = e;
    } else {
      i++;
    }
  }
  r.add(kind, to);
}

/// Highlights [from, to) of [s] as [lang] into [r]. [boundary] is a multipart body's
/// boundary, from its Content-Type.
void tokenize(Lang lang, String s, int from, int to, Runs r, {String? boundary}) {
  r.add(Tok.plain, from);
  switch (lang) {
    case Lang.plain:
      break;
    case Lang.json:
      tokenizeJson(s, from, to, r);
    case Lang.sse:
      tokenizeSse(s, from, to, r);
    case Lang.markup:
      tokenizeMarkup(s, from, to, r);
    case Lang.form:
      tokenizeForm(s, from, to, r);
    case Lang.multipart:
      tokenizeMultipart(s, from, to, r, boundary);
    case Lang.javascript:
      tokenizeJs(s, from, to, r);
    case Lang.css:
      tokenizeCss(s, from, to, r);
    case Lang.graphql:
      tokenizeGraphql(s, from, to, r);
    case Lang.protobuf:
      tokenizeProtobuf(s, from, to, r);
  }
  r.add(Tok.plain, to);
}

/// JSON, also several values in a row (NDJSON, JSON lines). A string followed by ':' is a key.
void tokenizeJson(String s, int from, int to, Runs r) {
  var i = from;
  while (i < to) {
    final c = s.codeUnitAt(i);
    if (c == 0x22) {
      final end = _stringEnd(s, i, to, 0x22);
      _string(s, i, end, _nextIs(s, end, to, 0x3a) ? Tok.key : Tok.string, r);
      i = end;
    } else if (c == 0x2d || _isDigit(c)) {
      var j = i + 1;
      while (j < to) {
        final d = s.codeUnitAt(j);
        if (!(_isDigit(d) || d == 0x2e || d == 0x65 || d == 0x45 || d == 0x2b || d == 0x2d)) break;
        j++;
      }
      r.tok(Tok.number, i, j);
      i = j;
    } else if (_isLetter(c)) {
      var j = i + 1;
      while (j < to && _isIdent(s.codeUnitAt(j))) {
        j++;
      }
      final n = j - i;
      if ((n == 4 && (s.startsWith('true', i) || s.startsWith('null', i))) || (n == 5 && s.startsWith('false', i))) {
        r.tok(Tok.literal, i, j);
      }
      i = j;
    } else if (c == 0x7b || c == 0x7d || c == 0x5b || c == 0x5d || c == 0x2c || c == 0x3a) {
      r.tok(Tok.punct, i, i + 1);
      i++;
    } else {
      i++;
    }
  }
  r.add(Tok.plain, to);
}

/// Server-sent events: `field: value` lines, `:` comments; a `data:` value that is JSON is
/// highlighted as JSON.
void tokenizeSse(String s, int from, int to, Runs r) {
  var i = from;
  while (i < to) {
    final eol = _lineEnd(s, i, to);
    var end = eol;
    if (end > i && s.codeUnitAt(end - 1) == 0x0d) end--;
    if (end > i) {
      if (s.codeUnitAt(i) == 0x3a) {
        r.tok(Tok.comment, i, end);
      } else {
        var colon = i;
        while (colon < end && s.codeUnitAt(colon) != 0x3a) {
          colon++;
        }
        r.tok(Tok.key, i, colon);
        if (colon < end) {
          r.tok(Tok.punct, colon, colon + 1);
          var v = colon + 1;
          if (v < end && s.codeUnitAt(v) == 0x20) v++;
          if (v < end) {
            final c = s.codeUnitAt(v);
            if (colon - i == 4 && s.startsWith('data', i) && (c == 0x7b || c == 0x5b)) {
              r.add(Tok.plain, v);
              tokenizeJson(s, v, end, r);
            } else {
              var digits = true;
              for (var k = v; k < end && digits; k++) {
                digits = _isDigit(s.codeUnitAt(k));
              }
              r.tok(digits ? Tok.number : Tok.string, v, end);
            }
          }
        }
      }
    }
    i = eol + 1;
  }
  r.add(Tok.plain, to);
}

/// key=value&key=value; %XX and + inside them are escapes.
void tokenizeForm(String s, int from, int to, Runs r) {
  void part(int a, int b, Tok kind) {
    r.add(Tok.plain, a);
    for (var i = a; i < b; i++) {
      final c = s.codeUnitAt(i);
      if (c == 0x25 && i + 2 < b && _isHex(s.codeUnitAt(i + 1)) && _isHex(s.codeUnitAt(i + 2))) {
        r.add(kind, i);
        r.add(Tok.escape, i + 3);
        i += 2;
      } else if (c == 0x2b) {
        r.add(kind, i);
        r.add(Tok.escape, i + 1);
      }
    }
    r.add(kind, b);
  }

  var i = from;
  while (i < to) {
    var eq = -1;
    var amp = i;
    while (amp < to) {
      final c = s.codeUnitAt(amp);
      if (c == 0x26) break;
      if (c == 0x3d && eq < 0) eq = amp;
      amp++;
    }
    if (eq >= 0) {
      part(i, eq, Tok.key);
      r.tok(Tok.punct, eq, eq + 1);
      part(eq + 1, amp, Tok.string);
    } else {
      part(i, amp, Tok.key);
    }
    if (amp < to) r.tok(Tok.punct, amp, amp + 1);
    i = amp + 1;
  }
  r.add(Tok.plain, to);
}

/// The boundary of a multipart Content-Type, or null.
String? boundaryOf(String contentType) {
  final m = RegExp(r'''boundary=("([^"]*)"|[^;\s]+)''', caseSensitive: false).firstMatch(contentType);
  if (m == null) return null;
  return m.group(2) ?? m.group(1);
}

/// multipart/*: boundary lines, the headers of each part, and each part's body highlighted by
/// its own Content-Type.
void tokenizeMultipart(String s, int from, int to, Runs r, String? boundary) {
  var b = boundary;
  // A boundary the body never uses (a Content-Type lower-cased on the way, say) is no help:
  // read it from the body then.
  if (b != null && b.isNotEmpty && _indexOf(s, '--$b', from, to) < 0) b = null;
  if (b == null || b.isEmpty) {
    // Without a Content-Type: the first line that starts with "--" is the boundary.
    for (var i = from; i < to;) {
      final eol = _lineEnd(s, i, to);
      var end = eol;
      if (end > i && s.codeUnitAt(end - 1) == 0x0d) end--;
      if (end - i > 2 && s.startsWith('--', i)) {
        b = s.substring(i + 2, end);
        if (b.endsWith('--')) b = b.substring(0, b.length - 2);
        break;
      }
      i = eol + 1;
    }
    if (b == null || b.isEmpty) return;
  }
  final delim = '--$b';
  var headers = false;
  var partType = '';
  var bodyStart = -1;
  var i = from;
  while (i < to) {
    final eol = _lineEnd(s, i, to);
    var end = eol;
    if (end > i && s.codeUnitAt(end - 1) == 0x0d) end--;
    final len = end - i;
    final isDelim = s.startsWith(delim, i) &&
        (len == delim.length || (len == delim.length + 2 && s.startsWith('--', i + delim.length)));
    if (isDelim) {
      if (bodyStart >= 0) {
        // The line break before the boundary belongs to it, not to the part.
        var bodyEnd = i;
        if (bodyEnd > bodyStart && s.codeUnitAt(bodyEnd - 1) == 0x0a) bodyEnd--;
        if (bodyEnd > bodyStart && s.codeUnitAt(bodyEnd - 1) == 0x0d) bodyEnd--;
        _multipartBody(s, bodyStart, bodyEnd, partType, r);
        bodyStart = -1;
      }
      r.tok(Tok.keyword, i, end);
      headers = len == delim.length;
      partType = '';
    } else if (headers) {
      if (len == 0) {
        headers = false;
        bodyStart = eol + 1;
      } else {
        var colon = i;
        while (colon < end && s.codeUnitAt(colon) != 0x3a) {
          colon++;
        }
        r.tok(Tok.key, i, colon);
        if (colon < end) {
          r.tok(Tok.punct, colon, colon + 1);
          _headerValue(s, colon + 1, end, r);
          if (colon - i == 12 && s.substring(i, colon).toLowerCase() == 'content-type') {
            partType = s.substring(colon + 1, end).trim().toLowerCase();
          }
        }
      }
    }
    i = eol + 1;
  }
  if (bodyStart >= 0 && bodyStart < to) _multipartBody(s, bodyStart, to, partType, r);
  r.add(Tok.plain, to);
}

/// `form-data; name="file"; filename="a.png"`: plain values as strings, parameters as
/// attribute names and string values.
void _headerValue(String s, int from, int to, Runs r) {
  var i = from;
  while (i < to) {
    final c = s.codeUnitAt(i);
    if (c == 0x20 || c == 0x09) {
      i++;
    } else if (c == 0x3b || c == 0x2c) {
      r.tok(Tok.punct, i, i + 1);
      i++;
    } else {
      var j = i;
      var eq = -1;
      while (j < to) {
        final d = s.codeUnitAt(j);
        if (d == 0x3b) break;
        if (d == 0x3d && eq < 0) eq = j;
        if (d == 0x22) {
          j = _stringEnd(s, j, to, 0x22);
          continue;
        }
        j++;
      }
      var e = j;
      while (e > i && (s.codeUnitAt(e - 1) == 0x20 || s.codeUnitAt(e - 1) == 0x09)) {
        e--;
      }
      if (eq > i) {
        r.tok(Tok.attr, i, eq);
        r.tok(Tok.punct, eq, eq + 1);
        r.tok(Tok.string, eq + 1, e);
      } else {
        r.tok(Tok.string, i, e);
      }
      i = j;
    }
  }
}

void _multipartBody(String s, int from, int to, String type, Runs r) {
  if (to <= from) return;
  r.add(Tok.plain, from);
  final lang = langFor(type, s.substring(from, math.min(to, from + 64)).trimLeft());
  if (lang == Lang.json || lang == Lang.markup || lang == Lang.form || lang == Lang.javascript || lang == Lang.css) {
    tokenize(lang, s, from, to, r);
  }
  r.add(Tok.plain, to);
}

/// [needle] (lower case) found case-insensitively in [from, to), or -1.
int _indexOfCI(String s, String needle, int from, int to) {
  var i = from;
  while (true) {
    i = _indexOfCode(s, needle.codeUnitAt(0), i, to);
    if (i < 0 || i + needle.length > to) return -1;
    if (s.substring(i, i + needle.length).toLowerCase() == needle) return i;
    i++;
  }
}

bool _isNameStart(int c) => _isLetter(c) || c == 0x5f || c == 0x3a || c >= 0x80;

int _nameEnd(String s, int i, int to) {
  while (i < to) {
    final c = s.codeUnitAt(i);
    if (_isSpace(c) || c == 0x3e || c == 0x2f || c == 0x3c || c == 0x3f) break;
    i++;
  }
  return i;
}

/// XML, HTML and SVG: tags, attributes, text, comments, CDATA, declarations; the contents of
/// <script> and <style> as JavaScript (or JSON) and CSS.
void tokenizeMarkup(String s, int from, int to, Runs r) {
  var i = from;
  while (i < to) {
    final lt = _indexOfCode(s, 0x3c, i, to);
    if (lt < 0) {
      _markupText(s, i, to, r);
      break;
    }
    if (lt > i) _markupText(s, i, lt, r);
    i = lt;
    final next = i + 1 < to ? s.codeUnitAt(i + 1) : 0;
    if (s.startsWith('<!--', i)) {
      final e = _indexOf(s, '-->', i + 4, to);
      final end = e < 0 ? to : e + 3;
      r.tok(Tok.comment, i, end);
      i = end;
    } else if (s.startsWith('<![CDATA[', i)) {
      final e = _indexOf(s, ']]>', i + 9, to);
      final close = e < 0 ? to : e;
      r.tok(Tok.punct, i, math.min(i + 9, to));
      r.tok(Tok.string, i + 9, close);
      if (close < to) r.tok(Tok.punct, close, close + 3);
      i = close < to ? close + 3 : to;
    } else if (next == 0x3f || next == 0x21) {
      // <?xml …?>, <!DOCTYPE …>
      r.tok(Tok.punct, i, i + 2);
      final ne = _nameEnd(s, i + 2, to);
      r.tok(Tok.keyword, i + 2, ne);
      i = _tagRest(s, ne, to, r).$1;
    } else if (_isNameStart(next) || next == 0x2f) {
      final closing = next == 0x2f;
      final ns = i + (closing ? 2 : 1);
      r.tok(Tok.punct, i, ns);
      final ne = _nameEnd(s, ns, to);
      r.tok(Tok.tag, ns, ne);
      final (after, selfClosing, type) = _tagRest(s, ne, to, r);
      i = after;
      if (!closing && !selfClosing && ne - ns <= 6) {
        final name = s.substring(ns, ne).toLowerCase();
        if (name == 'script' || name == 'style') {
          final close = _indexOfCI(s, '</$name', i, to);
          final end = close < 0 ? to : close;
          if (end > i) {
            final t = type ?? '';
            final lang = name == 'style'
                ? Lang.css
                : (t.contains('json') ? Lang.json : (t.isEmpty || t.contains('javascript') || t.contains('module') ? Lang.javascript : Lang.plain));
            tokenize(lang, s, i, end, r);
          }
          i = end;
        }
      }
    } else {
      // A '<' that opens nothing is text.
      r.tok(Tok.string, i, i + 1);
      i++;
    }
  }
  r.add(Tok.plain, to);
}

/// Text between tags: a value (string) without the whitespace around it; entities apart.
void _markupText(String s, int from, int to, Runs r) {
  var a = from;
  var b = to;
  while (a < b && _isSpace(s.codeUnitAt(a))) {
    a++;
  }
  while (b > a && _isSpace(s.codeUnitAt(b - 1))) {
    b--;
  }
  if (a == b) return;
  r.add(Tok.plain, a);
  for (var i = a; i < b; i++) {
    if (s.codeUnitAt(i) != 0x26) continue;
    var j = i + 1;
    while (j < b && j - i <= 10 && (_isIdent(s.codeUnitAt(j)) || s.codeUnitAt(j) == 0x23)) {
      j++;
    }
    if (j < b && j > i + 1 && s.codeUnitAt(j) == 0x3b) {
      r.add(Tok.string, i);
      r.add(Tok.escape, j + 1);
      i = j;
    }
  }
  r.add(Tok.string, b);
}

/// The attributes and the end of a tag from [i]: where the tag ends, whether it closed itself,
/// and its `type` attribute (lower case) if it has one.
(int, bool, String?) _tagRest(String s, int i, int to, Runs r) {
  String? type;
  while (i < to) {
    final c = s.codeUnitAt(i);
    if (_isSpace(c)) {
      i++;
      continue;
    }
    if (c == 0x3e) {
      r.tok(Tok.punct, i, i + 1);
      return (i + 1, false, type);
    }
    if ((c == 0x2f || c == 0x3f) && i + 1 < to && s.codeUnitAt(i + 1) == 0x3e) {
      r.tok(Tok.punct, i, i + 2);
      return (i + 2, c == 0x2f, type);
    }
    if (c == 0x3c) return (i, false, type); // the tag was not closed; a new one begins
    if (c == 0x22 || c == 0x27) {
      // A quoted value without a name (DOCTYPE public ids).
      final q = _indexOfCode(s, c, i + 1, to);
      final e = q < 0 ? to : q + 1;
      r.tok(Tok.string, i, e);
      i = e;
      continue;
    }
    if (c == 0x3d) {
      r.tok(Tok.punct, i, i + 1);
      i++;
      continue;
    }
    var j = i;
    while (j < to) {
      final d = s.codeUnitAt(j);
      if (_isSpace(d) || d == 0x3d || d == 0x3e || d == 0x3c || ((d == 0x2f || d == 0x3f) && j + 1 < to && s.codeUnitAt(j + 1) == 0x3e)) break;
      j++;
    }
    r.tok(Tok.attr, i, j);
    final isType = j - i == 4 && s.substring(i, j).toLowerCase() == 'type';
    i = j;
    final k = _skipSpaces(s, i, to);
    if (k < to && s.codeUnitAt(k) == 0x3d) {
      r.tok(Tok.punct, k, k + 1);
      final v = _skipSpaces(s, k + 1, to);
      if (v < to && s.codeUnitAt(v) != 0x3e) {
        final q = s.codeUnitAt(v);
        int e;
        if (q == 0x22 || q == 0x27) {
          final close = _indexOfCode(s, q, v + 1, to);
          e = close < 0 ? to : close + 1;
        } else {
          e = v;
          while (e < to && !_isSpace(s.codeUnitAt(e)) && s.codeUnitAt(e) != 0x3e) {
            e++;
          }
        }
        r.tok(Tok.string, v, e);
        if (isType) type = s.substring(v, e).replaceAll('"', '').replaceAll("'", '').toLowerCase();
        i = e;
      } else {
        i = v;
      }
    }
  }
  return (to, false, type);
}

const _jsKeywords = {
  'break', 'case', 'catch', 'class', 'const', 'continue', 'debugger', 'default', 'delete', 'do', 'else', 'export',
  'extends', 'finally', 'for', 'function', 'if', 'import', 'in', 'instanceof', 'let', 'new', 'return', 'super',
  'switch', 'this', 'throw', 'try', 'typeof', 'var', 'void', 'while', 'with', 'yield', 'async', 'await', 'static',
};
const _jsLiterals = {'true', 'false', 'null', 'undefined', 'NaN', 'Infinity'};
// After these a '/' starts a regular expression, not a division.
const _jsRegexAfter = {'return', 'typeof', 'instanceof', 'in', 'new', 'delete', 'void', 'throw', 'case', 'do', 'else', 'yield', 'await'};

/// JavaScript: comments, strings, template literals (with the code inside `${}`), numbers,
/// regular expressions, keywords, function calls, and object keys.
void tokenizeJs(String s, int from, int to, Runs r) {
  var i = from;
  var regexOk = true;
  var lastPunct = 0;
  // A '/' that did not open a regular expression scanned to its line's end: the rest of that
  // line opens none either, so garbage such as "(/[" repeated stays linear.
  var noRegexUntil = from;
  while (i < to) {
    final c = s.codeUnitAt(i);
    if (_isSpace(c)) {
      i++;
      continue;
    }
    final next = i + 1 < to ? s.codeUnitAt(i + 1) : 0;
    if (c == 0x2f && next == 0x2f) {
      final e = _lineEnd(s, i, to);
      r.tok(Tok.comment, i, e);
      i = e;
      continue;
    }
    if (c == 0x2f && next == 0x2a) {
      final e = _indexOf(s, '*/', i + 2, to);
      final end = e < 0 ? to : e + 2;
      r.tok(Tok.comment, i, end);
      i = end;
      continue;
    }
    if (c == 0x22 || c == 0x27) {
      final e = _stringEnd(s, i, to, c);
      final isKey = (lastPunct == 0x7b || lastPunct == 0x2c) && _nextIs(s, e, to, 0x3a);
      _string(s, i, e, isKey ? Tok.key : Tok.string, r);
      i = e;
      regexOk = false;
      lastPunct = 0;
      continue;
    }
    if (c == 0x60) {
      i = _template(s, i, to, r);
      regexOk = false;
      lastPunct = 0;
      continue;
    }
    if (_isDigit(c) || (c == 0x2e && _isDigit(next))) {
      final hex = c == 0x30 && (next | 0x20) == 0x78;
      var j = i + 1;
      while (j < to) {
        final d = s.codeUnitAt(j);
        if (_isIdent(d) || d == 0x2e) {
          j++;
        } else if ((d == 0x2b || d == 0x2d) && !hex && (s.codeUnitAt(j - 1) | 0x20) == 0x65) {
          j++;
        } else {
          break;
        }
      }
      r.tok(Tok.number, i, j);
      i = j;
      regexOk = false;
      lastPunct = 0;
      continue;
    }
    if (_isIdentStart(c)) {
      var j = i + 1;
      while (j < to && _isIdent(s.codeUnitAt(j))) {
        j++;
      }
      final w = s.substring(i, j);
      if (_jsLiterals.contains(w)) {
        r.tok(Tok.literal, i, j);
        regexOk = false;
      } else if (_jsKeywords.contains(w)) {
        r.tok(Tok.keyword, i, j);
        regexOk = _jsRegexAfter.contains(w);
      } else {
        final k = _skipSpaces(s, j, to);
        final nc = k < to ? s.codeUnitAt(k) : 0;
        if (nc == 0x28) {
          r.tok(Tok.function, i, j);
        } else if (nc == 0x3a && (lastPunct == 0x7b || lastPunct == 0x2c)) {
          r.tok(Tok.key, i, j);
        }
        regexOk = false;
      }
      lastPunct = 0;
      i = j;
      continue;
    }
    if (c == 0x2f && regexOk && i >= noRegexUntil) {
      final e = _regexEnd(s, i, to);
      if (e > 0) {
        r.tok(Tok.string, i, e);
        i = e;
        regexOk = false;
        lastPunct = 0;
        continue;
      }
      noRegexUntil = _lineEnd(s, i, to);
    }
    r.tok(Tok.punct, i, i + 1);
    regexOk = !(c == 0x29 || c == 0x5d || c == 0x7d);
    lastPunct = c;
    i++;
  }
  r.add(Tok.plain, to);
}

/// End of a regular expression literal at [i], or -1 when it is not one; it never looks
/// past the line's end (a regular expression cannot span lines, not even escaped).
int _regexEnd(String s, int i, int to) {
  var j = i + 1;
  var inClass = false;
  while (j < to) {
    final d = s.codeUnitAt(j);
    if (d == 0x0a) return -1;
    if (d == 0x5c) {
      if (j + 1 < to && s.codeUnitAt(j + 1) == 0x0a) return -1;
      j += 2;
      continue;
    }
    if (d == 0x5b) {
      inClass = true;
    } else if (d == 0x5d) {
      inClass = false;
    } else if (d == 0x2f && !inClass) {
      j++;
      while (j < to && _isLetter(s.codeUnitAt(j))) {
        j++;
      }
      return j;
    }
    j++;
  }
  return -1;
}

/// A template literal at [i]; returns its end.
int _template(String s, int i, int to, Runs r) {
  r.add(Tok.plain, i);
  var j = i + 1;
  while (j < to) {
    final c = s.codeUnitAt(j);
    if (c == 0x5c) {
      j += 2;
      continue;
    }
    if (c == 0x60) {
      r.add(Tok.string, j + 1);
      return j + 1;
    }
    if (c == 0x24 && j + 1 < to && s.codeUnitAt(j + 1) == 0x7b) {
      r.add(Tok.string, j);
      var depth = 1;
      var k = j + 2;
      while (k < to) {
        final d = s.codeUnitAt(k);
        if (d == 0x7b) {
          depth++;
        } else if (d == 0x7d) {
          depth--;
          if (depth == 0) break;
        }
        k++;
      }
      r.tok(Tok.punct, j, j + 2);
      tokenizeJs(s, j + 2, k, r);
      if (k >= to) return to;
      r.tok(Tok.punct, k, k + 1);
      j = k + 1;
      continue;
    }
    j++;
  }
  r.add(Tok.string, to);
  return to;
}

bool _isCssIdent(int c) => _isLetter(c) || c == 0x5f || c == 0x2d || c >= 0x80;
bool _isCssIdentChar(int c) => _isCssIdent(c) || _isDigit(c);

/// CSS: selectors, properties, values (numbers with units, colours, functions), at-rules,
/// strings and comments.
void tokenizeCss(String s, int from, int to, Runs r) {
  var i = from;
  var depth = 0;
  var mode = 0; // 0 selector or at-rule prelude, 1 property name, 2 value
  var statement = true;
  while (i < to) {
    final c = s.codeUnitAt(i);
    if (_isSpace(c)) {
      i++;
      continue;
    }
    final next = i + 1 < to ? s.codeUnitAt(i + 1) : 0;
    if (c == 0x2f && next == 0x2a) {
      final e = _indexOf(s, '*/', i + 2, to);
      final end = e < 0 ? to : e + 2;
      r.tok(Tok.comment, i, end);
      i = end;
      continue;
    }
    if (statement) {
      // Inside a block a statement is a declaration unless a '{' comes before its end.
      mode = depth == 0 ? 0 : _cssStatement(s, i, to);
      statement = false;
    }
    if (c == 0x22 || c == 0x27) {
      final e = _stringEnd(s, i, to, c);
      _string(s, i, e, Tok.string, r);
      i = e;
    } else if (c == 0x40) {
      var j = i + 1;
      while (j < to && _isCssIdentChar(s.codeUnitAt(j))) {
        j++;
      }
      r.tok(Tok.keyword, i, j);
      i = j;
    } else if (c == 0x7b || c == 0x7d || c == 0x3b) {
      r.tok(Tok.punct, i, i + 1);
      if (c == 0x7b) depth++;
      if (c == 0x7d && depth > 0) depth--;
      statement = true;
      i++;
    } else if (c == 0x3a && mode == 1) {
      r.tok(Tok.punct, i, i + 1);
      mode = 2;
      i++;
    } else if (c == 0x21 && s.startsWith('important', _skipSpaces(s, i + 1, to))) {
      final e = _skipSpaces(s, i + 1, to) + 9;
      r.tok(Tok.keyword, i, e);
      i = e;
    } else if (c == 0x23 && mode == 2) {
      var j = i + 1;
      while (j < to && _isCssIdentChar(s.codeUnitAt(j))) {
        j++;
      }
      r.tok(Tok.number, i, j);
      i = j;
    } else if (_isDigit(c) || ((c == 0x2e || c == 0x2d || c == 0x2b) && _isDigit(next))) {
      var j = i + 1;
      while (j < to) {
        final d = s.codeUnitAt(j);
        if (!(_isDigit(d) || d == 0x2e || _isLetter(d) || d == 0x25)) break;
        j++;
      }
      r.tok(Tok.number, i, j);
      i = j;
    } else if (_isCssIdent(c) || (mode == 0 && (c == 0x2e || c == 0x23) && _isCssIdent(next))) {
      var j = i + 1;
      while (j < to && _isCssIdentChar(s.codeUnitAt(j))) {
        j++;
      }
      final kind = switch (mode) {
        0 => Tok.tag,
        1 => Tok.key,
        _ => j < to && s.codeUnitAt(j) == 0x28 ? Tok.function : Tok.string,
      };
      r.tok(kind, i, j);
      i = j;
    } else {
      r.tok(Tok.punct, i, i + 1);
      i++;
    }
  }
  r.add(Tok.plain, to);
}

int _cssStatement(String s, int i, int to) {
  for (var j = i; j < to; j++) {
    final c = s.codeUnitAt(j);
    if (c == 0x7b) return 0;
    if (c == 0x3b || c == 0x7d) return 1;
  }
  return 1;
}

const _gqlKeywords = {
  'query', 'mutation', 'subscription', 'fragment', 'on', 'schema', 'type', 'interface', 'union', 'enum', 'input',
  'scalar', 'extend', 'directive', 'implements', 'repeatable',
};
const _gqlOperations = {'query', 'mutation', 'subscription', 'fragment'};

bool _isGqlNameStart(int c) => _isLetter(c) || c == 0x5f;
bool _isGqlName(int c) => _isGqlNameStart(c) || _isDigit(c);

/// GraphQL: keywords, operation names, fields, arguments, $variables, @directives, types
/// (capitalised names), enum values (all capitals), strings, numbers and comments.
void tokenizeGraphql(String s, int from, int to, Runs r) {
  var i = from;
  var braces = 0;
  var spread = false;
  var afterOperation = false;
  while (i < to) {
    final c = s.codeUnitAt(i);
    if (_isSpace(c)) {
      i++;
      continue;
    }
    final wasSpread = spread;
    final wasOperation = afterOperation;
    spread = false;
    afterOperation = false;
    final next = i + 1 < to ? s.codeUnitAt(i + 1) : 0;
    if (c == 0x23) {
      final e = _lineEnd(s, i, to);
      r.tok(Tok.comment, i, e);
      i = e;
    } else if (c == 0x22) {
      final block = s.startsWith('"""', i);
      int e;
      if (block) {
        final close = _indexOf(s, '"""', i + 3, to);
        e = close < 0 ? to : close + 3;
        r.tok(Tok.string, i, e);
      } else {
        e = _stringEnd(s, i, to, 0x22);
        _string(s, i, e, Tok.string, r);
      }
      i = e;
    } else if ((c == 0x24 || c == 0x40) && _isGqlNameStart(next)) {
      var j = i + 1;
      while (j < to && _isGqlName(s.codeUnitAt(j))) {
        j++;
      }
      r.tok(c == 0x24 ? Tok.attr : Tok.keyword, i, j);
      i = j;
    } else if (_isDigit(c) || (c == 0x2d && _isDigit(next))) {
      var j = i + 1;
      while (j < to) {
        final d = s.codeUnitAt(j);
        if (!(_isDigit(d) || d == 0x2e || d == 0x65 || d == 0x45 || d == 0x2b || d == 0x2d)) break;
        j++;
      }
      r.tok(Tok.number, i, j);
      i = j;
    } else if (_isGqlNameStart(c)) {
      var j = i + 1;
      while (j < to && _isGqlName(s.codeUnitAt(j))) {
        j++;
      }
      final w = s.substring(i, j);
      final Tok kind;
      if (w == 'true' || w == 'false' || w == 'null') {
        kind = Tok.literal;
      } else if ((braces == 0 && _gqlKeywords.contains(w)) || (w == 'on' && wasSpread)) {
        kind = Tok.keyword;
        afterOperation = _gqlOperations.contains(w);
      } else if (wasOperation) {
        kind = Tok.function;
      } else if (braces > 0 && !wasSpread && w.length > 1 && w == w.toUpperCase() && _isUpper(c)) {
        kind = Tok.literal; // an enum value in the arguments (at the top, ID and the like are types)
      } else if (_isUpper(c)) {
        kind = Tok.type;
      } else if (_nextIs(s, j, to, 0x3a)) {
        kind = Tok.attr; // an alias or an argument
      } else {
        kind = Tok.key; // a field
      }
      r.tok(kind, i, j);
      i = j;
    } else if (c == 0x2e && s.startsWith('...', i)) {
      r.tok(Tok.punct, i, i + 3);
      spread = true;
      i += 3;
    } else {
      if (c == 0x7b) braces++;
      if (c == 0x7d && braces > 0) braces--;
      r.tok(Tok.punct, i, i + 1);
      i++;
    }
  }
  r.add(Tok.plain, to);
}

/// The `protoc --decode_raw` style text of protobufToText: field numbers as keys, values as
/// strings and numbers, the notes after '#' as comments, gRPC trailers as name: value.
void tokenizeProtobuf(String s, int from, int to, Runs r) {
  var i = from;
  var trailers = false;
  while (i < to) {
    final eol = _lineEnd(s, i, to);
    var p = i;
    while (p < eol && (s.codeUnitAt(p) == 0x20 || s.codeUnitAt(p) == 0x09)) {
      p++;
    }
    if (p < eol) {
      final c = s.codeUnitAt(p);
      if (c == 0x23) {
        r.tok(Tok.comment, p, eol);
        if (s.startsWith('# trailers', p)) trailers = true;
      } else if (trailers) {
        var colon = p;
        while (colon < eol && s.codeUnitAt(colon) != 0x3a) {
          colon++;
        }
        r.tok(Tok.key, p, colon);
        if (colon < eol) {
          r.tok(Tok.punct, colon, colon + 1);
          r.tok(Tok.string, _skipSpaces(s, colon + 1, eol), eol);
        }
      } else if (c == 0x7d) {
        r.tok(Tok.punct, p, p + 1);
      } else if (_isDigit(c)) {
        var j = p;
        while (j < eol && _isDigit(s.codeUnitAt(j))) {
          j++;
        }
        r.tok(Tok.key, p, j);
        if (j < eol && s.codeUnitAt(j) == 0x3a) {
          r.tok(Tok.punct, j, j + 1);
          var k = j + 1;
          while (k < eol && s.codeUnitAt(k) == 0x20) {
            k++;
          }
          if (k < eol && s.codeUnitAt(k) == 0x22) {
            final e = _stringEnd(s, k, eol, 0x22);
            _string(s, k, e, Tok.string, r);
            k = e;
          } else {
            // The value runs to a note ("  # …") or to the end of its line.
            final note = _indexOf(s, '  #', k, eol);
            var ve = note < 0 ? eol : note;
            while (ve > k && s.codeUnitAt(ve - 1) == 0x20) {
              ve--;
            }
            r.tok(Tok.number, k, ve);
            k = ve;
          }
          final hash = _indexOfCode(s, 0x23, k, eol);
          if (hash >= 0) r.tok(Tok.comment, hash, eol);
        } else {
          final b = _indexOfCode(s, 0x7b, j, eol);
          if (b >= 0) r.tok(Tok.punct, b, b + 1);
        }
      }
    }
    i = eol + 1;
  }
  r.add(Tok.plain, to);
}

/// The format of a body from its Content-Type (lower case), or from how [head] (the text's
/// start, leading whitespace trimmed) looks when the type says nothing.
Lang langFor(String contentType, String head) {
  final ct = contentType;
  if (ct.contains('event-stream')) return Lang.sse;
  if (ct.contains('multipart/')) return Lang.multipart;
  if (ct.contains('x-www-form-urlencoded')) return Lang.form;
  if (ct.contains('graphql') && !ct.contains('json')) return Lang.graphql;
  if (ct.contains('json')) return Lang.json;
  if (ct.contains('javascript') || ct.contains('ecmascript')) return Lang.javascript;
  if (ct.contains('css')) return Lang.css;
  if (ct.contains('xml') || ct.contains('html') || ct.contains('svg')) return Lang.markup;
  if (head.startsWith('{') || head.startsWith('[')) return Lang.json;
  if (head.startsWith('<')) return Lang.markup;
  return Lang.plain;
}

/// How many columns a UTF-16 code unit takes in a monospaced font: CJK and emoji two, the
/// second half of a surrogate pair and combining marks none.
int colsOf(int c) {
  if (c < 0x300) return 1;
  if (c >= 0xDC00 && c <= 0xDFFF) return 0;
  if (c >= 0xD800 && c <= 0xDBFF) return 2;
  if (c <= 0x36F) return 0;
  if (c < 0x1100) return 1;
  if (c <= 0x115F ||
      (c >= 0x2E80 && c <= 0xA4CF) ||
      (c >= 0xAC00 && c <= 0xD7A3) ||
      (c >= 0xF900 && c <= 0xFAFF) ||
      (c >= 0xFE30 && c <= 0xFE4F) ||
      (c >= 0xFF00 && c <= 0xFF60) ||
      (c >= 0xFFE0 && c <= 0xFFE6)) {
    return 2;
  }
  return 1;
}

/// Columns of [s] between [from] and [to].
int colsBetween(String s, int from, int to) {
  var n = 0;
  for (var i = from; i < to; i++) {
    n += colsOf(s.codeUnitAt(i));
  }
  return n;
}

/// A growable list of ints in a typed array.
class _IntBuf {
  Int32List _a = Int32List(256);
  int n = 0;
  void add(int v) {
    if (n == _a.length) _a = Int32List(n * 2)..setRange(0, n, _a);
    _a[n++] = v;
  }

  Int32List done() => _a.sublist(0, n);
}

/// What the code view shows: the text, its token runs, and per line where it starts, its
/// indent (leading spaces and tabs, a tab as 4 columns) and how many indent guides it gets.
class CodeDoc {
  CodeDoc._(this.text, this.kinds, this.ends, this.lineStarts, this.lead, this.indent, this.lineCols, this.levels, this.indentUnit, this.maxCols);

  /// Builds the document of [text]. With [segments] each range is highlighted in its own
  /// language (a GraphQL request: the query, then its variables as JSON); otherwise the whole
  /// text is [lang].
  factory CodeDoc.build(String text, {Lang lang = Lang.plain, String? boundary, List<(int, int, Lang)>? segments}) {
    final r = Runs();
    if (segments != null) {
      for (final (a, b, l) in segments) {
        tokenize(l, text, a, b, r);
      }
    } else if (lang != Lang.plain) {
      tokenize(lang, text, 0, text.length, r, boundary: boundary);
    }
    final (kinds, ends) = r.finish(text.length);

    final starts = _IntBuf()..add(0);
    for (var i = text.indexOf('\n'); i >= 0; i = text.indexOf('\n', i + 1)) {
      starts.add(i + 1);
    }
    final lineStarts = starts.done();
    final lines = lineStarts.length;
    final lead = Uint16List(lines);
    final indent = Uint16List(lines);
    final lineCols = Int32List(lines);
    final blank = Uint8List(lines);
    final hist = List<int>.filled(9, 0);
    var prevIndent = 0;
    var maxCols = 0;
    for (var l = 0; l < lines; l++) {
      final s = lineStarts[l];
      final e = l + 1 < lines ? lineStarts[l + 1] - 1 : text.length;
      var j = s;
      var cols = 0;
      while (j < e) {
        final c = text.codeUnitAt(j);
        if (c == 0x20) {
          cols++;
        } else if (c == 0x09) {
          cols += 4;
        } else {
          break;
        }
        j++;
      }
      lead[l] = math.min(j - s, 0xFFFF);
      indent[l] = math.min(cols, 0xFFFF);
      var end = e;
      if (end > j && text.codeUnitAt(end - 1) == 0x0d) end--;
      if (j >= end) {
        blank[l] = 1;
        lineCols[l] = cols;
        continue;
      }
      // Width of the rest: one column a character unless a wide one is met.
      var w = cols;
      for (var k = j; k < end; k++) {
        final c = text.codeUnitAt(k);
        w += c < 0x300 ? 1 : colsOf(c);
      }
      lineCols[l] = w;
      if (w > maxCols) maxCols = w;
      final inc = cols - prevIndent;
      if (inc > 0 && inc <= 8) hist[inc]++;
      prevIndent = cols;
    }
    // The indent step is the most common increase from one line to the next.
    var unit = 2;
    var best = 0;
    for (var k = 1; k <= 8; k++) {
      if (hist[k] > best) {
        best = hist[k];
        unit = k;
      }
    }
    // A line gets a guide per indent step; a blank line continues the guides around it.
    final levels = Uint8List(lines);
    for (var l = 0; l < lines; l++) {
      if (blank[l] == 0) levels[l] = math.min(indent[l] ~/ unit, 255);
    }
    var nextLevel = 0;
    for (var l = lines - 1; l >= 0; l--) {
      if (blank[l] == 0) {
        nextLevel = levels[l];
      } else {
        levels[l] = nextLevel; // the smaller of the two neighbours, set below
      }
    }
    var prevLevel = 0;
    for (var l = 0; l < lines; l++) {
      if (blank[l] == 0) {
        prevLevel = levels[l];
      } else if (prevLevel < levels[l]) {
        levels[l] = prevLevel;
      }
    }
    return CodeDoc._(text, kinds, ends, lineStarts, lead, indent, lineCols, levels, unit, maxCols);
  }

  final String text;

  /// Token runs: run i has kind Tok.values[kinds[i]] and ends at ends[i]; it starts where the
  /// previous one ends.
  final Uint8List kinds;
  final Int32List ends;
  final Int32List lineStarts;

  /// Leading spaces and tabs of each line (characters) and their width in columns.
  final Uint16List lead;
  final Uint16List indent;

  /// Width of each line in columns, indent included.
  final Int32List lineCols;

  /// Indent guides of each line.
  final Uint8List levels;

  /// Columns per indent step (2 for the formatted JSON and XML).
  final int indentUnit;

  /// The widest line, in columns.
  final int maxCols;

  int get lineCount => lineStarts.length;

  /// Whether the text has colours beyond plain.
  bool get highlighted => kinds.length > 1 || (kinds.isNotEmpty && kinds[0] != Tok.plain.index);

  /// Where line [l]'s text ends: before its line break (and a '\r' before it).
  int contentEnd(int l) {
    var e = l + 1 < lineStarts.length ? lineStarts[l + 1] - 1 : text.length;
    if (e > lineStarts[l] && text.codeUnitAt(e - 1) == 0x0d) e--;
    return e;
  }

  /// The line that holds [offset].
  int lineOf(int offset) {
    var lo = 0, hi = lineStarts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (lineStarts[mid] <= offset) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  /// The first run that ends after [offset].
  int runAt(int offset) {
    var lo = 0, hi = ends.length - 1;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (ends[mid] > offset) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    return lo;
  }

  late final String _lower = text.toLowerCase();

  /// Where [query] occurs, ignoring case; at most [cap] matches.
  List<int> findAll(String query, {int cap = 100000}) {
    if (query.isEmpty) return const [];
    // Lower-casing can change the length (a few letters become two); search as is then.
    final same = _lower.length == text.length;
    final hay = same ? _lower : text;
    final q = same ? query.toLowerCase() : query;
    final out = <int>[];
    for (var i = hay.indexOf(q); i >= 0 && out.length < cap; i = hay.indexOf(q, i + q.length)) {
      out.add(i);
    }
    return out;
  }
}

/// A document laid out in rows of at most [cols] columns: a line longer than that continues on
/// more rows, each starting at the line's indent. Without wrapping [cols] is [noWrapCols], so
/// only a giant line is cut.
class RowLayout {
  RowLayout._(this.cols, this.maxHang, this.line, this.start, this.firstRow);

  /// Without wrapping a line is still cut at this many columns, so one row never holds
  /// a whole minified megabyte.
  static const noWrapCols = 4000;

  /// A continuation row keeps at least this many columns for text, however deep the indent
  /// (fewer only when the whole row is narrower: a row is never wider than [cols]).
  static const minText = 20;

  final int cols;

  /// The deepest indent a row starts at.
  final int maxHang;

  /// The line of each row, and where its text starts.
  final Int32List line;
  final Int32List start;

  /// The first row of each line, plus the row count at the end.
  final Int32List firstRow;

  int get count => line.length;

  /// Where row [r]'s text ends.
  int end(CodeDoc d, int r) => r + 1 < count && line[r + 1] == line[r] ? start[r + 1] : d.contentEnd(line[r]);

  /// The column row [r]'s text starts at.
  int hang(CodeDoc d, int r) => math.min(d.indent[line[r]], maxHang);

  /// The row that shows [offset].
  int rowOf(CodeDoc d, int offset) {
    final l = d.lineOf(offset);
    var r = firstRow[l];
    final last = firstRow[l + 1] - 1;
    while (r < last && start[r + 1] <= offset) {
      r++;
    }
    return r;
  }

  /// The widest row, in columns.
  int widest(CodeDoc d) => math.min(d.maxCols, cols + maxHang);

  /// Row [r] cut into pieces of about [width] columns, so that a very long row (without
  /// wrapping) is drawn only where it is on screen: where each piece starts in the text and
  /// at which column of the row. A piece starts at the first character at or past its
  /// column, never inside a surrogate pair.
  (Int32List, Int32List) pieces(CodeDoc d, int r, int width) {
    final s = d.text;
    final starts = _IntBuf()..add(start[r]);
    final at = _IntBuf()..add(0);
    final e = end(d, r);
    var col = 0;
    var next = width;
    for (var j = start[r]; j < e; j++) {
      final c = s.codeUnitAt(j);
      if (col >= next && (c & 0xFC00) != 0xDC00) {
        starts.add(j);
        at.add(col);
        next = col + width;
      }
      col += colsOf(c);
    }
    return (starts.done(), at.done());
  }

  /// The column of [offset] in row [r], counted from the row's text (its indent not included).
  int colIn(CodeDoc d, int r, int offset) => colsBetween(d.text, start[r], math.max(start[r], math.min(offset, end(d, r))));

  static RowLayout build(CodeDoc d, int cols) {
    final maxHang = math.max(0, cols - minText);
    final lines = d.lineCount;
    final line = _IntBuf();
    final start = _IntBuf();
    final firstRow = Int32List(lines + 1);
    final s = d.text;
    for (var l = 0; l < lines; l++) {
      firstRow[l] = line.n;
      final cs = d.lineStarts[l] + d.lead[l];
      final ce = d.contentEnd(l);
      final hang = math.min(d.indent[l], maxHang);
      // maxHang leaves min(cols, minText) columns at least; never more than the row holds.
      final avail = math.max(1, cols - hang);
      if (cs >= ce || d.lineCols[l] - d.indent[l] <= avail) {
        line.add(l);
        start.add(math.min(cs, ce));
        continue;
      }
      var pos = cs;
      while (pos < ce) {
        line.add(l);
        start.add(pos);
        var col = 0;
        var j = pos;
        var soft = -1;
        while (j < ce) {
          final w = colsOf(s.codeUnitAt(j));
          if (col + w > avail) break;
          col += w;
          j++;
          final c = s.codeUnitAt(j - 1);
          if (c == 0x20 || c == 0x2c || c == 0x3b || c == 0x26 || c == 0x2f || c == 0x2d) soft = j;
        }
        if (j >= ce) break;
        if (j == pos) j = pos + 1; // one character wider than the row still moves on
        // Do not split a surrogate pair.
        if (j > pos + 1 && j < ce && (s.codeUnitAt(j) & 0xFC00) == 0xDC00) j--;
        // Break after a space or a separator when it is near the end of the row.
        if (soft > pos && j - soft <= avail ~/ 4) j = soft;
        // Spaces at the break stay at the end of the row (unseen), not at the next one's start.
        while (j < ce && s.codeUnitAt(j) == 0x20) {
          j++;
        }
        pos = j;
      }
    }
    firstRow[lines] = line.n;
    return RowLayout._(cols, maxHang, line.done(), start.done(), firstRow);
  }
}

/// The text a selection copies: the document between its two edges, [a] and [b] (in either
/// order), as the body has it: indent, blank lines and line breaks kept, and the characters
/// that rows draw as pictures (CR, U+2028) as themselves. Null when nothing is selected.
String? selectionText(CodeDoc d, int? a, int? b) {
  if (a == null || b == null) return null;
  final from = math.max(0, math.min(a, b));
  final to = math.min(d.text.length, math.max(a, b));
  return from >= to ? null : d.text.substring(from, to);
}
