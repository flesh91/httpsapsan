import 'dart:convert';

/// JSON laid out and read from its own text, so that nothing in it changes on the way: numbers
/// keep their digits (14.50, ids past 64 bits), a repeated name stays twice, the order is as sent.

/// [text] with a line for every value and two spaces a level; null when it is not JSON. JSON that
/// its indent would blow up comes back as it is.
String? formatJsonText(String text) {
  try {
    jsonDecode(text);
  } on FormatException {
    return null;
  }
  return indentJson(text);
}

/// An indent past this many characters and [_blowUp] times the text is not worth it: nesting
/// thousands deep would turn kilobytes into gigabytes.
const _indentLimit = 2 * 1024 * 1024;
const _blowUp = 8;

/// Lays out [text], known to be JSON. With [readable] the escapes in strings are shown as their
/// characters (for the viewers: "\u0416" cannot be read or searched); the value is the same.
String indentJson(String text, {bool readable = false}) {
  final out = StringBuffer();
  final n = text.length;
  final breaks = ['\n'];
  var depth = 0;
  // What is written goes in runs: from here to the next place where white space changes.
  var from = 0;
  void upTo(int to) {
    if (to > from) out.write(text.substring(from, to));
    from = to;
  }

  void br() {
    if (depth >= breaks.length) breaks.add('\n${'  ' * depth}');
    out.write(breaks[depth]);
  }

  for (var i = 0; i < n;) {
    final c = text.codeUnitAt(i);
    switch (c) {
      case 0x22:
        var end = i + 1;
        var escaped = false;
        for (int s; (s = text.codeUnitAt(end)) != 0x22; end++) {
          if (s != 0x5c) continue;
          escaped = true;
          end++;
        }
        end++;
        if (escaped && readable) {
          upTo(i);
          out.write(jsonEncode(jsonDecode(text.substring(i, end))));
          from = end;
        }
        i = end;
      case 0x20 || 0x09 || 0x0a || 0x0d:
        upTo(i);
        from = ++i;
      case 0x7b || 0x5b:
        if (out.length > _indentLimit && out.length > _blowUp * n) return text;
        upTo(i + 1);
        i = _skipSpace(text, i + 1);
        from = i;
        // An empty one stays on its line.
        if (text.codeUnitAt(i) == c + 2) {
          i++;
        } else {
          depth++;
          br();
        }
      case 0x7d || 0x5d:
        upTo(i);
        depth--;
        br();
        i++;
      case 0x2c:
        upTo(++i);
        br();
      case 0x3a:
        upTo(++i);
        out.write(' ');
      default:
        i++;
    }
  }
  upTo(n);
  return out.toString();
}

/// A value of a JSON text for the tree: where it is in the text, and the name it has in its
/// object. What is inside is read when it is first asked for.
class JsonNode {
  JsonNode._(this._text, this._start, this._end, [this.name]);

  /// [text] as a tree, or null when it is not JSON.
  static JsonNode? parse(String text) {
    try {
      jsonDecode(text);
    } on FormatException {
      return null;
    }
    return JsonNode.of(text);
  }

  /// The tree of [text], known to be JSON.
  factory JsonNode.of(String text) {
    final start = _skipSpace(text, 0);
    return JsonNode._(text, start, _valueEnd(text, start));
  }

  final String _text;
  final int _start, _end;

  /// Null in an array and at the top.
  final String? name;

  /// A tree shows this many values of one object or array.
  static const shownLimit = 2000;

  bool get isObject => _text.codeUnitAt(_start) == 0x7b;
  bool get isArray => _text.codeUnitAt(_start) == 0x5b;
  bool get isString => _text.codeUnitAt(_start) == 0x22;

  /// The value as it is written.
  String get source => _text.substring(_start, _end);

  /// A string's characters.
  String get string => _string(_text, _start, _end);

  /// The first [shownLimit] values of an object or array, and how many there are.
  late final (List<JsonNode>, int) shown = _read(shownLimit);

  /// Every value of an object or array.
  List<JsonNode> get all => _read(_text.length).$1;

  (List<JsonNode>, int) _read(int limit) {
    final out = <JsonNode>[];
    var count = 0;
    if (!isObject && !isArray) return (out, 0);
    final object = isObject;
    for (var i = _skipSpace(_text, _start + 1); i < _end - 1;) {
      String? name;
      if (object) {
        final end = _stringEnd(_text, i);
        if (count < limit) name = _string(_text, i, end);
        // Past the colon.
        i = _skipSpace(_text, _skipSpace(_text, end) + 1);
      }
      final end = _valueEnd(_text, i);
      if (count < limit) out.add(JsonNode._(_text, i, end, name));
      count++;
      i = _skipSpace(_text, end);
      // Past the comma, or at the closing bracket.
      if (_text.codeUnitAt(i) == 0x2c) i = _skipSpace(_text, i + 1);
    }
    return (out, count);
  }
}

String _string(String text, int start, int end) {
  final s = text.substring(start + 1, end - 1);
  return s.contains(r'\') ? jsonDecode(text.substring(start, end)) as String : s;
}

int _skipSpace(String text, int i) {
  for (; i < text.length; i++) {
    final c = text.codeUnitAt(i);
    if (c != 0x20 && c != 0x0a && c != 0x0d && c != 0x09) break;
  }
  return i;
}

/// Where the string that starts at [i] ends, its closing quote included.
int _stringEnd(String text, int i) {
  for (i++;; i++) {
    final c = text.codeUnitAt(i);
    if (c == 0x5c) {
      i++;
    } else if (c == 0x22) {
      return i + 1;
    }
  }
}

/// Where the value that starts at [i] ends.
int _valueEnd(String text, int i) {
  final first = text.codeUnitAt(i);
  if (first == 0x22) return _stringEnd(text, i);
  final n = text.length;
  if (first != 0x7b && first != 0x5b) {
    for (; i < n; i++) {
      final c = text.codeUnitAt(i);
      if (c == 0x2c || c == 0x7d || c == 0x5d || c <= 0x20) break;
    }
    return i;
  }
  var depth = 0;
  while (true) {
    final c = text.codeUnitAt(i);
    if (c == 0x22) {
      i = _stringEnd(text, i);
      continue;
    }
    i++;
    if (c == 0x7b || c == 0x5b) {
      depth++;
    } else if ((c == 0x7d || c == 0x5d) && --depth == 0) {
      return i;
    }
  }
}
