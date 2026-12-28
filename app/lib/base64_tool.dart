import 'dart:convert';
import 'dart:typed_data';

import 'json_text.dart';

/// Decoding and recognising base64, for the base64 window and the marks on values.
///
/// Both the standard alphabet (`+/`) and the URL-safe one (`-_`) are read, with or without the
/// `=` padding. Encoding keeps to the variant the user picked.

/// The characters a base64 value may hold, with optional padding.
final _base64Chars = RegExp(r'^[A-Za-z0-9+/_-]+={0,2}$');

/// Decodes [s] from base64, reading either alphabet and adding the padding if it is missing.
/// Returns the bytes, or null when it is not valid base64.
Uint8List? tryDecodeBase64(String s) {
  s = s.trim();
  if (s.isEmpty || !_base64Chars.hasMatch(s)) return null;
  var t = s.replaceAll('-', '+').replaceAll('_', '/').replaceAll('=', '');
  final pad = (4 - t.length % 4) % 4;
  if (pad == 3) return null; // A length that leaves one char over is never valid base64.
  t = '$t${'=' * pad}';
  try {
    return base64.decode(t);
  } catch (_) {
    return null;
  }
}

/// The bytes as UTF-8 text, or null when they are not valid UTF-8.
String? bytesAsUtf8(Uint8List bytes) {
  try {
    return const Utf8Decoder(allowMalformed: false).convert(bytes);
  } catch (_) {
    return null;
  }
}

/// Most of the characters are printable (not control bytes): what tells readable text from a
/// blob that only happens to be valid UTF-8.
bool mostlyPrintable(String s) {
  if (s.isEmpty) return false;
  var bad = 0;
  for (final r in s.runes) {
    // Allow tab, newline and carriage return; count the other control characters.
    if (r < 0x20 && r != 0x09 && r != 0x0A && r != 0x0D) bad++;
    if (r == 0x7F) bad++;
  }
  return bad / s.runes.length < 0.1;
}

/// The bytes as a hex dump, two characters a byte, a space between: for a value that is not text.
String bytesAsHex(Uint8List bytes) {
  final out = StringBuffer();
  for (var i = 0; i < bytes.length; i++) {
    if (i > 0) out.write(' ');
    out.write(bytes[i].toRadixString(16).padLeft(2, '0'));
  }
  return out.toString();
}

/// Whether [value] is worth marking as base64: long enough, the right characters, and it decodes
/// to readable text. Short words that happen to pass as base64, and blobs that are not text, are
/// left unmarked, so the mark means "there is text in here".
bool looksLikeBase64(String value) {
  final s = value.trim();
  if (s.length < 16 || !_base64Chars.hasMatch(s)) return false;
  final bytes = tryDecodeBase64(s);
  if (bytes == null || bytes.length < 4) return false;
  final text = bytesAsUtf8(bytes);
  if (text == null || !mostlyPrintable(text)) return false;
  // Do not mark a value that is already plain readable text with no base64 signal.
  if (text.trim() == s) return false;
  return true;
}

/// Encodes [text] (as UTF-8) to base64, URL-safe when [urlSafe], and drops the `=` padding when
/// [padded] is false.
String encodeBase64(String text, {bool urlSafe = false, bool padded = true}) {
  final bytes = utf8.encode(text);
  var out = urlSafe ? base64Url.encode(bytes) : base64.encode(bytes);
  if (!padded) out = out.replaceAll('=', '');
  return out;
}

/// What a base64 value decoded to: [text] when it is readable, otherwise [hex]; [binary] says
/// which. Null [bytes] means the input was not valid base64.
class Decoded {
  const Decoded({required this.bytes, required this.text, required this.binary});
  final Uint8List? bytes;
  final String text;
  final bool binary;

  bool get valid => bytes != null;

  factory Decoded.of(String input) {
    final bytes = tryDecodeBase64(input);
    if (bytes == null) return const Decoded(bytes: null, text: '', binary: false);
    final utf = bytesAsUtf8(bytes);
    if (utf != null && mostlyPrintable(utf)) return Decoded(bytes: bytes, text: utf, binary: false);
    return Decoded(bytes: bytes, text: bytesAsHex(bytes), binary: true);
  }
}

/// Whether the JSON [node] holds any string value that looks like base64 (see [looksLikeBase64]):
/// what tells the body section to offer the tree, where each such value is marked. At most
/// [budget] values are read, so a huge body does not cost much.
bool jsonHasBase64(JsonNode node, {int budget = 2000}) {
  var left = budget;
  bool walk(JsonNode n) {
    if (left-- <= 0) return false;
    if (n.isString) return looksLikeBase64(n.string);
    if (n.isObject || n.isArray) {
      for (final child in n.shown.$1) {
        if (walk(child)) return true;
        if (left <= 0) break;
      }
    }
    return false;
  }

  return walk(node);
}
