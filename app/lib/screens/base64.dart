import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../base64_tool.dart';
import '../l10n.dart';
import '../widgets/common.dart';

/// A window to decode and encode base64. It opens empty, or on a value found in a request. The two
/// fields stay in step: type base64 above to see the text below, type text below to see the base64
/// above. A value that is not text shows as hex. Encoding keeps to the chosen variant.
class Base64Screen extends StatefulWidget {
  const Base64Screen({super.key, this.initial});

  /// A base64 value to open decoded, or null to open empty.
  final String? initial;

  @override
  State<Base64Screen> createState() => _Base64ScreenState();
}

class _Base64ScreenState extends State<Base64Screen> {
  late final _b64 = TextEditingController(text: widget.initial ?? '');
  final _text = TextEditingController();
  bool _urlSafe = false;
  bool _padded = true;
  bool _binary = false; // The decoded value is not text; the text field shows hex and is read-only.
  bool _invalid = false; // The base64 field does not decode.

  @override
  void initState() {
    super.initState();
    if ((widget.initial ?? '').trim().isNotEmpty) _fromBase64();
  }

  @override
  void dispose() {
    _b64.dispose();
    _text.dispose();
    super.dispose();
  }

  // Setting a controller's text here does not fire its onChanged, so the two do not loop.
  void _fromBase64() {
    final s = _b64.text.trim();
    if (s.isEmpty) {
      setState(() {
        _text.text = '';
        _binary = false;
        _invalid = false;
      });
      return;
    }
    final d = Decoded.of(s);
    setState(() {
      _invalid = !d.valid;
      if (d.valid) {
        _binary = d.binary;
        _text.text = d.text;
      }
    });
  }

  void _fromText() {
    setState(() {
      _invalid = false;
      _binary = false;
      _b64.text = encodeBase64(_text.text, urlSafe: _urlSafe, padded: _padded);
    });
  }

  // The user changed a format option: reformat the base64 from the text, unless it is a hex view.
  void _reencode() {
    if (_binary) return;
    setState(() => _b64.text = encodeBase64(_text.text, urlSafe: _urlSafe, padded: _padded));
  }

  void _copy(String value, String label) {
    if (value.isEmpty) return;
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.copied(label)), duration: const Duration(seconds: 1)));
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required ValueChanged<String>? onChanged,
    String? note,
    String? error,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(child: Text(label, style: Theme.of(context).textTheme.titleSmall)),
          IconButton(
            tooltip: t.copyValue,
            onPressed: () => _copy(controller.text, label),
            icon: const Icon(Icons.copy, size: 18),
            visualDensity: VisualDensity.compact,
            color: scheme.onSurfaceVariant,
          ),
        ]),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          onChanged: onChanged,
          readOnly: onChanged == null,
          maxLines: null,
          minLines: 3,
          keyboardType: TextInputType.multiline,
          style: mono,
          decoration: InputDecoration(
            isDense: true,
            border: const OutlineInputBorder(),
            errorText: error,
          ),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              Icon(Icons.info_outline, size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(child: Text(note, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12))),
            ]),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return HidingScaffold(
      appBar: AppBar(title: screenTitle('Base64')),
      body: (context) => ListView(
        padding: clearOfBars(context, const EdgeInsets.fromLTRB(16, 16, 16, 24)),
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilterChip(
              label: const Text('URL-safe'),
              selected: _urlSafe,
              onSelected: (v) {
                _urlSafe = v;
                _reencode();
              },
            ),
            FilterChip(
              label: const Text('='),
              tooltip: t.base64Pad,
              selected: _padded,
              onSelected: (v) {
                _padded = v;
                _reencode();
              },
            ),
          ]),
          const SizedBox(height: 16),
          _field(
            label: 'Base64',
            controller: _b64,
            onChanged: (_) => _fromBase64(),
            error: _invalid ? t.base64Invalid : null,
          ),
          const SizedBox(height: 20),
          _field(
            label: t.base64Text,
            controller: _text,
            onChanged: _binary ? null : (_) => _fromText(),
            note: _binary ? t.base64Binary : null,
          ),
        ],
      ),
    );
  }
}

/// Opens the base64 window, on [value] when given.
void openBase64(BuildContext context, {String? value}) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => Base64Screen(initial: value)));
