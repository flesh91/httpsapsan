import 'dart:convert';
import 'dart:typed_data';

import 'body_file.dart';
import 'src/rust/api/model.dart';

/// Why a text is not read as a curl command.
enum CurlError { notCurl, noUrl, unclosedQuote }

class CurlException implements Exception {
  const CurlException(this.error);
  final CurlError error;
  @override
  String toString() => 'CurlException: ${error.name}';
}

/// A curl command as a request. [ignored]: options that change what curl does and that the
/// composer cannot do (a proxy, redirects, a client certificate, a file of cookies, unknown ones),
/// and [files]: the files the command sends, which are to be chosen again on the phone.
/// [typeGiven]: the command itself says which Content-Type goes, or that none does.
class CurlRequest {
  const CurlRequest(this.request, {this.ignored = const [], this.files = const [], this.typeGiven = false});
  final ComposeRequest request;
  final List<String> ignored;
  final List<String> files;
  final bool typeGiven;
}

final _curlStart = RegExp(r'^\s*(?:[$%>]\s+)?curl(?:\.exe)?(?=[\s^\\]|$)', caseSensitive: false);

/// Whether the text begins as a curl command (a copied shell prompt before it allowed).
bool looksLikeCurl(String text) => _curlStart.hasMatch(text);

/// Short options by the long name they stand for.
const _short = {
  'X': 'request', 'H': 'header', 'd': 'data', 'F': 'form', 'G': 'get', 'I': 'head', 'u': 'user', 'A': 'user-agent',
  'e': 'referer', 'b': 'cookie', 'T': 'upload-file', '0': 'http1.0', 'L': 'location', 'k': 'insecure', 'x': 'proxy',
  'E': 'cert', 'K': 'config', 'r': 'range', 'U': 'proxy-user', 'z': 'time-cond', 'n': 'netrc', //
  // With a value, of no matter here.
  'o': 'output', 'w': 'write-out', 'm': 'max-time', 'c': 'cookie-jar', 'D': 'dump-header', 'C': 'continue-at',
  'y': 'speed-time', 'Y': 'speed-limit', 'P': 'ftp-port', 'Q': 'quote', 't': 'telnet-option', 'h': 'help', //
  // Without a value, of no matter here.
  's': 'silent', 'S': 'show-error', 'v': 'verbose', 'i': 'include', 'f': 'fail', 'O': 'remote-name', 'J': 'remote-header-name',
  '#': 'progress-bar', 'N': 'no-buffer', 'g': 'globoff', 'q': 'disable', 'R': 'remote-time', 'Z': 'parallel', 'j': 'junk-session-cookies',
  'p': 'proxytunnel', 'a': 'append', 'l': 'list-only', 'B': 'use-ascii', 'M': 'manual', 'V': 'version',
  '1': 'tlsv1', '2': 'sslv2', '3': 'sslv3', '4': 'ipv4', '6': 'ipv6', ':': 'next',
};

/// Options with a value that the composer has.
const _known = {
  'request', 'header', 'data', 'data-ascii', 'data-raw', 'data-binary', 'data-urlencode', 'json', 'form', 'form-string',
  'user', 'oauth2-bearer', 'user-agent', 'referer', 'cookie', 'upload-file', 'url', 'url-query', 'range', //
};

/// Options with a value that only say how curl works or what it writes: left out without a word.
const _quietValue = {
  'output', 'output-dir', 'write-out', 'max-time', 'connect-timeout', 'cookie-jar', 'dump-header', 'continue-at', 'speed-time',
  'speed-limit', 'retry', 'retry-delay', 'retry-max-time', 'limit-rate', 'rate', 'stderr', 'trace', 'trace-ascii',
  'keepalive-time', 'max-redirs', 'max-filesize', 'expect100-timeout', 'parallel-max', 'happy-eyeballs-timeout-ms',
  'create-file-mode', 'trace-config', 'hsts', 'alt-svc', 'etag-save', 'libcurl', 'help', 'expand-output', //
};

const _quiet = {
  'silent', 'show-error', 'verbose', 'include', 'fail', 'fail-with-body', 'fail-early', 'remote-name', 'remote-name-all',
  'remote-header-name', 'progress-bar', 'no-progress-meter', 'no-buffer', 'disable', 'remote-time', 'parallel',
  'parallel-immediate', 'junk-session-cookies', 'use-ascii', 'compressed', 'http2', 'http2-prior-knowledge', 'http1.1',
  'http1.0', 'get', 'head', 'basic', 'path-as-is', 'create-dirs', 'styled-output', 'trace-time', 'trace-ids', 'tcp-nodelay',
  'tcp-fastopen', 'no-keepalive', 'keepalive', 'no-sessionid', 'no-alpn', 'no-clobber', 'clobber', 'retry-all-errors',
  'retry-connrefused', 'show-headers', 'no-silent', 'suppress-connect-headers', 'remove-on-error', 'skip-existing', //
};

/// Options without a value that matter and that the composer cannot do; any other is unknown.
const _loudFlags = {
  'location', 'location-trusted', 'insecure', 'netrc', 'netrc-optional', 'proxytunnel', 'proxy-insecure', 'proxy-basic',
  'proxy-digest', 'proxy-ntlm', 'proxy-negotiate', 'proxy-anyauth', 'proxy-http2', 'ipv4', 'ipv6', 'tlsv1', 'tlsv1.0',
  'tlsv1.1', 'tlsv1.2', 'tlsv1.3', 'sslv2', 'sslv3', 'http3', 'http3-only', 'post301', 'post302', 'post303', 'raw', 'tr-encoding',
  'cert-status', 'ssl-no-revoke', 'ssl-revoke-best-effort', 'ssl-allow-beast', 'ssl-auto-client-cert', 'ca-native', 'doh-insecure',
  'haproxy-protocol', 'mptcp', 'crlf', 'ignore-content-length', 'false-start', 'append', 'list-only', 'manual', 'version', //
};

/// Options with a value that matter and that the composer cannot do.
const _loudValue = {
  'proxy', 'proxy-user', 'proxy-header', 'preproxy', 'socks4', 'socks4a', 'socks5', 'socks5-hostname', 'noproxy', 'cert',
  'cert-type', 'key', 'key-type', 'pass', 'cacert', 'capath', 'crlfile', 'pinnedpubkey', 'ciphers', 'tls13-ciphers', 'curves',
  'tls-max', 'resolve', 'connect-to', 'interface', 'local-port', 'dns-servers', 'dns-interface', 'dns-ipv4-addr',
  'dns-ipv6-addr', 'doh-url', 'unix-socket', 'abstract-unix-socket', 'config', 'netrc-file', 'aws-sigv4', 'request-target',
  'time-cond', 'etag-compare', 'proto', 'proto-default', 'proto-redir', 'variable', 'engine', 'random-file', 'egd-file', 'ech',
  'proxy-pinnedpubkey', 'proxy-ciphers', 'proxy-tls13-ciphers', 'proxy-capath', 'proxy-crlfile', 'proxy-cert-type',
  'proxy-key-type', 'proxy-tlsuser', 'proxy-tlspassword', 'proxy-tlsauthtype', 'socks5-gssapi-service', 'ipfs-gateway',
  'ftp-account', 'ftp-alternative-to-user', 'ftp-method', 'ftp-ssl-ccc-mode', 'service-name', 'delegation', 'krb', 'login-options', 'mail-from', 'mail-rcpt', 'mail-auth', 'postquote', 'prequote', 'quote',
  'ftp-port', 'telnet-option', 'tftp-blksize', 'hostpubmd5', 'hostpubsha256', 'pubkey', 'proxy-cert', 'proxy-key', 'proxy-cacert',
  'proxy-pass', 'proxy1.0', 'proxy-service-name', 'tlsuser', 'tlspassword', 'tlsauthtype', 'haproxy-clientip', 'ip-tos',
  'vlan-priority', 'sasl-authzid', 'expand-url', 'expand-header', 'expand-data', //
};

/// The words of a shell command, up to its end: a pipe, a redirection, `;`, `&&` or a line break.
/// Quotes as in sh and bash, `$'…'` too; `$NAME` stays as it is written.
List<String> _words(String s) {
  final out = <String>[];
  final word = StringBuffer();
  var inWord = false;
  void end() {
    if (inWord) out.add(word.toString());
    word.clear();
    inWord = false;
  }

  bool blank(int i) => i >= s.length || s[i] == ' ' || s[i] == '\t' || s[i] == '\n' || s[i] == '\r';
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == '\\') {
      // A backslash at the end of a line joins it with the next one.
      if (i + 1 < s.length && s[i + 1] == '\n') {
        i += 2;
      } else if (s.startsWith('\r\n', i + 1)) {
        i += 3;
      } else {
        inWord = true;
        if (i + 1 < s.length) word.write(s[i + 1]);
        i += 2;
      }
    } else if (c == '`' && RegExp(r'[ \t]*\r?\n').matchAsPrefix(s, i + 1) != null) {
      // So a line goes on in PowerShell.
      i = s.indexOf('\n', i) + 1;
    } else if (c == "'") {
      final close = s.indexOf("'", i + 1);
      if (close < 0) throw const CurlException(CurlError.unclosedQuote);
      inWord = true;
      word.write(s.substring(i + 1, close));
      i = close + 1;
    } else if (c == r'$' && i + 1 < s.length && s[i + 1] == "'") {
      inWord = true;
      i = _ansiQuoted(s, i + 2, word);
    } else if (c == '"') {
      inWord = true;
      i++;
      while (true) {
        if (i >= s.length) throw const CurlException(CurlError.unclosedQuote);
        if (s[i] == '"') break;
        if (s[i] == '\\' && i + 1 < s.length && '"\\\$`\n'.contains(s[i + 1])) {
          if (s[i + 1] != '\n') word.write(s[i + 1]);
          i += 2;
        } else {
          word.write(s[i++]);
        }
      }
      i++;
    } else if (c == '\n') {
      end();
      if (out.isNotEmpty) break;
      i++;
    } else if (c == ' ' || c == '\t' || c == '\r') {
      end();
      i++;
    } else if (c == '|' || (c == ';' && blank(i + 1)) || (!inWord && (c == ';' || c == '&' || c == '>' || c == '<' || c == '#'))) {
      // An unquoted "&" inside a URL is left in it: the shell would cut the URL there, which
      // nobody means.
      break;
    } else if (!inWord && (c == '1' || c == '2') && i + 1 < s.length && s[i + 1] == '>') {
      break;
    } else {
      inWord = true;
      word.write(c);
      i++;
    }
  }
  end();
  return out;
}

/// The text of `$'…'` from [i] on, into [out]; returns the position after the closing quote.
int _ansiQuoted(String s, int i, StringBuffer out) {
  const plain = {'n': '\n', 'r': '\r', 't': '\t', 'a': '\x07', 'b': '\b', 'e': '\x1b', 'E': '\x1b', 'f': '\f', 'v': '\v'};
  // \x and octal escapes are bytes: several of them can make one character.
  final bytes = <int>[];
  void flush() {
    if (bytes.isEmpty) return;
    out.write(_textOf(bytes));
    bytes.clear();
  }

  int? digits(RegExp allowed, int from, int max, int radix) {
    var j = from;
    while (j < s.length && j - from < max && allowed.hasMatch(s[j])) {
      j++;
    }
    if (j == from) return null;
    i = j;
    return int.parse(s.substring(from, j), radix: radix);
  }

  final hex = RegExp('[0-9a-fA-F]'), octal = RegExp('[0-7]');
  while (i < s.length) {
    final c = s[i];
    if (c == "'") {
      flush();
      return i + 1;
    }
    if (c != '\\' || i + 1 >= s.length) {
      flush();
      out.write(c);
      i++;
      continue;
    }
    final e = s[i + 1];
    if (e == 'x') {
      final v = digits(hex, i + 2, 2, 16);
      if (v != null) {
        bytes.add(v);
        continue;
      }
    } else if (octal.hasMatch(e)) {
      bytes.add(digits(octal, i + 1, 3, 8)! & 0xff);
      continue;
    } else if (e == 'u' || e == 'U') {
      final v = digits(hex, i + 2, e == 'u' ? 4 : 8, 16);
      if (v != null && v <= 0x10ffff) {
        flush();
        // A pair of \u halves makes one character: written as they come, they join.
        out.writeCharCode(v);
        continue;
      }
    }
    flush();
    out.write(plain[e] ?? (r"""\'"?""".contains(e) ? e : '\\$e'));
    i += 2;
  }
  throw const CurlException(CurlError.unclosedQuote);
}

/// Whether the command is written for the Windows command line ("Copy as cURL (cmd)"): a caret
/// before the quote a word begins with, or at the end of a line, outside the quotes of a shell.
bool _isCmd(String s) {
  var start = true;
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == '^' && ((start && i + 1 < s.length && s[i + 1] == '"') || RegExp(r'[ \t]*\r?\n').matchAsPrefix(s, i + 1) != null)) {
      return true;
    }
    start = c == ' ' || c == '\t' || c == '\n';
    if (c == '\\') {
      i++;
    } else if (c == "'") {
      final ansi = i > 0 && s[i - 1] == r'$';
      for (i++; i < s.length && s[i] != "'"; i++) {
        if (ansi && s[i] == '\\') i++;
      }
    } else if (c == '"') {
      for (i++; i < s.length && s[i] != '"'; i++) {
        if (s[i] == '\\') i++;
      }
    }
  }
  return false;
}

/// The command without the carets of cmd: one takes the character after it as it is, and at the
/// end of a line joins it with the next one. In quotes without a caret of their own it is a
/// character like any other.
String _uncaret(String s) {
  final out = StringBuffer();
  var quoted = false;
  s = s.replaceAll('\r\n', '\n');
  for (var i = 0; i < s.length; i++) {
    if (s[i] == '"') quoted = !quoted;
    if (s[i] != '^' || quoted) {
      out.write(s[i]);
      continue;
    }
    if (++i < s.length && s[i] == '\n') i++;
    if (i < s.length) out.write(s[i]);
  }
  return out.toString();
}

/// The words of a command for Windows: only double quotes, a quote in them doubled or after a
/// backslash; browsers double the backslashes too.
List<String> _cmdWords(String s) {
  final out = <String>[];
  final word = StringBuffer();
  var inWord = false, quoted = false;
  void end() {
    if (inWord) out.add(word.toString());
    word.clear();
    inWord = false;
  }

  for (var i = 0; i < s.length; i++) {
    final c = s[i], next = i + 1 < s.length ? s[i + 1] : '';
    if (c == '\\' && (next == '"' || (quoted && next == '\\'))) {
      inWord = true;
      word.write(next);
      i++;
    } else if (c == '"') {
      inWord = true;
      if (quoted && next == '"') {
        word.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (!quoted && c == '\n') {
      end();
      if (out.isNotEmpty) return out;
    } else if (!quoted && (c == ' ' || c == '\t' || c == '\r')) {
      end();
    } else if (!quoted && (c == '|' || (!inWord && (c == '&' || c == '>' || c == '<')))) {
      break;
    } else {
      inWord = true;
      word.write(c);
    }
  }
  if (quoted) throw const CurlException(CurlError.unclosedQuote);
  end();
  return out;
}

/// Bytes of `$'\xNN'` as text. One that is not UTF-8 is kept as the lone surrogate U+DC00 + byte,
/// which no text holds, so that a body goes out with the very bytes ([_bytesOf]).
String _textOf(List<int> bytes) {
  final out = StringBuffer();
  for (var i = 0; i < bytes.length;) {
    final b = bytes[i];
    final n = b < 0x80 ? 1 : (b >= 0xf0 ? 4 : (b >= 0xe0 ? 3 : 2));
    try {
      out.write(utf8.decode(bytes.sublist(i, i + n)));
      i += n;
    } catch (_) {
      out.writeCharCode(0xdc00 + b);
      i++;
    }
  }
  return out.toString();
}

bool _isRaw(int rune) => rune >= 0xdc80 && rune <= 0xdcff;

Uint8List _bytesOf(String s) {
  if (!s.runes.any(_isRaw)) return Uint8List.fromList(utf8.encode(s));
  final out = BytesBuilder(copy: false);
  final text = StringBuffer();
  void flush() {
    out.add(utf8.encode(text.toString()));
    text.clear();
  }

  for (final r in s.runes) {
    if (_isRaw(r)) {
      flush();
      out.addByte(r - 0xdc00);
    } else {
      text.writeCharCode(r);
    }
  }
  flush();
  return out.takeBytes();
}

/// The same where only text can go (an address, a header): such a byte as its Latin-1 letter.
String _plain(String s) => s.runes.any(_isRaw) ? String.fromCharCodes([for (final r in s.runes) _isRaw(r) ? r - 0xdc00 : r]) : s;

/// Percent-encodes what a URL cannot hold (spaces, quotes, letters outside ASCII), all else as it
/// is, and leaves out the fragment, which is never sent. A host outside ASCII goes as punycode.
String tidyUrl(String url) {
  final s = url.trim().split('#').first;
  final from = _scheme.firstMatch(s)?.end ?? 0;
  final slash = s.indexOf(RegExp('[/?]'), from);
  final host = asciiHost(s.substring(from, slash < 0 ? s.length : slash));
  if (slash < 0) return '${s.substring(0, from)}$host';
  final out = StringBuffer('${s.substring(0, from)}$host');
  for (final r in s.substring(slash).runes) {
    if (r <= 0x20 || r >= 0x7f || r == 0x22 || r == 0x3c || r == 0x3e) {
      for (final b in utf8.encode(String.fromCharCode(r))) {
        out.write('%${b.toRadixString(16).toUpperCase().padLeft(2, '0')}');
      }
    } else {
      out.writeCharCode(r);
    }
  }
  return out.toString();
}

/// "{{name}}" of a collection's request.
final urlVariable = RegExp(r'\{\{[^{}]*\}\}');

/// [tidyUrl] for an address with variables, which stay as they are.
String tidyTemplate(String url) {
  final names = [for (final m in urlVariable.allMatches(url)) m[0]!];
  if (names.isEmpty) return tidyUrl(url);
  // Letters any part of an address may have stand in for them meanwhile.
  var mark = 'variable';
  while (url.toLowerCase().contains(mark)) {
    mark += 'x';
  }
  var n = 0;
  final tidy = tidyUrl(url.replaceAllMapped(urlVariable, (_) => '$mark${n++}z'));
  return tidy.replaceAllMapped(RegExp('$mark(\\d+)z'), (m) => names[int.parse(m[1]!)]);
}

final _scheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://');

/// Whether the address begins with a scheme; one further on is of an address in the query.
bool hasScheme(String url) => _scheme.hasMatch(url.trimLeft());

/// The name and password of an address ("https://name:password@host"), which go in a header, and
/// the address without them.
({String url, String? login}) splitLogin(String url) {
  final m = RegExp(r'^\s*([a-zA-Z][a-zA-Z0-9+.-]*://)([^/?#]*)@').firstMatch(url);
  if (m == null) return (url: url, login: null);
  var login = m[2]!;
  try {
    login = Uri.decodeComponent(login);
  } catch (_) {}
  return (url: '${m[1]}${url.substring(m.end)}', login: login);
}

/// `Authorization: Basic` for "name:password".
String basicAuth(String login) => 'Basic ${base64.encode(utf8.encode(login.contains(':') ? login : '$login:'))}';

/// A host with every label outside ASCII in punycode ("bücher.example": "xn--bcher-kva.example").
String asciiHost(String host) => host.runes.every((r) => r < 0x80)
    ? host
    : host.replaceAll(RegExp('[\u3002\uff0e\uff61]'), '.').split('.').map((l) => l.runes.every((r) => r < 0x80) ? l : 'xn--${_punycode(l.toLowerCase())}').join('.');

/// RFC 3492.
String _punycode(String label) {
  final runes = label.runes.toList();
  final out = StringBuffer()..writeAll([for (final r in runes) if (r < 0x80) String.fromCharCode(r)]);
  final basic = out.length;
  if (basic > 0) out.write('-');
  String digit(int d) => String.fromCharCode(d < 26 ? 0x61 + d : 0x30 + d - 26);
  var n = 0x80, delta = 0, bias = 72, done = basic;
  while (done < runes.length) {
    final next = runes.where((r) => r >= n).reduce((a, b) => a < b ? a : b);
    delta += (next - n) * (done + 1);
    n = next;
    for (final r in runes) {
      if (r < n) delta++;
      if (r != n) continue;
      var q = delta;
      for (var k = 36;; k += 36) {
        final t = k <= bias ? 1 : (k >= bias + 26 ? 26 : k - bias);
        if (q < t) break;
        out.write(digit(t + (q - t) % (36 - t)));
        q = (q - t) ~/ (36 - t);
      }
      out.write(digit(q));
      delta = done == basic ? delta ~/ 700 : delta ~/ 2;
      delta += delta ~/ (done + 1);
      var k = 0;
      while (delta > 455) {
        delta ~/= 35;
        k += 36;
      }
      bias = k + 36 * delta ~/ (delta + 38);
      delta = 0;
      done++;
    }
    delta++;
    n++;
  }
  return out.toString();
}

/// [url] with more query after its own.
String withQuery(String url, String query) {
  if (query.isEmpty) return url;
  final base = url.split('#').first;
  if (!base.contains('?')) return '$base?$query';
  return base.endsWith('?') || base.endsWith('&') ? '$base$query' : '$base&$query';
}

/// `--data-urlencode`: "text", "=text", "name=text"; null for a file.
String? _urlencoded(String v) {
  var cut = v.indexOf('=');
  if (cut < 0) cut = v.indexOf('@');
  if (cut >= 0 && v[cut] == '@') return null;
  final name = cut <= 0 ? '' : '${v.substring(0, cut)}=';
  // A space as "+", as curl writes it.
  return '$name${_percent(cut < 0 ? v : v.substring(cut + 1)).replaceAll('%20', '+')}';
}

String _percent(String s) => Uri.encodeComponent(s).replaceAllMapped(RegExp(r"[!'()*]"), (m) => '%${m[0]!.codeUnitAt(0).toRadixString(16).toUpperCase()}');

/// A field of `-F name=content;type=…;filename=…`.
MultipartField? _formField(String v, bool literal, List<String> files, void Function(String) ignore) {
  final eq = v.indexOf('=');
  if (eq < 0) return null;
  final name = v.substring(0, eq);
  var rest = v.substring(eq + 1);
  MultipartField text(String value, [String? type]) => value.runes.any(_isRaw)
      ? MultipartField.file(name, contentType: type, bytes: _bytesOf(value))
      : MultipartField.text(name, value, contentType: type, crlf: value.contains('\r\n') && !RegExp(r'(^|[^\r])\n').hasMatch(value));
  if (literal) return text(rest);
  final kind = rest.startsWith('@') || rest.startsWith('<') ? rest[0] : '';
  rest = rest.substring(kind.length);
  String content;
  var options = '';
  if (rest.startsWith('"')) {
    var close = 1;
    while (close < rest.length && rest[close] != '"') {
      close += rest[close] == '\\' ? 2 : 1;
    }
    if (close < rest.length) {
      content = rest.substring(1, close).replaceAllMapped(RegExp(r'\\(["\\])'), (e) => e[1]!);
      options = rest.substring(close + 1);
    } else {
      content = rest;
    }
  } else {
    final cut = rest.indexOf(RegExp(r';\s*(type|filename|headers|encoder)='));
    content = cut < 0 ? rest : rest.substring(0, cut);
    if (cut >= 0) options = rest.substring(cut);
  }
  String? option(String key) {
    final m = RegExp(';\\s*$key=("(?:[^"\\\\]|\\\\.)*"|.*?(?=;\\s*(?:type|filename|headers|encoder)=|\$))').firstMatch(options)?[1]?.trim();
    if (m == null || !m.startsWith('"') || m.length < 2) return m;
    return m.substring(1, m.length - 1).replaceAllMapped(RegExp(r'\\(["\\])'), (e) => e[1]!);
  }

  if (kind == '@') {
    files.add(content);
    if (option('filename') case final n?) ignore(';filename=$n');
    return MultipartField.file(name, contentType: option('type'));
  }
  if (kind == '<') ignore('-F $name=<$content');
  return text(kind == '<' ? '' : content, option('type'));
}

/// The first request of a curl command, as Chrome, Firefox, Postman, documentation and this app
/// write it. Throws a [CurlException].
CurlRequest parseCurl(String text) {
  final start = _curlStart.firstMatch(text);
  if (start == null) throw const CurlException(CurlError.notCurl);
  final rest = text.substring(start.end);
  final args = _isCmd(rest) ? _cmdWords(_uncaret(rest)) : _words(rest);

  final ignored = <String>[], files = <String>[];
  final headers = <Header>[];
  // Headers curl was told not to send ("Name:"): not added here either.
  final removed = <String>{};
  final data = <String>[], dataFiles = <String>[], cookies = <String>[], fields = <MultipartField>[], query = <String>[];
  final addresses = <String>[], uploads = <String>[];
  String? url, method, user, bearer, agent, referer, range;
  var hasData = false, json = false, get = false, head = false, upload = false, http1 = false, compressed = false;
  // Not to be sent as Basic: curl signs with it, or answers the server's question.
  var otherAuth = false, globOff = false, unknown = false;

  void ignore(String option) {
    if (!ignored.contains(option)) ignored.add(option);
  }

  void addHeader(String v) {
    if (v.startsWith('@')) {
      ignore('-H $v');
      return;
    }
    final colon = v.indexOf(':', v.startsWith(':') ? 1 : 0);
    if (colon < 0) {
      // "Name;" is a header without a value.
      if (v.trimRight().endsWith(';')) headers.add(Header(name: v.trimRight().replaceFirst(RegExp(r';$'), '').trim(), value: ''));
      return;
    }
    final name = v.substring(0, colon).trim(), value = v.substring(colon + 1).trim();
    if (name.isEmpty || name.startsWith(':')) return;
    if (value.isEmpty) {
      removed.add(name.toLowerCase());
    } else if (name.toLowerCase() != 'content-length') {
      headers.add(Header(name: name, value: value));
    }
  }

  void addData(String v, {bool file = true}) {
    hasData = true;
    if (file && v.startsWith('@')) {
      dataFiles.add(v.substring(1));
    } else {
      data.add(v);
    }
  }

  void take(String option, String v) {
    switch (option) {
      case 'request':
        method = v.trim().toUpperCase();
      case 'header':
        addHeader(v);
      case 'data' || 'data-ascii' || 'data-binary':
        addData(v);
      case 'data-raw':
        addData(v, file: false);
      case 'data-urlencode':
        hasData = true;
        final e = _urlencoded(v);
        e == null ? ignore('--data-urlencode $v') : data.add(e);
      case 'json':
        json = true;
        addData(v);
      case 'form' || 'form-string':
        final f = _formField(v, option == 'form-string', files, ignore);
        if (f != null) fields.add(f);
      case 'user':
        user = v;
      case 'oauth2-bearer':
        bearer = v;
      case 'user-agent':
        agent = v;
      case 'referer':
        // ";auto" is about redirects.
        referer = v.replaceFirst(RegExp(r';auto$'), '');
      case 'cookie':
        // Without "=" it is a file of cookies.
        v.contains('=') ? cookies.add(v.trim()) : ignore('-b $v');
      case 'upload-file':
        upload = true;
        uploads.add(v);
        files.add(v);
      case 'url':
        url ??= v;
      case 'url-query':
        final e = v.startsWith('+') ? v.substring(1) : _urlencoded(v);
        e == null ? ignore('--url-query $v') : query.add(e);
      case 'range':
        range = v;
    }
  }

  void flag(String option, String written) {
    switch (option) {
      case 'get':
        get = true;
      case 'head':
        head = true;
      case 'http1.1' || 'http1.0':
        http1 = true;
      case 'http2' || 'http2-prior-knowledge':
        http1 = false;
      case 'compressed':
        compressed = true;
      case 'globoff':
        globOff = true;
      case 'digest' || 'ntlm' || 'ntlm-wb' || 'negotiate' || 'anyauth':
        otherAuth = true;
        ignore(written);
      default:
        if (_quiet.contains(option)) return;
        if (!_loudFlags.contains(option)) unknown = true;
        ignore(written);
    }
  }

  bool valued(String o) => _known.contains(o) || _quietValue.contains(o) || _loudValue.contains(o);
  void withValue(String option, String written, String value) {
    if (_known.contains(option)) {
      take(option, value);
    } else if (_loudValue.contains(option)) {
      if (option == 'aws-sigv4') otherAuth = true;
      ignore(written);
    }
  }

  var onlyArgs = false;
  var i = 0;
  scan:
  while (i < args.length) {
    final a = args[i++];
    if (onlyArgs || !a.startsWith('-') || a == '-') {
      addresses.add(a);
    } else if (a == '--') {
      onlyArgs = true;
    } else if (a.startsWith('--')) {
      var name = a.substring(2);
      final eq = name.indexOf('=');
      String? value;
      if (eq > 0 && valued(name.substring(0, eq))) {
        value = name.substring(eq + 1);
        name = name.substring(0, eq);
      }
      if (name == 'next') break scan;
      if (!valued(name)) {
        flag(name, a);
      } else if (value != null || i < args.length) {
        withValue(name, '--$name', value ?? args[i++]);
      }
    } else {
      // Several short options in one word: the first with a value takes the rest of it.
      for (var k = 1; k < a.length; k++) {
        final name = _short[a[k]];
        if (name == 'next') break scan;
        if (name == null || !valued(name)) {
          flag(name ?? '', '-${a[k]}');
          continue;
        }
        if (k + 1 < a.length) {
          withValue(name, '-${a[k]}', a.substring(k + 1));
        } else if (i < args.length) {
          withValue(name, '-${a[k]}', args[i++]);
        }
        break;
      }
    }
  }

  // After an option that is not known the first word may be its value.
  url ??= (unknown ? addresses.where(hasScheme).firstOrNull : null) ?? addresses.firstOrNull;
  var address = _plain(url ?? '').trim();
  // Browsers write a backslash before the brackets curl would take for its patterns.
  if (!globOff) address = address.replaceAllMapped(RegExp(r'\\([\[\]{}])'), (m) => m[1]!);
  if (address.isEmpty) throw const CurlException(CurlError.noUrl);
  // curl's own guess.
  if (!hasScheme(address)) address = 'http://$address';
  // A file put into a folder is named there.
  if (uploads.firstOrNull case final f? when f != '-' && f != '.' && RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://([^/?#]*|[^?#]*/)$').hasMatch(address)) {
    address = '$address${address.endsWith('/') ? '' : '/'}${_percent(f.split(RegExp(r'[/\\]')).last)}';
  }

  bool has(String name) => removed.contains(name) || headers.any((h) => h.name.toLowerCase() == name);
  void add(String name, String value) {
    if (!has(name.toLowerCase())) headers.add(Header(name: name, value: value));
  }

  // A name and a password in the URL go as a header, not in it.
  final split = splitLogin(address);
  address = split.url;
  user ??= split.login;
  if (agent case final v?) v.isEmpty ? removed.add('user-agent') : add('User-Agent', v);
  if (referer case final v? when v.isNotEmpty) add('Referer', v);
  if (cookies.isNotEmpty) add('Cookie', cookies.join('; '));
  if (range case final v?) add('Range', 'bytes=$v');
  if (bearer case final v?) {
    add('Authorization', 'Bearer $v');
  } else if (user != null && otherAuth) {
    ignore('-u');
  } else if (user case final v?) {
    add('Authorization', basicAuth(v));
  }
  if (compressed) add('Accept-Encoding', 'gzip, deflate, br');

  final typeGiven = fields.isEmpty && has('content-type');
  // One file as the whole body can be chosen on the phone; a file among other data, or in the
  // address, has no place there.
  if (dataFiles.length == 1 && data.isEmpty && !get && fields.isEmpty) {
    files.add(dataFiles.single);
  } else {
    dataFiles.forEach((f) => ignore('-d @$f'));
  }

  var body = Uint8List(0);
  if (fields.isNotEmpty) {
    var boundary = randomBoundary();
    while (!boundaryFits(fields, boundary)) {
      boundary = randomBoundary();
    }
    headers.removeWhere((h) => h.name.toLowerCase() == 'content-type');
    headers.add(Header(name: 'Content-Type', value: multipartContentType(boundary)));
    body = buildMultipart(fields, boundary);
  } else if (hasData) {
    // Several --json make one text, several -d the pairs of a form.
    final joined = data.join(json ? '' : '&');
    if (get) {
      query.add(joined);
    } else {
      body = _bytesOf(joined);
      add('Content-Type', json ? 'application/json' : 'application/x-www-form-urlencoded');
    }
    if (json) add('Accept', 'application/json');
  }
  address = tidyUrl(withQuery(address, _plain(query.where((q) => q.isNotEmpty).join('&'))));

  final guessed = head
      ? 'HEAD'
      : get
          ? 'GET'
          : fields.isNotEmpty || hasData
              ? 'POST'
              : upload
                  ? 'PUT'
                  : 'GET';
  final own = method;
  return CurlRequest(
    ComposeRequest(
      method: own == null || own.isEmpty ? guessed : own,
      url: address,
      headers: withDefaultHeaders([for (final h in headers) Header(name: _plain(h.name), value: _plain(h.value))], without: removed),
      body: body,
      http1Only: http1,
    ),
    ignored: ignored,
    files: files,
    typeGiven: typeGiven,
  );
}

/// The headers of a request made from nothing: some servers refuse one without User-Agent.
List<Header> withDefaultHeaders(List<Header> headers, {Set<String> without = const {}}) {
  bool missing(String name) => !without.contains(name) && !headers.any((h) => h.name.toLowerCase() == name);
  return [
    if (missing('user-agent')) const Header(name: 'User-Agent', value: 'HttpSapsan'),
    if (missing('accept')) const Header(name: 'Accept', value: '*/*'),
    ...headers,
  ];
}
