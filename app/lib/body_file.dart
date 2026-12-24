import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'syntax.dart' show boundaryOf;

/// Bodies as bytes, without Flutter: whether one can be edited as text, the parts of a
/// multipart body, and the name and type of a file to save one in.

/// A body that comes back unchanged through a text field: its text with line breaks as "\n",
/// and whether they were "\r\n" in the bytes.
typedef EditableBody = ({String text, bool crlf});

final _controls = RegExp('[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f]');
final _mixedBreaks = RegExp(r'(^|[^\r])\n|\r(?!\n)');

/// Text only when the bytes come back unchanged through a text field, as the web composer
/// decides (core/web/app.js editableText): valid UTF-8 (a BOM kept), no NUL or other control
/// character besides tab and line breaks, and line breaks either all "\n" or all "\r\n".
/// Otherwise null: the body is binary.
EditableBody? editableBody(Uint8List bytes) {
  String s;
  try {
    // Dart's decoder drops a leading BOM: keep it, so the bytes come back as they were.
    final bom = bytes.length >= 3 && bytes[0] == 0xef && bytes[1] == 0xbb && bytes[2] == 0xbf;
    s = bom ? '\ufeff${utf8.decode(Uint8List.sublistView(bytes, 3))}' : utf8.decode(bytes);
  } on FormatException {
    return null;
  }
  if (_controls.hasMatch(s)) return null;
  if (s.contains('\r') && _mixedBreaks.hasMatch(s)) return null;
  final crlf = s.contains('\r\n');
  return (text: crlf ? s.replaceAll('\r\n', '\n') : s, crlf: crlf);
}

final _anyBreak = RegExp(r'\r?\n');

/// The bytes the composer sends: [binary] as it is when the body was not text, otherwise
/// [text] in UTF-8 with its line breaks as "\r\n" again when [crlf].
Uint8List composeBodyBytes({Uint8List? binary, required String text, bool crlf = false}) {
  if (binary != null) return binary;
  if (text.isEmpty) return Uint8List(0);
  return Uint8List.fromList(utf8.encode(crlf ? text.replaceAll(_anyBreak, '\r\n') : text));
}

/// One part of a multipart body: its headers and its bytes as sent; [partial] when the body
/// ends inside it (no delimiter after it), so its bytes may be only a beginning.
class MultipartPart {
  const MultipartPart({required this.headers, required this.body, this.partial = false});
  final List<(String, String)> headers;
  final Uint8List body;
  final bool partial;

  String? header(String name) {
    final n = name.toLowerCase();
    for (final (k, v) in headers) {
      if (k.toLowerCase() == n) return v;
    }
    return null;
  }

  String? get _disposition => header('content-disposition');

  /// The form field ("name" of Content-Disposition). Quoted values are read as they are:
  /// browsers send a Windows path's backslashes unescaped.
  String? get name => _disposition == null ? null : dispositionParam(_disposition!, 'name', raw: true);

  /// The file name it was sent with, if it is a file.
  String? get filename => _disposition == null ? null : dispositionFilename(_disposition!, raw: true);

  String? get contentType => header('content-type');
}

int _indexOf(Uint8List hay, List<int> needle, int from) {
  if (needle.isEmpty) return -1;
  final first = needle[0];
  final last = hay.length - needle.length;
  outer:
  for (var i = from < 0 ? 0 : from; i <= last; i++) {
    if (hay[i] != first) continue;
    for (var j = 1; j < needle.length; j++) {
      if (hay[i + j] != needle[j]) continue outer;
    }
    return i;
  }
  return -1;
}

/// Whether a delimiter at [at] of [len] bytes ends there: what follows is the end, a line
/// break, white space or "--" (not a longer boundary that only starts the same).
bool _delimEnds(Uint8List b, int at) {
  if (at >= b.length) return true;
  final c = b[at];
  return c == 0x0d || c == 0x0a || c == 0x20 || c == 0x09 || c == 0x2d;
}

int _lineEnd(Uint8List b, int from) {
  for (var i = from; i < b.length; i++) {
    if (b[i] == 0x0a) return i;
  }
  return b.length;
}

/// The boundary of a body whose Content-Type has none (or one the body never uses): its first
/// line that starts with "--".
String? _boundaryFromBody(Uint8List b) {
  for (var i = 0; i < b.length;) {
    final eol = _lineEnd(b, i);
    var end = eol;
    if (end > i && b[end - 1] == 0x0d) end--;
    if (end - i > 2 && b[i] == 0x2d && b[i + 1] == 0x2d) {
      var s = latin1.decode(b.sublist(i + 2, end));
      if (s.endsWith('--')) s = s.substring(0, s.length - 2);
      return s.trimRight().isEmpty ? null : s.trimRight();
    }
    i = eol + 1;
  }
  return null;
}

/// The parts of a multipart body, read on the bytes so binary parts stay as they were sent.
/// [contentType] is the body's Content-Type as sent (the boundary is case-sensitive); without
/// a boundary there, or with one the body never uses, the first "--" line gives it. Line
/// breaks may be "\r\n" or "\n"; a body cut short (no closing "--", or the last part cut)
/// gives the parts it has. Null when no part is found.
List<MultipartPart>? parseMultipart(Uint8List bytes, String contentType) => _parseMultipart(bytes, contentType)?.$1;

/// [parseMultipart] and whether the body ends with the closing "--boundary--".
(List<MultipartPart>, bool)? _parseMultipart(Uint8List bytes, String contentType) {
  var boundary = boundaryOf(contentType);
  List<int> delimOf(String b) => [0x2d, 0x2d, ...utf8.encode(b)];
  int firstDelim(List<int> d) {
    for (var at = _indexOf(bytes, d, 0); at >= 0; at = _indexOf(bytes, d, at + 1)) {
      if ((at == 0 || bytes[at - 1] == 0x0a) && _delimEnds(bytes, at + d.length)) return at;
    }
    return -1;
  }

  var delim = boundary == null || boundary.isEmpty ? null : delimOf(boundary);
  var at = delim == null ? -1 : firstDelim(delim);
  if (at < 0) {
    boundary = _boundaryFromBody(bytes);
    if (boundary == null) return null;
    delim = delimOf(boundary);
    at = firstDelim(delim);
    if (at < 0) return null;
  }
  final next = [0x0a, ...delim!];
  final parts = <MultipartPart>[];
  var closed = false;
  while (at >= 0) {
    var p = at + delim.length;
    // "--boundary--" closes the body.
    if (p + 1 < bytes.length && bytes[p] == 0x2d && bytes[p + 1] == 0x2d) {
      closed = true;
      break;
    }
    p = _lineEnd(bytes, p) + 1;
    if (p > bytes.length) break;
    // The part's headers, up to an empty line.
    final headers = <(String, String)>[];
    var bodyStart = bytes.length;
    while (p < bytes.length) {
      final eol = _lineEnd(bytes, p);
      var end = eol;
      if (end > p && bytes[end - 1] == 0x0d) end--;
      if (end == p) {
        bodyStart = eol + 1 > bytes.length ? bytes.length : eol + 1;
        break;
      }
      final line = utf8.decode(bytes.sublist(p, end), allowMalformed: true);
      final colon = line.indexOf(':');
      if (colon > 0) headers.add((line.substring(0, colon).trim(), line.substring(colon + 1).trim()));
      p = eol + 1;
    }
    // The body runs to the line break before the next delimiter, or to the end.
    var nextAt = -1;
    for (var i = _indexOf(bytes, next, bodyStart - 1); i >= 0; i = _indexOf(bytes, next, i + 1)) {
      if (i + 1 >= bodyStart && _delimEnds(bytes, i + next.length)) {
        nextAt = i;
        break;
      }
    }
    var bodyEnd = nextAt < 0 ? bytes.length : nextAt;
    if (nextAt >= 0 && bodyEnd > bodyStart && bytes[bodyEnd - 1] == 0x0d) bodyEnd--;
    if (bodyEnd < bodyStart) bodyEnd = bodyStart;
    if (headers.isNotEmpty || bodyEnd > bodyStart) {
      parts.add(MultipartPart(
        headers: headers,
        body: Uint8List.sublistView(bytes, bodyStart, bodyEnd),
        partial: nextAt < 0,
      ));
    }
    at = nextAt < 0 ? -1 : nextAt + 1;
  }
  return parts.isEmpty ? null : (parts, closed);
}

/// A parameter of a header value like Content-Disposition: `name="a b"` or `name=a`; quoted
/// values may escape with a backslash, unless [raw] (multipart parts, where a backslash is part
/// of the value).
String? dispositionParam(String value, String key, {bool raw = false}) {
  final k = key.toLowerCase();
  var i = value.indexOf(';');
  while (i >= 0 && i < value.length) {
    i++;
    while (i < value.length && (value[i] == ' ' || value[i] == '\t')) {
      i++;
    }
    final eq = value.indexOf('=', i);
    if (eq < 0) return null;
    final name = value.substring(i, eq).trim().toLowerCase();
    var j = eq + 1;
    while (j < value.length && value[j] == ' ') {
      j++;
    }
    String v;
    if (j < value.length && value[j] == '"') {
      final out = StringBuffer();
      j++;
      while (j < value.length && value[j] != '"') {
        if (!raw && value[j] == '\\' && j + 1 < value.length) j++;
        out.write(value[j]);
        j++;
      }
      v = out.toString();
      i = value.indexOf(';', j);
    } else {
      final semi = value.indexOf(';', j);
      v = value.substring(j, semi < 0 ? value.length : semi).trim();
      i = semi;
    }
    if (name == k) return v;
    if (i < 0) break;
  }
  return null;
}

/// The file name of a Content-Disposition: `filename*=UTF-8''…` (RFC 5987) before `filename`.
/// [raw] as for [dispositionParam].
String? dispositionFilename(String value, {bool raw = false}) {
  final ext = dispositionParam(value, 'filename*', raw: raw);
  if (ext != null) {
    final q = ext.indexOf("''");
    final enc = q < 0 ? ext : ext.substring(q + 2);
    try {
      final s = Uri.decodeComponent(enc);
      if (s.trim().isNotEmpty) return s;
    } catch (_) {}
  }
  final plain = dispositionParam(value, 'filename', raw: raw);
  return plain == null || plain.trim().isEmpty ? null : plain;
}

/// File extensions by type, the first one for saving; the same table names the type of a file
/// for Downloads.
const _extensions = <String, List<String>>{
  'application/json': ['json'],
  'text/html': ['html', 'htm'],
  'application/xhtml+xml': ['xhtml'],
  'application/xml': ['xml'],
  'text/xml': ['xml'],
  'text/plain': ['txt'],
  'text/css': ['css'],
  'text/csv': ['csv'],
  'text/javascript': ['js', 'mjs'],
  'application/javascript': ['js'],
  'image/png': ['png'],
  'image/jpeg': ['jpg', 'jpeg'],
  'image/gif': ['gif'],
  'image/webp': ['webp'],
  'image/svg+xml': ['svg'],
  'image/avif': ['avif'],
  'image/heic': ['heic'],
  'image/bmp': ['bmp'],
  'image/x-icon': ['ico'],
  'image/vnd.microsoft.icon': ['ico'],
  'application/pdf': ['pdf'],
  'application/zip': ['zip'],
  'application/gzip': ['gz'],
  'application/vnd.android.package-archive': ['apk'],
  'video/mp4': ['mp4'],
  'video/webm': ['webm'],
  'audio/mpeg': ['mp3'],
  'audio/ogg': ['ogg'],
  'audio/wav': ['wav'],
  'audio/aac': ['aac'],
  'font/woff2': ['woff2'],
  'font/woff': ['woff'],
  'font/ttf': ['ttf'],
  'font/otf': ['otf'],
  'application/wasm': ['wasm'],
  'application/octet-stream': ['bin'],
};

const _aliases = {
  'application/x-javascript': 'application/javascript',
  'application/x-zip-compressed': 'application/zip',
  'application/x-gzip': 'application/gzip',
  'image/jpg': 'image/jpeg',
  'audio/mp3': 'audio/mpeg',
  'audio/x-wav': 'audio/wav',
};

/// The extension a body of [contentType] is saved with: json for any JSON (`+json` too), xml
/// for XML, txt for other text and form bodies, bin when the type says nothing known.
String extensionFor(String? contentType) {
  var base = (contentType ?? '').split(';').first.trim().toLowerCase();
  base = _aliases[base] ?? base;
  final known = _extensions[base];
  if (known != null) return known.first;
  if (base.endsWith('+json') || base.contains('json')) return 'json';
  if (base.endsWith('+xml')) return 'xml';
  if (base.startsWith('text/') || base.startsWith('multipart/') || base == 'application/x-www-form-urlencoded') return 'txt';
  return 'bin';
}

/// The type Downloads files [name] under, by its extension; octet-stream when unknown.
String mimeForName(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0) return 'application/octet-stream';
  final ext = name.substring(dot + 1).toLowerCase();
  for (final e in _extensions.entries) {
    if (e.value.contains(ext)) return e.key;
  }
  return 'application/octet-stream';
}

bool _knownExtension(String ext) => _extensions.values.any((l) => l.contains(ext.toLowerCase()));

/// Characters a file name must not have: those Android refuses, control characters, and the
/// invisible ones (zero width, bidirectional controls) that can hide the real extension.
final _unsafe = RegExp('[\\\\/:*?"<>|\u0000-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e\u2066-\u2069]');

/// [name] made safe for a file: no path, no characters Android refuses, not too long (the
/// extension kept).
String _safe(String name) {
  var s = name.split(RegExp(r'[\\/]')).last.replaceAll(_unsafe, '_').trim();
  while (s.startsWith('.')) {
    s = s.substring(1);
  }
  s = s.trim();
  if (s.length > 120) {
    final dot = s.lastIndexOf('.');
    final ext = dot > 0 && s.length - dot <= 10 ? s.substring(dot) : '';
    s = s.substring(0, 120 - ext.length) + ext;
  }
  return s;
}

/// The last segment of the path of [url], decoded; null when the path ends in "/".
String? _lastSegment(String? url) {
  if (url == null || url.isEmpty) return null;
  String raw;
  try {
    raw = Uri.parse(url).path.split('/').last;
  } catch (_) {
    return null;
  }
  if (raw.isEmpty) return null;
  // Percent-encoding that is not UTF-8 (caf%E9) stays as it was sent.
  try {
    return Uri.decodeComponent(raw);
  } catch (_) {
    return raw;
  }
}

/// [name] with the extension of [contentType] when it has none; one it has stays.
String _withExtension(String name, String? contentType) =>
    name.lastIndexOf('.') > 0 ? name : '$name.${extensionFor(contentType)}';

/// The name a body is saved under: the file name it was sent with ([disposition], a
/// Content-Disposition), else the last segment of [url], else [fallback]. A sent name gets the
/// extension of [contentType] only when it has none; a name from the URL or the fallback gets
/// it unless it has a known one.
String bodyFileName({String? disposition, String? url, required String fallback, String? contentType}) {
  final sent = disposition == null ? null : dispositionFilename(disposition);
  if (sent != null) {
    final s = _safe(sent);
    if (s.isNotEmpty) return _withExtension(s, contentType);
  }
  var name = '';
  final seg = _lastSegment(url);
  if (seg != null) name = _safe(seg);
  if (name.isEmpty) name = _safe(fallback);
  if (name.isEmpty) name = 'body';
  final dot = name.lastIndexOf('.');
  if (dot > 0 && _knownExtension(name.substring(dot + 1))) return name;
  return '$name.${extensionFor(contentType)}';
}

/// The name a part of a multipart body is saved under: its file name (the extension of its
/// type added when it has none), else its field name with the extension of its type, else
/// "part-[index]".
String partFileName(MultipartPart part, int index) {
  final file = part.filename;
  if (file != null) {
    final s = _safe(file);
    if (s.isNotEmpty) return _withExtension(s, part.contentType ?? 'application/octet-stream');
  }
  return bodyFileName(fallback: part.name ?? 'part-${index + 1}', contentType: part.contentType ?? 'text/plain');
}

/// One field of a multipart/form-data body the composer builds: text ([value], its line breaks
/// sent as "\r\n" when [crlf]) or a file ([bytes], sent as they are, with [filename] when it
/// has one). [contentType] is the part's own Content-Type: a text field has none unless it came
/// with one; a file without one goes as application/octet-stream.
class MultipartField {
  const MultipartField.text(this.name, this.value, {this.contentType, this.crlf = false})
      : isFile = false,
        filename = null,
        bytes = null;

  const MultipartField.file(this.name, {this.filename, this.contentType, this.bytes})
      : isFile = true,
        value = '',
        crlf = false;

  final String name;
  final bool isFile;
  final String value;
  final bool crlf;
  final String? filename;
  final String? contentType;

  /// The file's bytes; null when no file is chosen (sent as an empty file, as browsers do).
  final Uint8List? bytes;

  /// The bytes of the part's body.
  Uint8List get body => isFile ? (bytes ?? Uint8List(0)) : composeBodyBytes(text: value, crlf: crlf);
}

/// Whether two fields would be sent alike: same name, kind, text or bytes, file name and type.
bool sameMultipartField(MultipartField a, MultipartField b) {
  if (a.name != b.name || a.isFile != b.isFile || a.filename != b.filename || a.contentType != b.contentType) {
    return false;
  }
  if (!a.isFile) return a.value == b.value && a.crlf == b.crlf;
  final x = a.bytes, y = b.bytes;
  if (x == null || y == null) return x == null && y == null;
  if (x.length != y.length) return false;
  for (var i = 0; i < x.length; i++) {
    if (x[i] != y[i]) return false;
  }
  return true;
}

/// A name or file name inside the quotes of Content-Disposition, escaped as browsers do (HTML
/// form submission): '"' as %22, CR as %0D, LF as %0A. Nothing in it can end the quotes or the
/// header line then.
String quoteDispositionValue(String s) =>
    s.replaceAll('"', '%22').replaceAll('\r', '%0D').replaceAll('\n', '%0A');

/// A part's Content-Type with nothing that could end its header line.
String _headerValue(String s) => s.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

const _boundaryChars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';

/// A new random boundary: 32 letters and digits after a fixed start, as browsers make them.
String randomBoundary([Random? random]) {
  final r = random ?? Random.secure();
  return '----HttpSapsanBoundary${List.generate(32, (_) => _boundaryChars[r.nextInt(_boundaryChars.length)]).join()}';
}

/// The Content-Type header of a multipart/form-data body with [boundary].
String multipartContentType(String boundary) => 'multipart/form-data; boundary=$boundary';

/// Whether [boundary] occurs in none of the fields' bytes, so it can delimit them.
bool boundaryFits(List<MultipartField> fields, String boundary) {
  final needle = utf8.encode('--$boundary');
  return fields.every((f) => _indexOf(f.body, needle, 0) < 0);
}

/// A multipart/form-data body of [fields] delimited by [boundary], with "\r\n" line breaks:
/// each part has Content-Disposition with its name (and filename for a file) and, when it has
/// one, its Content-Type; then its bytes as they are.
Uint8List buildMultipart(List<MultipartField> fields, String boundary) {
  final out = BytesBuilder(copy: false);
  void line(String s) => out.add(utf8.encode('$s\r\n'));
  for (final f in fields) {
    line('--$boundary');
    var disposition = 'form-data; name="${quoteDispositionValue(f.name)}"';
    // A binary part that came without a file name stays without one; an empty file field has
    // filename="" as from a browser.
    if (f.isFile && (f.filename != null || f.bytes == null)) {
      disposition += '; filename="${quoteDispositionValue(f.filename ?? '')}"';
    }
    line('Content-Disposition: $disposition');
    final type = f.contentType == null ? null : _headerValue(f.contentType!);
    if (type != null && type.isNotEmpty) {
      line('Content-Type: $type');
    } else if (f.isFile) {
      line('Content-Type: application/octet-stream');
    }
    line('');
    out.add(f.body);
    line('');
  }
  line('--$boundary--');
  return out.takeBytes();
}

/// The fields of a multipart/form-data body, for the composer's form: a part with a file name is
/// a file field with its bytes; one without is a text field when its bytes are text
/// ([editableBody]) and a file field without a name otherwise. Null when the body cannot be
/// read as a form: no part, a part that is not form-data or has no name, or a body cut short
/// (its last part may lack bytes, or the parts after it are gone: no closing "--boundary--").
List<MultipartField>? multipartFields(Uint8List bytes, String contentType) {
  if (!contentType.trimLeft().toLowerCase().startsWith('multipart/form-data')) return null;
  final parsed = _parseMultipart(bytes, contentType);
  if (parsed == null || !parsed.$2) return null;
  final parts = parsed.$1;
  final fields = <MultipartField>[];
  for (final p in parts) {
    if (p.partial) return null;
    final d = p.header('content-disposition');
    if (d == null || !d.trimLeft().toLowerCase().startsWith('form-data')) return null;
    final name = p.name;
    if (name == null) return null;
    final filename = p.filename ?? dispositionParam(d, 'filename', raw: true);
    final body = Uint8List.fromList(p.body);
    if (filename != null) {
      fields.add(MultipartField.file(name, filename: filename, contentType: p.contentType, bytes: body));
      continue;
    }
    final text = editableBody(body);
    fields.add(text == null
        ? MultipartField.file(name, contentType: p.contentType, bytes: body)
        : MultipartField.text(name, text.text, contentType: p.contentType, crlf: text.crlf));
  }
  return fields;
}
