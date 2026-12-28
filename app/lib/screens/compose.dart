import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../body_file.dart';
import '../collections.dart';
import '../curl.dart';
import '../format.dart';
import '../host.dart';
import '../intercept.dart';
import '../l10n.dart';
import '../main.dart';
import '../syntax.dart' show boundaryOf;
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart';
import '../widgets/common.dart';
import '../widgets/format_json.dart';
import '../widgets/held.dart';
import '../widgets/highlight.dart';
import '../widgets/leave_guard.dart';
import '../widgets/send_button.dart';
import 'collections.dart';
import 'flow_detail.dart';

/// The editable request of a held one: its URL as the app sent it, its body in full.
ComposeRequest composeOfHeld(HeldDetail h) =>
    ComposeRequest(method: h.method, url: h.url, headers: h.headers, body: h.body, http1Only: false);

/// The part of a collection's request that is sent, as the editor starts with it.
ComposeRequest composeOfSaved(CollectionRequest r) => ComposeRequest(
  method: r.method,
  url: r.url,
  headers: [for (final h in r.headers) if (!h.disabled) Header(name: h.name, value: h.value)],
  body: r.body,
  http1Only: r.http1Only,
);

/// Edit a captured request (method, URL, query, headers, body) and send it; or, with [held], a
/// request intercept holds: then it is let through edited or unchanged, or dropped, and the
/// screen closes with what it decided (a [HoldOutcome]). A request of a collection ([place]) is
/// saved back there and sent with the variables and the authorization of the collection.
class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key, required this.initial, this.sourceId})
      : held = null,
        saved = null,
        place = null,
        typeGiven = false,
        imported = false,
        onImport = null;

  /// A request of a collection, also with what of it is switched off.
  ComposeScreen.saved({super.key, required CollectionRequest this.saved, required CollectionPlace this.place})
      : initial = composeOfSaved(saved),
        held = null,
        sourceId = null,
        typeGiven = false,
        imported = false,
        onImport = null;

  /// A request made from nothing: it can be filled in from a curl command, which goes to [onImport].
  const ComposeScreen.fresh({super.key, required this.initial, this.typeGiven = false, this.imported = false, required ValueChanged<CurlRequest> this.onImport})
      : held = null,
        saved = null,
        place = null,
        sourceId = null;

  /// A held request: "Edit and let through", "Let through unchanged", "Drop".
  ComposeScreen.held({super.key, required HeldDetail this.held})
      : initial = composeOfHeld(held),
        sourceId = held.flowId.toInt(),
        saved = null,
        place = null,
        typeGiven = false,
        imported = false,
        onImport = null;

  final ComposeRequest initial;

  /// The captured flow this request was made from: a request sent from here keeps its app.
  final int? sourceId;
  final HeldDetail? held;
  final ValueChanged<CurlRequest>? onImport;

  /// The request as the collection has it, when it was opened from there.
  final CollectionRequest? saved;

  /// Where the request is among the collections, when it was opened from there.
  final CollectionPlace? place;

  /// The Content-Type of [initial], or that it has none, was the user's own choice: a chosen file
  /// or a JSON body does not set another.
  final bool typeGiven;

  /// [initial] is of a curl command: nobody has it but this screen, so leaving asks about it.
  final bool imported;

  /// The held request is open in an editor, perhaps with changes: it is not opened a second time.
  static bool isEditing(int hid) => _ComposeScreenState._editing.contains(hid);

  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

/// "New request": the composer without a captured request, or with the one of a curl command.
class NewRequestScreen extends StatefulWidget {
  const NewRequestScreen({super.key});

  @override
  State<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends State<NewRequestScreen> {
  var _request = ComposeRequest(method: 'GET', url: '', headers: withDefaultHeaders(const []), body: Uint8List(0), http1Only: false);
  var _typeGiven = false;
  var _imports = 0;

  void _import(CurlRequest c) {
    setState(() {
      _request = c.request;
      _typeGiven = c.typeGiven;
      _imports++;
    });
    // What of the command the request does not have, so that another answer is no riddle.
    final notes = [
      if (c.files.isNotEmpty) t.curlFiles(c.files.join(', ')),
      if (c.ignored.where((o) => !(capture.settings.upstreamInsecure && (o == '-k' || o == '--insecure'))).toList() case final o when o.isNotEmpty)
        t.curlIgnored(o.join(', ')),
    ];
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(notes.isEmpty ? t.curlImported : notes.join('\n')),
        duration: Duration(seconds: notes.isEmpty ? 3 : 8),
      ));
  }

  @override
  Widget build(BuildContext context) => 
      ComposeScreen.fresh(key: ValueKey(_imports), initial: _request, typeGiven: _typeGiven, imported: _imports > 0, onImport: _import);
}

/// Asks for a curl command; [text] is in the field at once. Null when it was closed without one.
Future<CurlRequest?> askCurl(BuildContext context, {String text = '', bool replaces = false}) =>
    showDialog<CurlRequest>(context: context, builder: (_) => _CurlDialog(text: text, replaces: replaces));

class _CurlDialog extends StatefulWidget {
  const _CurlDialog({required this.text, required this.replaces});
  final String text;
  final bool replaces;

  @override
  State<_CurlDialog> createState() => _CurlDialogState();
}

class _CurlDialogState extends State<_CurlDialog> {
  late final _text = TextEditingController(text: widget.text);
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() {
    try {
      Navigator.of(context).pop(parseCurl(_text.text));
    } on CurlException catch (e) {
      setState(() => _error = switch (e.error) {
            CurlError.notCurl => t.curlNotCurl,
            CurlError.noUrl => t.curlNoUrl,
            CurlError.unclosedQuote => t.curlUnclosedQuote,
          });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(t.importCurl),
        scrollable: true,
        content: SizedBox(
          width: 560,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (widget.replaces) ...[Text(t.curlReplaces), const SizedBox(height: 12)],
            TextField(
              key: const ValueKey('curl-text'),
              controller: _text,
              style: _code,
              autofocus: widget.text.isEmpty,
              minLines: 5,
              maxLines: 10,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.multiline,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: "curl 'https://api.example.com/items' -H 'Accept: application/json'",
                hintStyle: _code.copyWith(color: Theme.of(context).colorScheme.outline),
                hintMaxLines: 5,
                errorText: _error,
                errorMaxLines: 4,
              ),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.cancel)),
          FilledButton(key: const ValueKey('curl-import'), onPressed: _done, child: Text(t.curlFill)),
        ],
      );
}

class _Row {
  _Row(String name, String value, {this.auto, this.enabled = true})
      : _nameCame = null,
        _valueCame = null,
        name = TextEditingController(text: name),
        value = ValueTextController(text: value);

  /// A query parameter as the URL has it; without a [value] there is no "=" after its name.
  _Row.query(String name, String? value, {this.enabled = true})
      : _nameCame = name,
        _valueCame = value,
        name = TextEditingController(text: _decode(name)),
        value = ValueTextController(text: _decode(value ?? ''));

  final TextEditingController name;
  final TextEditingController value;
  bool enabled;

  /// The name and the value of a query parameter with the escapes they came with.
  final String? _nameCame, _valueCame;

  static String _decode(String s) {
    try {
      return Uri.decodeQueryComponent(s);
    } catch (_) {
      return s;
    }
  }

  /// The parameter for the URL: what nobody edited stays byte for byte, for a signed address is
  /// good only as it was. With [variables] the "{{name}}" in what was edited stay too.
  ({String name, String? value}) query({required bool variables}) {
    final n = _nameCame, v = _valueCame ?? '';
    return (
      name: n != null && name.text == _decode(n) ? n : _encode(name.text, variables),
      value: n != null && value.text == _decode(v) ? _valueCame : _encode(value.text, variables),
    );
  }

  /// As the web page writes it: a space as %20, and the marks a query may have as they are.
  static String _encode(String s, bool variables) {
    String part(String s) => Uri.encodeQueryComponent(s)
        .replaceAll('+', '%20')
        .replaceAllMapped(RegExp('%(?:5B|5D|2C|3A|2F|40|24|3B|3F)'), (m) => Uri.decodeComponent(m[0]!));
    return variables ? s.splitMapJoin(urlVariable, onMatch: (m) => m[0]!, onNonMatch: part) : part(s);
  }

  /// Goes into the URL when it is switched on: it has a name, or came without one ("?=1").
  bool get inQuery => name.text.trim().isNotEmpty || switch (_nameCame) { null => false, final n => name.text == _decode(n) };

  /// A value without a name: it goes nowhere.
  bool get nameless => !inQuery && value.text.isNotEmpty;

  /// The value as it came (from the captured request) or as the composer set it: while the
  /// field still holds it, the user has not typed it, and a chosen file may set it.
  String? auto;

  bool get typed => value.text != auto;
}

/// A field of the multipart form: text (name, value) or a file (name and the chosen file).
class _FormRow {
  _FormRow.text(String name, String value, {this.contentType, this.crlf = false})
      : isFile = false,
        name = TextEditingController(text: name),
        _came = value,
        value = ValueTextController(text: value);

  _FormRow.file(String name, {this.filename, this.contentType, this.bytes})
      : isFile = true,
        crlf = false,
        _came = '',
        name = TextEditingController(text: name),
        value = TextEditingController();

  factory _FormRow.of(MultipartField f) => f.isFile
      ? _FormRow.file(f.name, filename: f.filename, contentType: f.contentType, bytes: f.bytes)
      : _FormRow.text(f.name, f.value, contentType: f.contentType, crlf: f.crlf);

  final bool isFile;
  final TextEditingController name;
  final TextEditingController value;
  final bool crlf;

  /// The value as it came: only that one keeps the line breaks it had, in what is typed they go as
  /// "\r\n" (as a browser sends a form), and the body stays text.
  final String _came;
  String? filename;
  String? contentType;
  Uint8List? bytes;

  MultipartField get field => isFile
      ? MultipartField.file(name.text, filename: filename, contentType: contentType, bytes: bytes)
      : MultipartField.text(name.text, value.text, contentType: contentType, crlf: crlf || value.text != _came);
}

/// The text of the fields.
final _code = mono.copyWith(fontFeatures: exactCharacters);

/// A name or a value of a row: wraps when it is long. A shorter one stands on the row's line, level
/// with the last line of the other. The field being edited has a line of its own over the row's.
class _Cell extends StatefulWidget {
  const _Cell({required this.controller, required this.hint, required this.style, this.last = false, this.multiline = false, this.onChanged});
  final TextEditingController controller;
  final String hint;
  final TextStyle style;

  /// The last field of its row: after it comes the button that removes the row, no place to go on.
  final bool last;

  /// Takes line breaks and shows all of them; otherwise three lines at most and no break of its own.
  final bool multiline;
  final VoidCallback? onChanged;

  @override
  State<_Cell> createState() => _CellState();
}

class _CellState extends State<_Cell> {
  late final _focus = FocusNode()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = MediaQuery.textScalerOf(context).scale(widget.style.fontSize!) * widget.style.height!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Over a text shorter than its row's.
      onTap: _focus.requestFocus,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(bottom: _focus.hasFocus ? BorderSide(color: scheme.primary, width: 2) : BorderSide.none),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            controller: widget.controller,
            focusNode: _focus,
            style: widget.style,
            minLines: 1,
            maxLines: widget.multiline ? null : 3,
            // A longer text scrolls inside only while it is edited: otherwise a swipe that starts on
            // it must move the page.
            scrollPhysics: _focus.hasFocus ? null : const NeverScrollableScrollPhysics(),
            keyboardType: widget.multiline ? TextInputType.multiline : TextInputType.text,
            textInputAction: widget.multiline ? null : (widget.last ? TextInputAction.done : TextInputAction.next),
            inputFormatters: [if (!widget.multiline) FilteringTextInputFormatter.singleLineFormatter],
            autocorrect: false,
            onChanged: (_) => widget.onChanged?.call(),
            decoration: InputDecoration(
              isDense: true,
              // The app's compact one would take from the padding below.
              visualDensity: VisualDensity.standard,
              border: InputBorder.none,
              // The last line in the middle of the row's buttons.
              contentPadding: EdgeInsets.symmetric(vertical: math.max(6, (_FieldRow.controls - line) / 2)),
              hintText: widget.hint,
              // The row has the height of the texts; a longer hint would make the field higher than it.
              hintMaxLines: 1,
              hintStyle: mono,
            ),
          ),
        ]),
      ),
    );
  }
}

/// A name and a value with the controls of their row, all level with the last line of the text, over
/// one quiet line. A row that is [off] is not sent and looks so; it can still be edited.
class _FieldRow extends StatelessWidget {
  const _FieldRow({this.leading, required this.name, required this.value, required this.remove, this.off = false});
  final Widget? leading;
  final Widget name;
  final Widget value;
  final Widget remove;
  final bool off;

  /// The height of the controls.
  static const controls = 44.0;

  /// The width of the checkbox, and where the names start.
  static const lead = 40.0;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (leading != null) SizedBox(width: lead, height: controls, child: Center(child: leading)),
          Expanded(
            child: AnimatedOpacity(
              opacity: off ? 0.45 : 1,
              duration: const Duration(milliseconds: 150),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  // The value is the longer of the two.
                  Expanded(flex: 3, child: name),
                  const SizedBox(width: 8),
                  Expanded(flex: 4, child: value),
                ]),
              ),
            ),
          ),
          SizedBox(width: lead, height: controls, child: Center(child: remove)),
        ]),
      );
}

/// Says under a [row] that has a value and no name that it goes nowhere.
class _Named extends StatelessWidget {
  const _Named({super.key, required this.name, required this.value, required this.nameless, required this.row});
  final TextEditingController name;
  final TextEditingController value;
  final bool Function() nameless;
  final Widget row;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([name, value]),
        child: row,
        builder: (context, row) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          row!,
          if (nameless())
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 4, bottom: 6),
              child: Text(t.rowNoName, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error)),
            ),
        ]),
      );
}

/// Adds a row or picks a file: the icon under the checkboxes, the text under the names.
class _RowButton extends StatelessWidget {
  const _RowButton({required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  static const _icon = 20.0;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.standard,
          minimumSize: const Size(0, _FieldRow.controls),
          padding: const EdgeInsetsDirectional.only(start: (_FieldRow.lead - _icon) / 2, end: 12),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: _icon),
          const SizedBox(width: (_FieldRow.lead - _icon) / 2),
          Flexible(child: Text(label)),
        ]),
      );
}

/// A picked file is shown in the text field when it is text and no larger than this.
const _textFileLimit = 64 * 1024;

const _methods = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD', 'OPTIONS'];

class _ComposeScreenState extends State<ComposeScreen> {
  static final _editing = <int>{};

  late String _method = widget.initial.method.toUpperCase();
  late final _url = VariableTextController(text: widget.initial.url.split('?').first);
  late final List<_Row> _params = _queryRows(widget.initial.url, widget.saved?.queryOff ?? const []);
  late final List<_Row> _headers = [
    if (widget.saved case final s?)
      for (final h in s.headers) _Row(h.name, h.value, auto: h.value, enabled: !h.disabled)
    else
      for (final h in widget.initial.headers)
        _Row(h.name, h.value, auto: widget.typeGiven && h.name.toLowerCase() == 'content-type' ? null : h.value),
  ];

  static List<_Row> _queryRows(String url, List<Header> off) {
    final q = url.indexOf('?');
    return [
      for (final part in q < 0 ? const <String>[] : url.substring(q + 1).split('#').first.split('&'))
        if (part.isNotEmpty)
          if (part.indexOf('=') case final eq) _Row.query(eq < 0 ? part : part.substring(0, eq), eq < 0 ? null : part.substring(eq + 1)),
      for (final h in off) _Row.query(h.name, h.value, enabled: false),
    ];
  }

  /// The body as text (line breaks as "\n") when it comes back unchanged through the field.
  late final EditableBody? _editable = editableBody(widget.initial.body);

  /// A body that is not text: sent as it came, byte for byte, until the user clears it.
  late Uint8List? _binary = _editable == null ? widget.initial.body : null;

  /// The text body had "\r\n" line breaks: they are sent so again.
  late bool _crlf = _editable?.crlf ?? false;
  late final _body = CodeTextController(text: _editable?.text ?? '', contentType: _bodyType);
  late bool _http1 = widget.initial.http1Only;
  bool _sending = false;
  bool _saving = false;

  /// Where Save puts the request: the place it was opened from, or was saved to from here. Null
  /// while it is in no collection.
  late CollectionPlace? _place = widget.place;

  /// The body is built from [_fields] as multipart/form-data (the "Form (multipart)" mode).
  bool _form = false;
  final List<_FormRow> _fields = [];
  String _boundary = randomBoundary();

  /// The Content-Type row as it was before the form set it, put back when the form is left.
  bool _ctBeforeForm = false;
  String? _ctValueBeforeForm;
  String? _ctAutoBeforeForm;
  bool _ctEnabledBeforeForm = true;

  /// Other Content-Type rows that were sent before the form turned them off (only one goes out).
  List<_Row> _ctOffByForm = const [];

  /// A captured multipart body as it came, its fields as they were read, and its Content-Type:
  /// while the fields are as they came, the body goes out byte for byte with its own boundary
  /// (part headers the form does not keep, preamble and epilogue included).
  Uint8List? _formOrigBody;
  String _formOrigContentType = '';
  List<MultipartField> _fieldsBase = const [];

  /// The body and its Content-Type as the form was left: while they stay so, the form comes back
  /// with its rows, those without a name too.
  (Uint8List, String)? _formLeft;

  /// The URL as it came: it goes out so until it or a parameter is edited.
  late String _urlCame = widget.initial.url;
  String get _urlBase => _urlCame.split('?').first.trim();

  /// What the fields had when the screen opened, or when they were last sent or saved.
  List<Object?>? _kept;

  /// What came of the held request when this screen's decision was not taken: someone else came
  /// first, the app left, or it is not held any more. Null while it is held (or not a held one).
  DecideResult? _heldEnd;
  bool _deciding = false;

  /// A decision that closes this screen is on its way: "back" asks nothing then.
  bool _leaving = false;

  /// The held request's deadline as the held list last had it (null before it was seen there).
  int? _liveDeadline;

  final _urlFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _cameCut = _sourceCut();
    // Once, not by autofocus: that would open the keyboard again whenever the field scrolls back.
    if (_fresh && widget.initial.url.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _urlFocus.requestFocus();
      });
    }
    // A captured multipart form opens as the form, so a file in it can be replaced; one that
    // cannot be read as a form stays the body it was.
    final ct = _header('content-type');
    final fields = ct == null
        ? null
        : _fieldsOf(widget.initial.body, ct);
    if (fields != null && fields.isNotEmpty) {
      _fields.addAll(fields.map(_FormRow.of));
      _formOrigBody = widget.initial.body;
      _formOrigContentType = ct!;
      _fieldsBase = fields;
      // Content-Type stays as it came while the fields do: the body goes as it came then.
      _enterForm(keepContentType: true);
    }
    if (widget.held case final h?) {
      _editing.add(h.hid.toInt());
      capture.addListener(_onCapture);
    }
    if (!widget.imported) _kept = _state();
  }

  static List<MultipartField> _fieldsOf(Uint8List body, String contentType) => [
        for (final f in multipartFields(body, contentType) ?? const <MultipartField>[])
          // A file field nothing was chosen in: said so, rather than a file of 0 bytes.
          f.isFile && f.filename == '' && (f.bytes?.isEmpty ?? true) ? MultipartField.file(f.name, contentType: f.contentType) : f,
      ];

  /// What the fields have, to compare; a row with nothing in it is no change.
  List<Object?> _state() => [
        _method,
        _url.text.trim(),
        for (final rows in [_params, _headers]) ...[
          for (final r in rows)
            if (r.name.text.isNotEmpty || r.value.text.isNotEmpty) (r.name.text, r.value.text, r.enabled),
          null,
        ],
        if (_form && _formEdited)
          for (final f in _formFields()) (f.name, f.value, f.filename, f.contentType, f.bytes)
        else
          _binary ?? _body.text,
        _http1,
      ];

  bool get _changed => _kept == null || !listEquals(_kept, _state());

  @override
  void dispose() {
    _urlFocus.dispose();
    if (widget.held case final h?) {
      _editing.remove(h.hid.toInt());
      capture.removeListener(_onCapture);
    }
    super.dispose();
  }

  /// The held list changed: if this request left it without a decision from here, say so.
  void _onCapture() {
    final h = widget.held;
    if (!mounted || h == null || _deciding) return;
    if (_heldEnd != null) {
      _readEnd();
      return;
    }
    final st = capture.interceptState;
    if (st == null) return;
    final live = st.held.where((x) => x.hid == h.hid).firstOrNull;
    if (live != null) {
      // Still held: its deadline may have moved (+15 s from the web page).
      final deadline = live.deadlineMs.toInt();
      if (deadline != _liveDeadline) setState(() => _liveDeadline = deadline);
      return;
    }
    setState(() => _heldEnd = const DecideResult(status: DecideStatus.notFound));
    _readEnd();
  }

  bool _readingEnd = false;

  /// What came of the request that is not held any more: its record tells, perhaps a little later
  /// than the held list.
  Future<void> _readEnd() async {
    if (_readingEnd || _heldEnd?.status != DecideStatus.notFound) return;
    _readingEnd = true;
    try {
      final trace = (await core.getFlow(id: widget.held!.flowId))?.intercept;
      if (!mounted || trace == null || heldOutcomeText(trace.outcome) == null) return;
      setState(() => _heldEnd = DecideResult(
            status: trace.outcome == HoldOutcome.clientGone ? DecideStatus.gone : DecideStatus.alreadyDecided,
            outcome: trace.outcome,
            decidedBy: trace.decidedBy,
          ));
    } catch (e) {
      debugPrint('held: $e');
    } finally {
      _readingEnd = false;
    }
  }

  /// The parameters that go into the URL, each as it is written there.
  List<String> _query({required bool variables}) => [
        for (final r in _params)
          if (r.enabled && r.inQuery)
            if (r.query(variables: variables) case (:final name, :final value)) value == null ? name : '$name=$value',
      ];

  /// The URL or the query was changed here.
  bool get _urlEdited =>
      _url.text.trim() != _urlBase ||
      !listEquals(_query(variables: true), [
        for (final r in _queryRows(_urlCame, const []))
          if (r.query(variables: true) case (:final name, :final value)) value == null ? name : '$name=$value',
      ]);

  /// The URL to send: as it came while unchanged, else rebuilt from the fields. With [variables]
  /// the "{{name}}" in its query stay as they are, for the collection to put their values in.
  String _urlToSend({bool variables = false}) => _urlEdited ? _fullUrl(variables: variables) : _urlCame;

  bool get _fresh => widget.onImport != null;

  /// Nothing was put into this new request but, perhaps, its URL.
  bool get _untouched =>
      !_form &&
      _binary == null &&
      _body.text.isEmpty &&
      _params.every((r) => r.name.text.isEmpty && r.value.text.isEmpty) &&
      _headers.length == widget.initial.headers.length &&
      _headers.every((r) => r.enabled && !r.typed);

  /// The URL field before its last change.
  late String _urlBefore = widget.initial.url.split('?').first;

  /// How many characters came in place of others between two texts of a field.
  static int _inserted(String before, String after) {
    final least = math.min(before.length, after.length);
    var a = 0, z = 0;
    while (a < least && before[a] == after[a]) {
      a++;
    }
    while (z < least - a && before[before.length - 1 - z] == after[after.length - 1 - z]) {
      z++;
    }
    return after.length - a - z;
  }

  /// A curl command pasted into the URL of a new request fills the request in.
  Future<void> _onUrl(String text) async {
    final before = _urlBefore;
    _urlBefore = text;
    // Pasted, not typed: a command being typed would be taken at its first letters.
    if (!_fresh || _inserted(before, text) < 8 || !looksLikeCurl(text)) return;
    if (_untouched && before.trim().isEmpty) {
      try {
        widget.onImport!(parseCurl(text));
        return;
      } on CurlException catch (_) {
        // The dialog says what is wrong with it.
      }
    }
    _url.text = _urlBefore = before;
    await _askCurl(text);
  }

  Future<void> _askCurl([String text = '']) async {
    final c = await askCurl(context, text: text, replaces: !_untouched || _url.text.trim().isNotEmpty);
    if (c != null && mounted) widget.onImport!(c);
  }

  /// "Import cURL": with the command from the clipboard when there is one.
  Future<void> _importCurl() async {
    String? clip;
    try {
      clip = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } catch (_) {}
    if (mounted) await _askCurl(clip != null && looksLikeCurl(clip) ? clip : '');
  }

  late bool _typeGiven = widget.typeGiven;

  /// What the address and a new request lack to be sent: the scheme, a header for the name and
  /// password of the address and, once, the type of a JSON body. All are shown in the fields.
  void _complete() {
    // The address a request came with goes as it came.
    if (_fresh || _url.text.trim() != _urlBase) _completeUrl();
    if (!_fresh || _typeGiven || _form || _binary != null || _body.text.trim().isEmpty || _ctRow() != null) return;
    try {
      jsonDecode(_body.text);
    } on FormatException {
      return;
    }
    _typeGiven = true;
    _setContentType('application/json');
  }

  void _completeUrl() {
    var url = _url.text.trim();
    // The scheme may be in the variable the address starts with. A request of a collection that
    // came without one stays so: the collection knows what it is.
    if (!hasScheme(url) && !url.startsWith('{{') && (_fresh || hasScheme(_urlBase))) {
      url = '${_urlBase.startsWith('http://') ? 'http' : 'https'}://$url';
    }
    // One with variables stays in the address: the core makes the header once their values are in.
    if (splitLogin(url) case (url: final rest, login: final login?) when !login.contains('{{')) {
      if (_header('authorization') == null) {
        final value = basicAuth(login);
        _headers.add(_Row('Authorization', value, auto: value));
      }
      url = rest;
    }
    url = tidyTemplate(url);
    if (url != _url.text) _url.text = _urlBefore = url;
  }

  void _snack(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Content-Type as the body field was last coloured by.
  String? _bodyTypeShown;
  String _bodyType() => _bodyTypeShown = _header('content-type') ?? '';

  /// The Content-Type row: the first one sent, else the first one at all.
  _Row? _ctRow() {
    _Row? any;
    for (final r in _headers) {
      if (r.name.text.trim().toLowerCase() != 'content-type') continue;
      if (r.enabled) return r;
      any ??= r;
    }
    return any;
  }

  /// Sets Content-Type to [value], adding the row when there is none; one the user typed stays
  /// unless [force].
  void _setContentType(String value, {bool force = false}) {
    final row = _ctRow();
    if (row == null) {
      _headers.add(_Row('Content-Type', value, auto: value));
      return;
    }
    if (row.typed && !force) return;
    row.value.text = value;
    row.auto = value;
    row.enabled = true;
    if (force) {
      // Only one goes out.
      for (final r in _headers) {
        if (r != row && r.name.text.trim().toLowerCase() == 'content-type') r.enabled = false;
      }
    }
  }

  /// The form's Content-Type with its boundary, in the header list.
  void _applyFormContentType() => _setContentType(multipartContentType(_boundary), force: true);

  void _enterForm({bool keepContentType = false}) {
    final row = _ctRow();
    _ctBeforeForm = row != null;
    _ctValueBeforeForm = row?.value.text;
    _ctAutoBeforeForm = row?.auto;
    _ctEnabledBeforeForm = row?.enabled ?? true;
    _ctOffByForm = [
      for (final r in _headers)
        if (r != row && r.enabled && r.name.text.trim().toLowerCase() == 'content-type') r,
    ];
    _form = true;
    if (keepContentType) {
      _ctOffByForm = const [];
    } else {
      _applyFormContentType();
    }
  }

  /// The form's fields as they would be sent (those without a name are left out).
  List<MultipartField> _formFields() => [for (final r in _fields) if (r.name.text.isNotEmpty) r.field];

  /// Whether the form's fields are other than those of the captured body.
  bool get _formEdited {
    final now = _formFields();
    if (now.length != _fieldsBase.length) return true;
    for (var i = 0; i < now.length; i++) {
      if (!sameMultipartField(now[i], _fieldsBase[i])) return true;
    }
    return false;
  }

  /// Reads the fields of the body as it is now; those of a body nobody touched since stay, with
  /// what they have. True when it goes out as it is while the fields do not change.
  bool _readForm() {
    final raw = composeBodyBytes(binary: _binary, text: _body.text, crlf: _crlf);
    final type = _header('content-type') ?? '';
    final left = _formLeft;
    final untouched = left != null && left.$2 == type && listEquals(raw, left.$1);
    if (!untouched && (_formOrigBody == null || !listEquals(raw, _formOrigBody))) {
      _fieldsBase = _fieldsOf(raw, type);
      _fields
        ..clear()
        ..addAll(_fieldsBase.map(_FormRow.of));
    }
    // With another boundary in its Content-Type nobody could read it.
    final boundary = boundaryOf(type);
    final whole = _fieldsBase.isNotEmpty && boundary != null && latin1.decode(raw).contains('--$boundary');
    _formOrigBody = whole ? raw : null;
    _formOrigContentType = type;
    return whole;
  }

  /// The changed form becomes the body "as is" shows and sends: there is one body, not two.
  void _writeForm() {
    final same = !_changed;
    final body = _formBody();
    _fieldsBase = _formFields();
    _formOrigBody = body;
    _formOrigContentType = multipartContentType(_boundary);
    _showBody(body);
    _form = false;
    _ctOffByForm = const [];
    // Sent or saved as the form already.
    if (same) _kept = _state();
  }

  /// Puts [bytes] into the text field when they are small text that comes back unchanged through
  /// it, otherwise into the binary card.
  void _showBody(Uint8List bytes) {
    final text = bytes.length <= _textFileLimit ? editableBody(bytes) : null;
    if (text != null) {
      _binary = null;
      _body.text = text.text;
      _crlf = text.crlf;
    } else {
      // The text it had is not of this body: "Clear" leaves nothing.
      _binary = bytes;
      _body.text = '';
      _crlf = false;
    }
  }

  void _setMode(bool form) {
    if (form == _form) return;
    setState(() {
      if (form) {
        _enterForm(keepContentType: _readForm());
      } else if (_formEdited && _formFields().isNotEmpty) {
        _writeForm();
      } else {
        if (_formEdited) {
          // Every field was removed.
          _binary = null;
          _body.text = '';
          _formOrigBody = null;
          _fieldsBase = const [];
        }
        _form = false;
        // The header the form set goes back to what it was, so the body as it is goes with it.
        final row = _ctRow();
        if (row != null && !row.typed && row.auto == multipartContentType(_boundary)) {
          if (_ctBeforeForm) {
            row.value.text = _ctValueBeforeForm ?? '';
            row.auto = _ctAutoBeforeForm;
            row.enabled = _ctEnabledBeforeForm;
          } else {
            _headers.remove(row);
          }
          for (final r in _ctOffByForm) {
            if (_headers.contains(r)) r.enabled = true;
          }
        }
        _ctOffByForm = const [];
      }
      if (!form) _formLeft = (composeBodyBytes(binary: _binary, text: _body.text, crlf: _crlf), _header('content-type') ?? '');
    });
  }

  /// The system file picker; a file too large or a failure is said in a snack bar.
  Future<PickedFile?> _pick() async {
    try {
      return await Host.pickFile();
    } on PlatformException catch (e) {
      if (e.code == 'too_large') {
        _snack(t.fileTooLarge('${t.count(Host.pickLimit ~/ (1024 * 1024))} ${t.unitMB}'));
      } else {
        debugPrint('pickFile: ${e.code}: ${e.message}');
        _snack(t.fileReadFailed);
      }
    } catch (e) {
      debugPrint('pickFile: $e');
      _snack(t.fileReadFailed);
    }
    return null;
  }

  String _mimeOf(PickedFile f) => f.mime ?? mimeForName(f.name);

  /// The body becomes the chosen file's bytes: in the text field when it is small text that
  /// comes back unchanged through it, otherwise as the binary card. Its type goes to
  /// Content-Type unless the user typed one.
  Future<void> _pickBody() async {
    final f = await _pick();
    if (f == null || !mounted) return;
    setState(() {
      _showBody(f.bytes);
      _setContentType(_mimeOf(f));
    });
  }

  Future<void> _pickField(_FormRow row) async {
    final f = await _pick();
    if (f == null || !mounted) return;
    setState(() {
      row.filename = f.name;
      // The type a curl command gave to the file it named stays.
      final given = row.bytes == null ? row.contentType : null;
      row.contentType = given == null || given == 'application/octet-stream' ? _mimeOf(f) : given;
      row.bytes = f.bytes;
    });
  }

  /// The form as a body: fields without a name are left out; a new boundary when the current
  /// one occurs in a field.
  Uint8List _formBody() {
    // Unchanged fields: the captured body as it came, with the Content-Type it came with (one
    // the user typed is theirs).
    final orig = _formOrigBody;
    if (orig != null && !_formEdited) {
      final row = _ctRow();
      if (row == null) {
        _headers.add(_Row('Content-Type', _formOrigContentType, auto: _formOrigContentType));
      } else if (!row.typed && row.auto == multipartContentType(_boundary)) {
        // The form set it (after a trip to the raw body and back): the body's own goes instead.
        row.value.text = _formOrigContentType;
        row.auto = _formOrigContentType;
        row.enabled = true;
      }
      return orig;
    }
    final fields = _formFields();
    while (!boundaryFits(fields, _boundary)) {
      _boundary = randomBoundary();
    }
    _applyFormContentType();
    return buildMultipart(fields, _boundary);
  }

  String _fullUrl({bool variables = false}) => withQuery(_url.text.trim(), _query(variables: variables).join('&'));

  List<Header> _headersToSend() => [
        for (final r in _headers)
          if (r.enabled && r.name.text.trim().isNotEmpty) Header(name: r.name.text.trim(), value: r.value.text),
      ];

  /// The body to send. Before the headers are read: the form sets Content-Type with its boundary.
  Uint8List _bodyToSend() => _form ? _formBody() : composeBodyBytes(binary: _binary, text: _body.text, crlf: _crlf);

  /// A new request without an address: said, and nothing else is done with it.
  bool _noUrl() {
    if (!_fresh || _url.text.trim().isNotEmpty) return false;
    _snack(t.urlNeeded);
    _urlFocus.requestFocus();
    return true;
  }

  /// The request as the fields have it.
  ComposeRequest _request({required bool variables}) {
    // The body first: a changed form sets Content-Type with its new boundary.
    final body = _bodyToSend();
    return ComposeRequest(method: _method, url: _urlToSend(variables: variables), headers: _headersToSend(), body: body, http1Only: _http1);
  }

  /// The request as a collection keeps it: also with the rows that are switched off.
  CollectionRequest _requestToSave() {
    final r = _request(variables: true);
    return CollectionRequest(
      method: r.method,
      url: r.url,
      headers: [
        for (final h in _headers)
          if (h.name.text.trim().isNotEmpty) CollectionHeader(name: h.name.text.trim(), value: h.value.text, disabled: !h.enabled),
      ],
      queryOff: [
        for (final p in _params)
          if (!p.enabled && p.inQuery)
            if (p.query(variables: true) case (:final name, :final value)) Header(name: name, value: value ?? ''),
      ],
      body: r.body,
      http1Only: r.http1Only,
      files: false,
    );
  }

  /// The request as it was saved, with variables of the collection in the places of their values.
  void _take(CollectionRequest r) {
    final nameless = _params.where((p) => p.nameless).toList();
    _urlCame = r.url;
    _url.text = _urlBefore = r.url.split('?').first;
    _params
      ..clear()
      ..addAll(_queryRows(r.url, r.queryOff))
      ..addAll(nameless);
    final rows = [for (final h in _headers) if (h.name.text.trim().isNotEmpty) h].iterator;
    for (final h in r.headers) {
      // The encoding of a body that was left out has a row and is not among them.
      do {
        if (!rows.moveNext()) return;
      } while (rows.current.name.text.trim() != h.name);
      if (rows.current.value.text != h.value) rows.current.value.text = h.value;
    }
  }

  /// Whether the body of the captured request was not recorded whole; null when it is gone.
  Future<bool?> _sourceCut() async {
    if (widget.sourceId case final id?) {
      try {
        return (await core.getFlow(id: id))?.requestBodyTruncated;
      } catch (_) {}
    }
    return null;
  }

  /// What was known when the editor opened: the request may leave the list while it is open.
  late final Future<bool?> _cameCut;

  /// The captured body this request came with was not recorded whole, and nobody changed it.
  Future<bool> _cutBody(CollectionRequest r) async {
    if (widget.sourceId == null || r.body.isEmpty || !listEquals(r.body, widget.initial.body)) return false;
    return await _sourceCut() ?? await _cameCut ?? false;
  }

  /// Puts the request back into its collection, or asks for one when it is in none; from then on
  /// it is a request of that collection.
  Future<void> _save() async {
    if (_noUrl()) return;
    setState(() {
      _saving = true;
      _complete();
    });
    try {
      final request = _requestToSave();
      final state = _state();
      final CollectionPlace? place;
      final cut = await _cutBody(request);
      if (!mounted) return;
      final sent = cut ? withoutBody(request) : request;
      if (_place case final p?) {
        place = await updateInCollection(p, sent);
        _kept = state;
        if (mounted) _snack([t.collSaved, if (cut) t.collNoBodyN(1)].join(' · '));
      } else {
        final saved = await saveRequestToCollection(context, sent, cut: cut);
        place = saved?.place;
        if (saved != null) {
          _kept = state;
          if (mounted && (saved.request.url != sent.url || !listEquals(saved.request.headers, sent.headers))) {
            setState(() => _take(saved.request));
            _kept = _state();
          }
        }
      }
      if (place != null && mounted) setState(() => _place = place);
    } catch (e) {
      _snack(collectionErrorText(e));
      // Deleted in the meantime: it can be saved to another place.
      if (mounted && isCollectionGone(e)) setState(() => _place = null);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _send() async {
    if (_noUrl()) return;
    setState(() {
      _sending = true;
      // Not held any more, its copy is a request like any other.
      if (widget.held == null || _heldEnd != null) _complete();
    });
    try {
      var request = _request(variables: _place != null);
      final state = _state();
      if (_place case final p?) {
        try {
          request = await core.collectionResolve(id: p.collection, item: p.item, request: request);
        } catch (e) {
          _snack(collectionErrorText(e));
          if (mounted && isCollectionGone(e)) setState(() => _place = null);
          return;
        }
      }
      final source = widget.sourceId;
      final id = source == null
          ? await core.sendRequest(request: request)
          : await core.sendRequestFrom(request: request, source: source);
      if (!mounted) return;
      _kept = state;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => FlowDetailScreen(id: id)));
    } catch (e) {
      final error = coreErrorText(e);
      // Variables have values only in a collection, which this one is not in yet.
      final names = {if (_place == null && error.startsWith('URL')) for (final m in urlVariable.allMatches(_url.text)) m[0]!};
      _snack(names.isEmpty
          ? t.sendError(error)
          : t.collError('No value for: ${names.map((n) => n.substring(2, n.length - 2)).join(', ')}'));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// A decision on the held request. Ok closes the screen with what was done; Invalid keeps it
  /// open with the reason; the others (someone came first, the app left) turn the bar into
  /// "Send anyway" or "Send a copy".
  Future<void> _decide(InterceptDecision Function() make) async {
    final h = widget.held!;
    if (_deciding) return;
    setState(() => _deciding = _leaving = true);
    final d = make();
    DecideResult r;
    try {
      r = await capture.decideHeld(h.hid.toInt(), d);
    } catch (e) {
      r = const DecideResult(status: DecideStatus.notFound);
    }
    if (!mounted) return;
    switch (r.status) {
      // Still "deciding" while the screen closes: the list read after the decision must not
      // turn the bar into "no longer held" on the way out.
      case DecideStatus.ok:
        Navigator.of(context).pop(outcomeOfDecision(d));
      case DecideStatus.invalid:
        setState(() => _deciding = _leaving = false);
        _snack(t.heldInvalid(r.error ?? ''));
      default:
        setState(() {
          _deciding = _leaving = false;
          _heldEnd = r;
        });
        _readEnd();
    }
  }

  /// "+15 s": more time for the changes; the screen stays.
  Future<void> _extend() async {
    if (_deciding) return;
    setState(() => _deciding = true);
    DecideResult r;
    try {
      r = await capture.decideHeld(widget.held!.hid.toInt(), extendDecision());
    } catch (e) {
      r = const DecideResult(status: DecideStatus.notFound);
    }
    if (!mounted) return;
    setState(() {
      _deciding = false;
      if (r.status == DecideStatus.ok) {
        _liveDeadline = r.deadlineMs?.toInt() ?? _liveDeadline;
      } else {
        _heldEnd = r;
      }
    });
    _readEnd();
  }

  /// "Edit and let through": the request as the fields have it. The URL is the held one, byte
  /// for byte, unless it was edited (the core sends the original then); the body likewise for a
  /// binary body nobody cleared.
  EditedRequest _edited() {
    // The body first: a changed form sets Content-Type with its new boundary.
    final body = _bodyToSend();
    return EditedRequest(method: _method, url: _urlToSend(), headers: _headersToSend(), body: body);
  }

  Widget _heldBar(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final end = _heldEnd;
    if (end != null) {
      final gone = end.status == DecideStatus.gone;
      final text = gone ? t.heldOutcomeGone : (decideResultText(end) ?? t.heldNotHeld);
      return Material(
        key: const ValueKey('compose-held-end'),
        color: scheme.surfaceContainer,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(text, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
              if (gone) ...[
                const SizedBox(height: 4),
                Text(t.heldGoneText, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
              ] else if (_changed) ...[
                const SizedBox(height: 4),
                Text(t.heldEditsKept, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
              ],
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: SendButton(
                  key: const ValueKey('compose-held-send'),
                  onPressed: _send,
                  busy: _sending,
                  label: gone ? t.heldSendAnyway : t.heldSendCopy,
                ),
              ),
            ]),
          ),
        ),
      );
    }
    final busy = _deciding;
    return Material(
      key: const ValueKey('compose-held-bar'),
      color: scheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FilledButton.icon(
              key: const ValueKey('compose-held-edit'),
              onPressed: busy ? null : () => _decide(() => forwardDecision(_edited())),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(t.heldEditForward),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('compose-held-forward'),
                  onPressed: busy ? null : () => _decide(forwardDecision),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(t.heldForwardUnchanged, maxLines: 1)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Tooltip(
                  message: t.heldDropHint,
                  child: OutlinedButton(
                    key: const ValueKey('compose-held-drop'),
                    onPressed: busy ? null : () => _decide(() => dropDecision),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(t.heldDrop, maxLines: 1)),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  String? _header(String name) {
    for (final r in _headers) {
      if (r.enabled && r.name.text.trim().toLowerCase() == name) return r.value.text;
    }
    return null;
  }

  Future<void> _saveBinary() async {
    final bytes = _binary;
    if (bytes == null) return;
    final name = bodyFileName(
      disposition: _header('content-disposition'),
      url: _url.text.trim(),
      fallback: 'request',
      contentType: _header('content-type'),
    );
    try {
      final path = await Host.saveFile(name, bytes);
      _snack(t.savedTo(path));
    } catch (e) {
      debugPrint('saveFile: $e');
      _snack(t.bodyNotSaved);
    }
  }

  /// In place of the text field for a body that is not text: its size, that it goes out as
  /// it is, and the buttons to save it or clear it.
  Widget _binaryCard(BuildContext context, Uint8List bytes) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 8),
            child: Icon(Icons.memory, size: 18, color: scheme.outline),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.binaryBody(formatSize(bytes.length)), style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(t.binaryBodySent, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            ]),
          ),
        ]),
        Wrap(alignment: WrapAlignment.end, spacing: 4, children: [
          TextButton.icon(onPressed: _saveBinary, icon: const Icon(Icons.download, size: 18), label: Text(t.saveAsFile)),
          TextButton.icon(
            onPressed: () => setState(() => _binary = null),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: Text(t.clear),
          ),
        ]),
      ]),
    );
  }

  /// The multipart form: a row per field, a file field with its file's name, type and size.
  Widget _formEditor(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final nameStyle = _nameStyle(theme);
    Widget nameField(_FormRow r) =>
        TextField(
          controller: r.name,
          style: nameStyle,
          autocorrect: false,
          decoration: InputDecoration(isDense: true, hintText: t.name, hintStyle: mono),
        );
    Widget remove(_FormRow r) => IconButton(
          icon: const Icon(Icons.close, size: 18),
          tooltip: t.formRemoveField,
          onPressed: () => setState(() => _fields.remove(r)),
        );
    Widget fileRow(_FormRow r) {
      final bytes = r.bytes;
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(10, 2, 0, 4),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Icon(Icons.attach_file, size: 18, color: scheme.outline),
            ),
            Expanded(child: nameField(r)),
            remove(r),
          ]),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  bytes == null ? t.formNoFile : (r.filename ?? t.formUnnamedFile),
                  style: theme.textTheme.bodyMedium?.copyWith(fontFamily: mono.fontFamily),
                  overflow: TextOverflow.ellipsis,
                ),
                if (bytes != null)
                  Text(
                    '${r.contentType ?? 'application/octet-stream'} · ${formatSize(bytes.length)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
              ]),
            ),
            IconButton(
              icon: const Icon(Icons.upload_file, size: 20),
              tooltip: bytes == null ? t.pickFile : t.replaceFile,
              onPressed: () => _pickField(r),
            ),
            if (bytes != null)
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                tooltip: t.removeFile,
                onPressed: () => setState(() {
                  r.bytes = null;
                  r.filename = null;
                  r.contentType = null;
                }),
              ),
          ]),
        ]),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_fields.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(t.formEmpty, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        ),
      for (final r in _fields)
        if (r.isFile)
          fileRow(r)
        else
          _Named(
            key: ObjectKey(r),
            name: r.name,
            value: r.value,
            nameless: () => r.name.text.isEmpty && r.value.text.isNotEmpty,
            row: _FieldRow(
              name: _Cell(controller: r.name, hint: t.name, style: nameStyle),
              value: _Cell(controller: r.value, hint: t.value, style: _code, last: true, multiline: true),
              remove: remove(r),
            ),
          ),
      Wrap(spacing: 4, children: [
        _RowButton(
          onPressed: () => setState(() => _fields.add(_FormRow.text('', ''))),
          icon: Icons.add,
          label: t.formTextField,
        ),
        _RowButton(
          onPressed: () {
            final r = _FormRow.file('');
            setState(() => _fields.add(r));
            _pickField(r);
          },
          icon: Icons.attach_file,
          label: t.formFileField,
        ),
      ]),
    ]);
  }

  /// Names in the colour the viewer shows them in.
  TextStyle _nameStyle(ThemeData theme) => _code.copyWith(color: CodeStyles.of(theme.look).colors.key);

  Widget _cell(TextEditingController controller, String hint, TextStyle style, {bool last = false}) => _Cell(
        controller: controller,
        hint: hint,
        style: style,
        last: last,
        // The body is coloured by Content-Type, which may be the row being typed.
        onChanged: () {
          if (_bodyTypeShown != null && _bodyTypeShown != (_header('content-type') ?? '')) setState(() {});
        },
      );

  Widget _rows(List<_Row> rows) => Column(children: [
        for (final r in rows)
          _Named(
            key: ObjectKey(r),
            name: r.name,
            value: r.value,
            nameless: () => r.nameless,
            row: _FieldRow(
              off: !r.enabled,
              leading: Checkbox(value: r.enabled, onChanged: (v) => setState(() => r.enabled = v ?? true), visualDensity: VisualDensity.compact),
              name: _cell(r.name, t.name, _nameStyle(Theme.of(context))),
              value: _cell(r.value, t.value, _code, last: true),
              remove: IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => rows.remove(r))),
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: _RowButton(icon: Icons.add, label: t.addRow, onPressed: () => setState(() => rows.add(_Row('', '')))),
        ),
      ]);

  /// The margin of the cards, and so of everything else on the screen.
  static const _edge = 10.0;

  /// The method at the start of the address, in its frame.
  Widget _methodButton(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    TextStyle style(String m) => _code.copyWith(color: methodColor(context, m), fontWeight: FontWeight.w700);
    return PopupMenuButton<String>(
      key: const ValueKey('compose-method'),
      tooltip: t.fMethod,
      initialValue: _method,
      onSelected: (v) => setState(() => _method = v),
      itemBuilder: (context) => [for (final m in _methods) PopupMenuItem(value: m, child: Text(m, style: style(m)))],
      child: Container(
        margin: const EdgeInsetsDirectional.only(end: 8),
        padding: const EdgeInsetsDirectional.only(start: 12, end: 6),
        constraints: BoxConstraints(minHeight: 48, maxWidth: MediaQuery.sizeOf(context).width * 0.4),
        decoration: BoxDecoration(border: BorderDirectional(end: BorderSide(color: scheme.outlineVariant))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: Text(_method, maxLines: 1, overflow: TextOverflow.ellipsis, style: style(_method))),
          Icon(Icons.arrow_drop_down, color: scheme.onSurfaceVariant),
        ]),
      ),
    );
  }

  /// The time left: the deadline as the held list has it now (moved on by +15 s from the web
  /// page or the phone), else as it was when this screen opened.
  Widget _heldRing(HeldDetail held) {
    final live = capture.heldForFlow(held.flowId.toInt());
    final deadline = live?.hid == held.hid ? live!.deadlineMs.toInt() : (_liveDeadline ?? held.deadlineMs.toInt());
    return HeldClock(
      deadlineMs: deadline,
      builder: (context, left) => HeldRing(
        key: const ValueKey('compose-held-ring'),
        remainingMs: left,
        totalMs: math.max(1, deadline - held.createdMs.toInt()),
        size: 28,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final held = widget.held;
    return LeaveGuard(changed: () => !_leaving && _changed, child: HidingScaffold(
      bottomNavigationBar: held == null ? null : _heldBar(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: held == null
            ? switch (_place) {
                // There is little room beside the buttons, and a name may be long.
                final p? when !p.autoName =>
                  Text(p.name, maxLines: 2, softWrap: true, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                // Shrunk to one line it could not be read in large text.
                _ when MediaQuery.textScalerOf(context).scale(10) > 13 =>
                  Text(_fresh ? t.newRequest : t.composer, maxLines: 2, softWrap: true, style: Theme.of(context).textTheme.titleMedium),
                _ => FittedBox(fit: BoxFit.scaleDown, child: Text(_fresh ? t.newRequest : t.composer)),
              }
            : Row(children: [
                Flexible(child: Text(t.heldBadge, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 12),
                if (_heldEnd == null) _heldRing(held),
              ]),
        actions: [
          if (held != null && _heldEnd == null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Tooltip(
                message: t.heldExtendHint,
                child: TextButton.icon(
                  key: const ValueKey('compose-held-extend'),
                  onPressed: _deciding ? null : _extend,
                  icon: const Icon(Icons.more_time_rounded),
                  label: Text(t.heldExtend(heldExtendSeconds)),
                ),
              ),
            ),
          // A held request is decided from the bar below; Send is for a request of its own.
          if (held == null) ...[
            IconButton(
              key: const ValueKey('compose-save'),
              tooltip: _place == null ? t.collSaveTo : t.interceptSave,
              visualDensity: VisualDensity.standard,
              icon: const Icon(Icons.save_outlined),
              onPressed: _saving ? null : _save,
            ),
            const SizedBox(width: 4),
            Padding(
              // Its edge is that of the cards.
              padding: const EdgeInsets.only(right: _edge),
              // In large text it gives way rather than push out the way back, Save and the title.
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: math.max(120, MediaQuery.sizeOf(context).width - 200)),
                child: FittedBox(fit: BoxFit.scaleDown, child: SendButton(onPressed: _send, busy: _sending, label: t.send)),
              ),
            ),
          ],
        ],
      ),
      body: (context) => ListView(padding: held == null ? clearOfBars(context, const EdgeInsets.only(bottom: 32)) : clearOfHeader(context, const EdgeInsets.only(bottom: 32)), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(_edge, 10, _edge, 6),
          child: TextField(
            controller: _url,
            style: _code,
            maxLines: 3,
            minLines: 1,
            focusNode: _urlFocus,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.url,
            onChanged: _onUrl,
            decoration: InputDecoration(
              isDense: true,
              visualDensity: VisualDensity.standard,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.md)),
              hintText: 'https://',
              prefixIconConstraints: const BoxConstraints(minHeight: 48),
              prefixIcon: _methodButton(context),
            ),
          ),
        ),
        if (_fresh)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _edge),
              child: TextButton.icon(
                key: const ValueKey('compose-import-curl'),
                onPressed: _importCurl,
                icon: const Icon(Icons.content_paste_go, size: 18),
                label: Text(t.importCurl),
              ),
            ),
          ),
        Section(title: t.params, count: _params.length, child: _rows(_params)),
        Section(title: t.headers(_headers.length).split(' (').first, count: _headers.length, child: _rows(_headers)),
        Section(
          title: t.body,
          trailing: _binary != null || _form
              ? null
              : FormatJsonButton(body: _body),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: [
                    for (final (form, name) in [(false, t.bodyModeRaw), (true, t.bodyModeMultipart)])
                      ButtonSegment(value: form, label: FittedBox(fit: BoxFit.scaleDown, child: Text(name, maxLines: 1, softWrap: false))),
                  ],
                  selected: {_form},
                  onSelectionChanged: (s) => _setMode(s.first),
                ),
                if (!_form)
                  _RowButton(onPressed: _pickBody, icon: Icons.upload_file, label: t.pickFile),
              ],
            ),
            const SizedBox(height: 4),
            // The collection only names its files.
            if (widget.saved?.files ?? false)
              Padding(
                key: const ValueKey('compose-files-note'),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.info_outline, size: 18, color: warnColor(context)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t.collFiles, style: Theme.of(context).textTheme.bodySmall)),
                ]),
              ),
            if (_form)
              _formEditor(context)
            else if (_binary != null)
              _binaryCard(context, _binary!)
            else
              TextField(
                controller: _body,
                style: _code,
                maxLines: null,
                minLines: 6,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.base)),
                  hintText: t.bodyHint,
                ),
              ),
          ]),
        ),
        // A rare choice, so it is last. A held request goes out on the app's own connection.
        if (held == null || _heldEnd != null)
          Card(
            margin: const EdgeInsets.fromLTRB(_edge, 6, _edge, 4),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              title: Text(t.http1Only),
              value: _http1,
              onChanged: (v) => setState(() => _http1 = v),
            ),
          ),
      ]),
    ));
  }
}
