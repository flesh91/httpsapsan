import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../base64_tool.dart';
import '../l10n.dart';
import '../screens/base64.dart';
import 'common.dart';
import 'highlight.dart';

/// Header names whose values are credentials: hidden until asked for.
const _secretNames = {'authorization', 'proxy-authorization', 'cookie', 'set-cookie', 'x-api-key', 'x-auth-token'};

/// Parts of a name (header, query parameter, form field, cookie) that mark a secret.
const _secretParts = ['token', 'secret', 'session', 'password', 'apikey', 'api-key', 'api_key'];

/// The header and payload of a JWT: "eyJ…" (base64url of '{"'), a dot, more base64url.
final _jwt = RegExp(r'eyJ[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}');

/// Headers whose value starts with an auth scheme before the credentials.
const _authHeaders = {'authorization', 'proxy-authorization'};

/// Auth schemes shown in the clear before hidden credentials (IANA registry and common ones).
const _authSchemes = {
  'basic', 'bearer', 'digest', 'negotiate', 'ntlm', 'hoba', 'mutual', 'dpop', 'token', 'oauth',
  'hawk', 'apikey', 'aws4-hmac-sha256', 'goog4-rsa-sha256', 'goog4-hmac-sha256', 'scram-sha-1',
  'scram-sha-256', 'vapid', 'privatetoken', 'concealed', 'gssapi', 'kerberos', 'sharedkey',
};

/// A known auth scheme and the spaces after it, at the start of an Authorization value.
final _scheme = RegExp(r'^([A-Za-z][A-Za-z0-9_-]{1,19}) +(?=\S)');

/// The name marks its value as a secret (case does not matter).
bool isSecretName(String name) {
  final n = name.trim().toLowerCase();
  return _secretNames.contains(n) || _secretParts.any(n.contains);
}

/// The value carries a JWT, whatever it is called.
bool looksLikeJwt(String value) => _jwt.hasMatch(value);

/// What a hidden secret still shows: its scheme ("Bearer "), the first few characters, and its
/// length in characters.
class MaskedSecret {
  const MaskedSecret(this.scheme, this.prefix, this.length);
  final String scheme;
  final String prefix;
  final int length;

  /// As shown: "Bearer eyJhbGci••••".
  String get shown => '$scheme$prefix••••';
}

/// The header carries an auth scheme before its credentials (Authorization).
bool isAuthHeader(String name) => _authHeaders.contains(name.trim().toLowerCase());

/// Hides [secret]: a short one shows none of its characters, a longer one 6, a long one 8.
/// Only with [auth] (the value of an Authorization header) a known scheme such as "Bearer"
/// stays readable before them: elsewhere a first word is part of the secret (a passphrase).
MaskedSecret maskSecret(String secret, {bool auth = false}) {
  final m = auth ? _scheme.firstMatch(secret) : null;
  final scheme = m == null || !_authSchemes.contains(m[1]!.toLowerCase()) ? '' : m[0]!;
  final rest = secret.substring(scheme.length).runes.toList();
  final keep = rest.length >= 32 ? 8 : (rest.length >= 16 ? 6 : 0);
  return MaskedSecret(scheme, String.fromCharCodes(rest.take(keep)), secret.runes.length);
}

/// A JWT anywhere, to hide in a URL path: its first characters stay.
final _jwtAnywhere = RegExp(r'eyJ[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}(?:\.[A-Za-z0-9_-]*)?');

/// [url] (or a path with its query) with secrets hidden as the tables hide them: the value of
/// a query parameter whose name marks a secret or that carries a JWT becomes "prefix••••", and a
/// JWT in the path its first 8 characters and "••••". The rest stays as it was, encoding and
/// all. Returns null when nothing was hidden.
String? maskUrlSecrets(String url) {
  var changed = false;
  String jwts(String s) => s.replaceAllMapped(_jwtAnywhere, (m) {
        changed = true;
        return '${m[0]!.substring(0, 8)}••••';
      });
  final q = url.indexOf('?');
  final hash = url.indexOf('#', q < 0 ? 0 : q);
  final head = q < 0 ? (hash < 0 ? url : url.substring(0, hash)) : url.substring(0, q);
  final query = q < 0 ? '' : url.substring(q + 1, hash < 0 ? url.length : hash);
  final tail = hash < 0 ? '' : url.substring(hash);
  final out = StringBuffer(jwts(head));
  if (q >= 0) {
    out.write('?');
    final parts = query.split('&');
    for (var i = 0; i < parts.length; i++) {
      if (i > 0) out.write('&');
      final part = parts[i];
      final eq = part.indexOf('=');
      if (eq < 0) {
        out.write(jwts(part));
        continue;
      }
      final name = _decode(part.substring(0, eq));
      final value = _decode(part.substring(eq + 1));
      if (value.isNotEmpty && (isSecretName(name) || looksLikeJwt(value))) {
        changed = true;
        out.write('${part.substring(0, eq)}=${maskSecret(value).shown}');
      } else {
        out.write(part);
      }
    }
  }
  out.write(jwts(tail));
  return changed ? out.toString() : null;
}

String _decode(String s) {
  try {
    return Uri.decodeQueryComponent(s);
  } catch (_) {
    return s;
  }
}

/// A value longer than this many lines is folded to them, with a caret to open it.
const foldLines = 3;

/// One value of a name/value table. A secret is hidden (scheme, first characters, length)
/// with buttons to show it and to copy it unseen; a long value is folded to [foldLines]
/// lines with a caret. Only the first line of a secret is hidden: the attributes of a
/// Set-Cookie come after a line break and stay visible. What is shown is kept by the widget
/// alone, so every request opens with its secrets hidden.
class KvValue extends StatefulWidget {
  const KvValue({super.key, required this.name, required this.value, required this.style, this.secret = false});
  final String name;
  final String value;
  final TextStyle style;
  final bool secret;

  @override
  State<KvValue> createState() => _KvValueState();
}

class _KvValueState extends State<KvValue> {
  bool _shown = false;
  bool _unfolded = false;
  bool _copied = false;
  Timer? _copiedTimer;

  /// The value is base64 that decodes to text: a button opens it in the base64 window.
  late bool _isBase64 = !widget.secret && looksLikeBase64(widget.value);

  @override
  void didUpdateWidget(covariant KvValue old) {
    super.didUpdateWidget(old);
    // Another value in this place (the table changed): start hidden and folded again.
    if (old.name != widget.name || old.value != widget.value) {
      _shown = false;
      _unfolded = false;
      _isBase64 = !widget.secret && looksLikeBase64(widget.value);
    }
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  /// The hidden part: the value up to its first line break.
  String get _secretPart {
    final nl = widget.value.indexOf('\n');
    return nl < 0 ? widget.value : widget.value.substring(0, nl);
  }

  void _copy() {
    Clipboard.setData(ClipboardData(text: _secretPart));
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _copied = false);
    });
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.valueCopied(widget.name)), duration: const Duration(seconds: 1)));
  }

  Widget _button({required String tooltip, required IconData icon, required VoidCallback onPressed}) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 36, height: 32),
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }

  @override
  Widget build(BuildContext context) {
    final secret = widget.secret && _secretPart.isNotEmpty;
    if (!secret) {
      if (!_isBase64) return _foldable(widget.value);
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _foldable(widget.value)),
        _button(
          tooltip: t.base64Open,
          icon: Icons.data_object,
          onPressed: () => openBase64(context, value: widget.value.trim()),
        ),
      ]);
    }
    final buttons = [
      _button(
        tooltip: _shown ? t.hideValue : t.showValue,
        icon: _shown ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        onPressed: () => setState(() => _shown = !_shown),
      ),
      _button(tooltip: t.copyValue, icon: _copied ? Icons.check : Icons.copy, onPressed: _copy),
    ];
    final Widget text;
    if (_shown) {
      text = SelectableText(widget.value, style: widget.style);
    } else {
      final m = maskSecret(_secretPart, auth: isAuthHeader(widget.name));
      final muted = Theme.of(context).colorScheme.outline;
      final rest = widget.value.substring(_secretPart.length).replaceFirst('\n', '');
      text = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text.rich(
          TextSpan(style: widget.style, children: [
            TextSpan(text: m.scheme + m.prefix),
            TextSpan(text: '••••', style: TextStyle(color: muted)),
            TextSpan(text: '  ${t.chars(m.length)}', style: TextStyle(color: muted, fontSize: (widget.style.fontSize ?? 12) - 1)),
          ]),
        ),
        if (rest.isNotEmpty) SelectableText(rest, style: widget.style),
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Padding(padding: const EdgeInsets.only(top: 2), child: text)),
      ...buttons,
    ]);
  }

  /// The value whole, or folded to [foldLines] lines when it takes more at this width.
  Widget _foldable(String value) {
    return LayoutBuilder(builder: (context, box) {
      final style = DefaultTextStyle.of(context).style.merge(widget.style);
      final painter = TextPainter(
        text: TextSpan(text: value, style: style),
        maxLines: foldLines,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: box.maxWidth);
      final long = painter.didExceedMaxLines;
      painter.dispose();
      if (!long) return SelectableText(value, style: widget.style);
      void toggle() => setState(() => _unfolded = !_unfolded);
      // The caret stands at the end of the first line: under the value it would look like a row
      // of the table.
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: _unfolded
              ? SelectableText(value, style: widget.style)
              : GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: toggle,
                  child: Text(value, style: widget.style, maxLines: foldLines, overflow: TextOverflow.ellipsis),
                ),
        ),
        Tooltip(
          message: _unfolded ? t.showLess : t.showMore,
          child: InkResponse(
            onTap: toggle,
            radius: 18,
            child: SizedBox(
              width: 32,
              height: 36,
              child: Align(
                alignment: AlignmentDirectional.topEnd,
                child: Icon(
                  _unfolded ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ]);
    });
  }
}

/// The style of a value in the code colours, as the tables draw it.
TextStyle kvValueStyle(BuildContext context, String value, {required bool code}) {
  final theme = Theme.of(context);
  return mono.copyWith(color: code ? valueColor(value, CodeColors(theme.look)) : theme.colorScheme.onSurface);
}
