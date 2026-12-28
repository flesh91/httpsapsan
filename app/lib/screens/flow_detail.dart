import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' as frb;

import '../base64_tool.dart';
import '../body_doc.dart';
import '../body_file.dart';
import '../flow_actions.dart';
import '../format.dart';
import '../host.dart';
import '../json_text.dart';
import '../l10n.dart';
import '../main.dart';
import '../root.dart';
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart';
import '../syntax.dart';
import '../widgets/body_search.dart';
import '../widgets/code_view.dart';
import '../widgets/common.dart';
import '../widgets/highlight.dart';
import '../widgets/json_tree.dart';
import '../widgets/kv_value.dart';
import '../protobuf.dart';
import '../widgets/xml.dart';
import '../intercept.dart';
import '../widgets/held.dart';
import '../widgets/send_button.dart';
import 'base64.dart';
import 'compose.dart';
import 'home.dart';
import 'intercept.dart' show interceptColor;
import 'mocks.dart';
import '../mock.dart';

class FlowDetailScreen extends StatefulWidget {
  const FlowDetailScreen({super.key, required this.id, this.editHeld, this.repeated = false});
  final int id;

  /// Opened by "Repeat" of another request: the second of two quick taps lands on the "Repeat" of
  /// this screen, which sends nothing for a moment.
  final bool repeated;

  /// Opens the editor of this held request at once (Edit in its notification).
  final int? editHeld;

  /// When the request [id] is the screen shown now: stays there, with the editor of [editHeld]
  /// over it if asked. False when another screen is shown.
  static bool showOpen(int id, {int? editHeld}) {
    final open = _FlowDetailScreenState._shown.where((s) => s.widget.id == id && (ModalRoute.of(s.context)?.isCurrent ?? false));
    if (open.isEmpty) return false;
    if (editHeld != null) open.first._edit(editHeld);
    return true;
  }

  @override
  State<FlowDetailScreen> createState() => _FlowDetailScreenState();
}

/// What came of this screen's held request, as far as the screen knows: our own decision (Ok),
/// or what the core said when someone else came first.
typedef _Resolved = ({HoldOutcome? outcome, DecidedBy? by, bool mine});

class _FlowDetailScreenState extends State<FlowDetailScreen> {
  static final _shown = <_FlowDetailScreenState>{};

  FlowDetail? _detail;
  Timer? _poll;

  /// Runs while a tap on "Repeat" is still one of the screen before.
  Timer? _justOpened;

  /// The request was held while this screen was open: once it is not, the bar says what came of it.
  bool _wasHeld = false;
  _Resolved? _resolved;
  bool _deciding = false;

  /// The held request as the capture's list last had it (id and deadline), to notice a change.
  String? _heldKey;

  @override
  void initState() {
    super.initState();
    _load();
    // Keep refreshing while the flow is still running (streams, WebSocket, a replay in flight).
    _poll = Timer.periodic(const Duration(milliseconds: 700), (_) {
      if (_detail == null || _detail!.summary.state == 'active') _load();
    });
    if (widget.repeated) _justOpened = Timer(const Duration(milliseconds: 700), () {});
    _heldKey = _heldKeyNow();
    _shown.add(this);
    capture.addListener(_onCapture);
    if (widget.editHeld case final hid?) WidgetsBinding.instance.addPostFrameCallback((_) => _edit(hid));
  }

  @override
  void dispose() {
    _shown.remove(this);
    capture.removeListener(_onCapture);
    _poll?.cancel();
    _justOpened?.cancel();
    super.dispose();
  }

  String? _heldKeyNow() {
    final h = capture.heldForFlow(widget.id);
    return h == null ? null : '${h.hid}:${h.deadlineMs}';
  }

  /// The held list changed: a decision from the web page, the timer, the app leaving, +15 s.
  void _onCapture() {
    if (!mounted) return;
    final key = _heldKeyNow();
    if (key == _heldKey) return;
    final gone = _heldKey != null && key == null;
    _heldKey = key;
    setState(() {});
    if (gone) _load();
  }

  Future<void> _load() async {
    final d = await core.getFlow(id: widget.id);
    if (!mounted || d == null) return;
    final old = _detail?.summary;
    final n = d.summary;
    // Rebuild only when something visible changed: polling must not repaint the tabs.
    if (old != null &&
        old.state == n.state &&
        old.status == n.status &&
        old.responseSize == n.responseSize &&
        old.requestSize == n.requestSize &&
        old.pinned == n.pinned &&
        old.hold?.hid == n.hold?.hid &&
        old.hold?.deadlineMs == n.hold?.deadlineMs &&
        _detail!.intercept?.outcome == d.intercept?.outcome &&
        _detail!.wsMessages.length == d.wsMessages.length) {
      return;
    }
    setState(() => _detail = d);
  }

  // ---------------------------------------------------------------- held

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), persist: false));
  }

  /// What a result says for the bar: Ok is ours, the others are someone else's or nobody's.
  void _apply(DecideResult r, InterceptDecision d) {
    switch (r.status) {
      case DecideStatus.ok:
        if (d.kind != DecisionKind.extend) _resolved = (outcome: outcomeOfDecision(d), by: DecidedBy.phone, mine: true);
      case DecideStatus.alreadyDecided:
        _resolved = (outcome: r.outcome, by: r.decidedBy, mine: false);
      case DecideStatus.gone:
        _resolved = (outcome: HoldOutcome.clientGone, by: r.decidedBy, mine: false);
      case DecideStatus.invalid:
        _snack(t.heldInvalid(r.error ?? ''));
      case DecideStatus.notFound:
        _resolved = (outcome: null, by: null, mine: false);
    }
  }

  Future<void> _decide(int hid, InterceptDecision d) async {
    if (_deciding) return;
    setState(() => _deciding = true);
    DecideResult r;
    try {
      r = await capture.decideHeld(hid, d);
    } catch (e) {
      r = const DecideResult(status: DecideStatus.notFound);
      _snack(coreErrorText(e));
    }
    if (!mounted) return;
    setState(() {
      _deciding = false;
      _apply(r, d);
    });
    _load();
  }

  Future<void> _skip(int hid, String host, String? path) async {
    if (_deciding) return;
    setState(() => _deciding = true);
    final r = await skipFromUi(context, hid: hid, host: host, path: path);
    if (!mounted) return;
    setState(() {
      _deciding = false;
      _apply(r, forwardDecision());
    });
    _load();
  }

  /// The held request in full (its body from the hold's own buffer); null when it is no longer
  /// held, and the bar then says so.
  Future<HeldDetail?> _heldDetail(int hid) async {
    try {
      final hd = await core.interceptHeldDetail(hid: hid);
      capture.noteServerNow(hd.serverNowMs.toInt());
      return hd;
    } catch (_) {
      if (mounted) setState(() => _resolved ??= (outcome: null, by: null, mine: false));
      _load();
      return null;
    }
  }

  /// "Edit": the composer with the held request; what it decided comes back.
  Future<void> _edit(int hid) async {
    final hd = await _heldDetail(hid);
    if (hd == null || !mounted) {
      _snack(t.heldNotHeld);
      return;
    }
    final outcome = await Navigator.of(context)
        .push<HoldOutcome>(MaterialPageRoute(builder: (_) => ComposeScreen.held(held: hd)));
    if (!mounted) return;
    if (outcome != null) setState(() => _resolved = (outcome: outcome, by: DecidedBy.phone, mine: true));
    _load();
  }

  /// A copy for the composer, sent as a new request: the held body in full while it is held.
  Future<void> _copyToComposer(int? hid) async {
    final hd = hid == null ? null : await _heldDetail(hid);
    if (!mounted) return;
    if (hd == null) {
      await editAndSend(context, widget.id);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ComposeScreen(initial: composeOfHeld(hd), sourceId: widget.id),
      ),
    );
  }

  /// The bar under the request: decisions while it is held, then what came of it.
  Widget? _holdBar(FlowDetail d) {
    final s = d.summary;
    final item = capture.heldForFlow(widget.id);
    final active = _resolved == null && (item != null || (s.hold != null && d.intercept == null));
    if (active) {
      _wasHeld = true;
      final hid = item?.hid.toInt() ?? s.hold!.hid.toInt();
      final deadline = item?.deadlineMs.toInt() ?? s.hold!.deadlineMs.toInt();
      final total = item != null ? heldTotalMs(item) : capture.settings.interceptTimeoutS * 1000;
      return HoldDecisionBar(
        deadlineMs: deadline,
        totalMs: total,
        autoAction: item?.autoAction ?? s.hold!.autoAction,
        busy: _deciding,
        onForward: () => _decide(hid, forwardDecision()),
        onEdit: () => _edit(hid),
        onDrop: () => _decide(hid, dropDecision),
        onAbort: () => _decide(hid, abortDecision),
        onExtend: () => _decide(hid, extendDecision()),
        onSkipHost: () => _skip(hid, item?.host ?? s.host, null),
        onSkipPath: canSkipPath(urlPath(item?.url ?? d.url))
            ? () => _skip(hid, item?.host ?? s.host, urlPath(item?.url ?? d.url))
            : null,
        onCopy: () => _copyToComposer(hid),
      );
    }
    final trace = d.intercept;
    final traced = trace != null && heldOutcomeText(trace.outcome) != null;
    if (!_wasHeld && !(traced && trace.outcome == HoldOutcome.clientGone)) return null;
    // The core's record wins once it is there: it knows who decided.
    final outcome = traced ? trace.outcome : _resolved?.outcome;
    final mine = _resolved?.mine == true && (!traced || trace.decidedBy == DecidedBy.phone);
    return HoldResolvedBar(
      outcome: outcome,
      status: trace?.syntheticStatus,
      by: mine ? null : (traced ? trace.decidedBy : _resolved?.by),
      onSendAnyway: _sendingAnyway ? null : () => _sendAnyway(d),
      onCopy: () => editAndSend(context, widget.id),
    );
  }

  /// "Send anyway" is on its way: a second tap does not send it twice.
  bool _sendingAnyway = false;

  /// "Send anyway" for a request the app no longer waits for: sent again from its record. A body
  /// cut at the capture limit is said first (the hold's full copy is gone with the app), and the
  /// user picks between sending it cut and not sending.
  Future<void> _sendAnyway(FlowDetail d) async {
    if (_sendingAnyway) return;
    setState(() => _sendingAnyway = true);
    try {
      if (d.requestBodyTruncated) {
        final go = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            key: const ValueKey('hold-truncated'),
            title: Text(t.heldTruncatedTitle),
            content: Text(t.heldTruncatedText),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(t.cancel)),
              FilledButton(
                key: const ValueKey('hold-send-truncated'),
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(t.heldSendTruncated),
              ),
            ],
          ),
        );
        if (go != true || !mounted) return;
      }
      await replayFlow(context, widget.id);
    } finally {
      if (mounted) setState(() => _sendingAnyway = false);
    }
  }

  Future<void> _saveHar() async {
    try {
      final har = await core.exportHar(ids: frb.Int64List.fromList([widget.id]));
      final path = await Host.saveFile('flow-${widget.id < 0 ? 'saved${-widget.id}' : widget.id}.har', Uint8List.fromList(utf8.encode(har)));
      _snack(t.savedTo(path));
    } catch (e) {
      _snack(coreErrorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    if (d == null) return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    final s = d.summary;
    final http = s.method.isNotEmpty;
    final ws = d.wsMessages.isNotEmpty || s.protocol == 'WebSocket';
    final scaffold = Scaffold(
      bottomNavigationBar: http ? _holdBar(d) : null,
      appBar: AppBar(
        titleSpacing: 0,
        title: FlowTitle(app: s.app, otherwise: http ? t.request : t.connection),
        // The head continues the bar below it: no line between them, no tint on scrolling.
        shape: const Border(),
        notificationPredicate: (_) => false,
        actions: [
          // The copy kept with a saved finding is in no list to pin it in.
          if (widget.id >= 0) IconButton(
            tooltip: s.pinned ? t.unpin : t.pin,
            icon: Icon(s.pinned ? Icons.push_pin : Icons.push_pin_outlined),
            onPressed: () async {
              await capture.pin(widget.id, !s.pinned);
              _load();
            },
          ),
          if (http) ...[
            ValueListenableBuilder(
              valueListenable: replaying,
              builder: (context, ids, _) => ids.contains(widget.id)
                  ? IconButton(
                      tooltip: t.sending,
                      icon: const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      onPressed: null,
                    )
                  : GestureDetector(
                      onLongPress: () async {
                        final n = await pickReplayCount(context);
                        if (n != null && context.mounted) replayFlowTimes(context, widget.id, n);
                      },
                      child: IconButton(
                        tooltip: t.replay,
                        icon: const Icon(Icons.replay),
                        onPressed: () {
                          if (!(_justOpened?.isActive ?? false)) replayFlow(context, widget.id);
                        },
                      ),
                    ),
            ),
            IconButton(tooltip: t.editAndSend, icon: const Icon(Icons.edit_note), onPressed: () => editAndSend(context, widget.id)),
          ],
          // Every flow has something here (Delete), so the menu never opens empty; a copy is always HTTP.
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'replayN':
                  final n = await pickReplayCount(context);
                  if (n != null && context.mounted) replayFlowTimes(context, widget.id, n);
                case 'base64':
                  openBase64(context);
                case 'curl':
                  copyCurl(context, widget.id);
                case 'har':
                  _saveHar();
                case 'mock':
                  createMockFromFlow(context, widget.id);
                case 'delete':
                  final nav = Navigator.of(context);
                  await capture.delete(widget.id);
                  nav.pop();
              }
            },
            itemBuilder: (_) => [
              if (http) PopupMenuItem(value: 'replayN', child: Text(t.replayTimes)),
              if (http) PopupMenuItem(value: 'curl', child: Text(t.copyCurl)),
              const PopupMenuItem(value: 'base64', child: Text('Base64')),
              if (http) PopupMenuItem(value: 'har', child: Text(t.saveHar)),
              // From the whole response once it has ended; from the request alone without one.
              if (http && (s.status == null || s.state != 'active') && !ws)
                PopupMenuItem(
                  key: const ValueKey('flow-create-mock'),
                  value: 'mock',
                  child: Text(s.status == null ? t.mockFromRequest : t.mockFromResponse),
                ),
              if (widget.id >= 0) PopupMenuItem(value: 'delete', child: Text(t.deleteRequest)),
            ],
          ),
        ],
      ),
      body: FlowDetailFrame(
        detail: d,
        tabs: http
            ? [
                Tab(text: t.request),
                Tab(text: t.response),
                if (ws) Tab(text: t.messages(d.wsMessages.length)),
              ]
            : null,
        // A connection without HTTP has nothing to split into tabs: only why.
        body: http
            ? TabBarView(children: [
                _KeptTab(child: _RequestTab(detail: d, id: widget.id)),
                _KeptTab(child: _ResponseTab(detail: d, id: widget.id)),
                if (ws) _KeptTab(child: _WsMessages(messages: d.wsMessages)),
              ])
            : _NotDecrypted(detail: d),
      ),
    );
    if (!http) return scaffold;
    // Opens on the response (the frames of a WebSocket), as the web view does; a held request on
    // itself: there is no response yet, and the decision is about it. Keyed by the WebSocket, so a
    // flow that turns into one (the upgrade answered) opens its frames; not by the hold, so the
    // tab stays where it is once decided.
    return DefaultTabController(
      key: ValueKey(ws),
      length: ws ? 3 : 2,
      initialIndex: ws ? 2 : (s.hold != null || capture.heldForFlow(widget.id) != null ? 0 : 1),
      child: scaffold,
    );
  }
}

/// A tab that stays as it was left (the mode of the body, its search, what is folded, the place
/// in the list) while another one is shown.
class _KeptTab extends StatefulWidget {
  const _KeptTab({required this.child});
  final Widget child;

  @override
  State<_KeptTab> createState() => _KeptTabState();
}

class _KeptTabState extends State<_KeptTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// The screen under the app bar: the head ([FlowHeader] and the tabs) on the app bar's colour,
/// then [body] in the rest. The head is sized by its content (a long error, a large font) but
/// never takes more than [headShare] of the height: past that it scrolls, so the tabs and their
/// content always stay on screen, in landscape too.
class FlowDetailFrame extends StatelessWidget {
  const FlowDetailFrame({super.key, required this.detail, required this.body, this.tabs});
  final FlowDetail detail;
  final Widget body;

  /// The tabs under the header, or none (a connection without HTTP).
  final List<Widget>? tabs;

  /// The largest part of the height the header may take.
  static const headShare = 0.45;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bar = theme.appBarTheme;
    return LayoutBuilder(builder: (context, box) {
      final maxHead = box.maxHeight.isFinite ? box.maxHeight * headShare : double.infinity;
      // A Material, not a decoration: the tabs' ink has to show on it.
      final head = Material(
        color: bar.backgroundColor ?? theme.colorScheme.surface,
        shape: bar.shape ?? const Border(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHead),
            child: _HeadScroll(child: FlowHeader(detail: detail)),
          ),
          Divider(height: 1, thickness: 1, color: theme.colorScheme.outlineVariant),
          if (tabs != null) TabBar(tabs: tabs!),
        ]),
      );
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        head,
        Expanded(child: body),
      ]);
    });
  }
}

/// An address in the code colours: the scheme (green with TLS, amber without), the host in bold,
/// the path, and the query as in the parameters table. [url] may be a bare "host:port". Zero-width
/// spaces let a long one go on to the next line after a dot of the host, '?' and '&', not inside a
/// word.
TextSpan urlSpan(BuildContext context, String url) {
  final theme = Theme.of(context);
  final c = CodeColors(theme.look);
  final tones = tonesOf(context);
  final m = RegExp(r'^(?:([a-zA-Z][a-zA-Z0-9+.-]*)(://))?([^/?#]*)([^?#]*)(.*)$', dotAll: true).firstMatch(url)!;
  final secure = const {'https', 'wss'}.contains(m[1]?.toLowerCase());
  final port = RegExp(r':\d+$').firstMatch(m[3]!)?[0] ?? '';
  final punct = TextStyle(color: c.punct);
  final query = m[5]!;
  return TextSpan(style: plain.copyWith(fontSize: 13, height: 1.4), children: [
    if (m[1] != null) ...[
      TextSpan(text: m[1], style: TextStyle(color: (secure ? tones.success : tones.warning).fg)),
      TextSpan(text: m[2], style: punct),
    ],
    TextSpan(
      text: m[3]!.substring(0, m[3]!.length - port.length).replaceAll('.', '.\u200B'),
      style: TextStyle(color: c.key, fontWeight: FontWeight.w700),
    ),
    if (port.isNotEmpty) TextSpan(text: port, style: TextStyle(color: c.number)),
    if (m[4]!.isNotEmpty) TextSpan(text: m[4], style: TextStyle(color: c.string)),
    if (query.isNotEmpty) ...[
      TextSpan(text: '${query[0]}\u200B', style: punct),
      for (final (i, part) in query.substring(1).split('&').indexed) ...[
        if (i > 0) TextSpan(text: '&\u200B', style: punct),
        TextSpan(text: part.split('=').first, style: TextStyle(color: c.key)),
        if (part.contains('=')) ...[
          TextSpan(text: '=', style: punct),
          TextSpan(
            text: part.substring(part.indexOf('=') + 1),
            style: TextStyle(color: valueColor(part.substring(part.indexOf('=') + 1), c)),
          ),
        ],
      ],
    ],
  ]);
}

/// The title of the screen: the app the request is from, with its icon. Beside the buttons of a
/// narrow phone little room is left: a name that does not fit gets smaller, then goes on to a
/// second line, and only then is cut.
class FlowTitle extends StatelessWidget {
  const FlowTitle({super.key, required this.app, required this.otherwise});
  final AppInfo? app;

  /// The title when the app is not known.
  final String otherwise;

  static const _smallest = 14.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final name = app?.label ?? otherwise;
        final style = DefaultTextStyle.of(context).style.copyWith(fontWeight: FontWeight.w600);
        final full = style.fontSize ?? 22;
        final p = TextPainter(
          text: TextSpan(text: name, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final width = p.width + 1;
        p.dispose();
        final roomy = width <= box.maxWidth - (app == null ? 0 : 38);
        final icon = roomy ? 28.0 : 24.0, gap = roomy ? 10.0 : 6.0;
        final fit = full * (box.maxWidth - (app == null ? 0 : icon + gap)) / width;
        return Row(children: [
          if (app case final app?) ...[AppIcon(package: app.package, size: icon), SizedBox(width: gap)],
          Flexible(
            child: Text(
              name,
              maxLines: roomy || fit >= _smallest ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: roomy ? null : math.max(_smallest, fit), height: roomy ? null : 1.15),
            ),
          ),
        ]);
      });
}

/// What the request was and how it went, always visible above the tabs: method and status with
/// the duration and size, then the whole address ([_Path]) with a button to copy it, and the error
/// in red. The app is the screen's title; the connection is a section of the Request tab
/// ([ConnectionSection]).
class FlowHeader extends StatelessWidget {
  const FlowHeader({super.key, required this.detail});
  final FlowDetail detail;

  @override
  Widget build(BuildContext context) {
    final d = detail;
    final s = d.summary;
    final hc = HeaderColors.of(context);
    final http = s.method.isNotEmpty;
    final reason = (d.responseReason ?? '').trim();
    // A response cut off on the way still had a status.
    final statusText = s.state == 'error' ? [if (s.status != null) '${s.status}', t.error].join(' · ') : (s.status == null ? '···' : '${s.status}${reason.isEmpty ? '' : ' $reason'}');
    // A connection without a request has only its address.
    final fullUrl = d.url.isNotEmpty ? d.url : (http ? '${s.scheme}://${s.host}:${s.port}' : '${s.host}:${s.port}');
    // Tokens in the query are hidden here as in the parameters table; copying gives them whole.
    final url = maskUrlSecrets(fullUrl) ?? fullUrl;
    final cost = [
      if (s.durationMs != null) formatDuration(s.durationMs!.toInt()),
      formatSize((s.responseSize > 0 ? s.responseSize : s.requestSize).toInt()),
    ].join(' · ');
    void copy() {
      Clipboard.setData(ClipboardData(text: fullUrl));
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(t.copied(http ? 'URL' : t.address)), duration: const Duration(seconds: 1)));
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Wrap(spacing: 6, runSpacing: 4, children: [
              // A connection without HTTP is named by its protocol where the method would be.
              if (http)
                Pill(s.method, tone: methodTone(context, s.method), minWidth: 44)
              else
                Pill(t.protocolName(s.protocol), color: hc.muted, filled: false),
              // Held by intercept: waiting for a decision, not for the server.
              if (s.hold != null)
                Pill(t.heldBadge, color: interceptColor(context))
              else if (http || s.state == 'error')
                Pill(statusText, tone: statusTone(context, s.status, s.state), minWidth: 40),
              if (s.tag == 'replay') Pill(t.replayTag, color: hc.accent),
              if (mockTag(s.mock) case final tag?) Pill(tag, color: mockColor(context)),
              if (s.state == 'active') Pill(t.live, color: hc.accent),
            ]),
          ),
          const SizedBox(width: 8),
          // Large text: at most a third of the screen, so the pills keep their room.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.36),
            child: Text(cost, maxLines: 1, overflow: TextOverflow.ellipsis, style: plain.copyWith(fontSize: 12, color: hc.muted)),
          ),
        ]),
        const SizedBox(height: 8),
        _Path(
          color: hc.muted,
          text: urlSpan(context, url),
          copyHint: http ? t.copyUrl : t.copyAddress,
          onCopy: copy,
        ),
        if (s.error != null) _ErrorLine(text: t.flowError(s.error!)),
      ]),
    );
  }
}

/// The connection the flow went over: closed, its protocol and whether it had TLS; open, a row
/// each, only what the rest of the screen does not say already.
class ConnectionSection extends StatelessWidget {
  const ConnectionSection({super.key, required this.detail, this.initiallyOpen = false});
  final FlowDetail detail;
  final bool initiallyOpen;

  static String _date(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${formatTime(ms)}';
  }

  @override
  Widget build(BuildContext context) {
    final d = detail;
    final s = d.summary;
    // The core has "HTTP/2.0" for the protocol it calls HTTP/2.
    final ver = d.httpVersion.replaceFirst(RegExp(r'(?<=^HTTP/[23])\.0$'), '');
    final name = t.protocolName(s.protocol);
    final proto = ver.isNotEmpty && ver != s.protocol ? '$name · $ver' : (ver.isNotEmpty ? ver : name);
    final tls = d.tlsSni != null || d.tlsAlpn != null || s.scheme == 'https' || s.scheme == 'wss' || s.protocol == 'TLS tunnel';
    final app = s.app;
    return Section(
      title: t.connection,
      initiallyOpen: initiallyOpen,
      trailing: Padding(
        padding: const EdgeInsets.only(left: 8, right: 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            [if (proto.isNotEmpty) proto, if (s.method.isNotEmpty) tls ? d.tlsVersion ?? 'TLS' : t.noTls].join(' · '),
            maxLines: 1,
            style: plain.copyWith(fontSize: 12, color: Theme.of(context).colorScheme.outline),
          ),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        KeyValueTable(rows: [
        if (app != null) (t.app, app.package.startsWith('uid:') ? '${app.label} (uid ${app.uid})' : '${app.label}\n${app.package} (uid ${app.uid})'),
        if (d.serverAddr.isNotEmpty) (t.server, d.serverAddr),
        if (d.clientAddr.isNotEmpty) (t.client, d.clientAddr),
        if (d.tlsVersion case final version?) ('TLS', [version, ?d.tlsCipher].join('\n')),
        if (d.tlsSni case final sni?) ('SNI', sni),
        if (d.tlsAlpn case final alpn?) ('ALPN', alpn),
        (t.started, _date(s.startedMs.toInt())),
        (t.sent, t.bytes(s.requestSize.toInt())),
        (t.received, t.bytes(s.responseSize.toInt())),
        ]),
        if (d.timings case final timings?) TimingBars(timings: timings),
      ]),
    );
  }
}

/// How long each step of the request took: a row a step, its bar where the step stood in the whole.
/// Steps that were not there (a connection already open, no TLS) have no row.
class TimingBars extends StatelessWidget {
  const TimingBars({super.key, required this.timings});
  final Timings timings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final steps = [
      for (final (name, ms) in [
        ('DNS', timings.dnsMs),
        ('TCP', timings.connectMs),
        ('TLS', timings.tlsMs),
        (t.timeSend, timings.sendMs),
        (t.timeWait, timings.waitMs),
        (t.timeReceive, timings.receiveMs),
      ])
        if (ms != null) (name, ms.toInt()),
    ];
    if (steps.isEmpty) return const SizedBox.shrink();
    final total = math.max(1, steps.fold(0, (sum, s) => sum + s.$2));
    final small = theme.textTheme.bodySmall;
    var before = 0;
    return Padding(
      key: const ValueKey('timing-bars'),
      padding: const EdgeInsets.only(top: 10, bottom: 2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (timings.reused)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(t.connReused, style: small?.copyWith(color: scheme.outline)),
          ),
        for (final (name, ms) in steps)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Expanded(flex: 5, child: Text(name, style: small?.copyWith(color: scheme.onSurfaceVariant))),
                const SizedBox(width: 8),
                Expanded(flex: 6, child: _bar(scheme, (before += ms) - ms, ms, total)),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Text(
                    formatDuration(ms),
                    textAlign: TextAlign.end,
                    style: small?.copyWith(color: scheme.onSurface, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ),
              ]),
            ),
          ),
      ]),
    );
  }

  static Widget _bar(ColorScheme scheme, int from, int ms, int total) => LayoutBuilder(
        builder: (context, box) {
          // A step too short to see still leaves a mark, inside the track.
          final width = math.max(3.0, box.maxWidth * ms / total);
          final left = math.min(box.maxWidth * from / total, box.maxWidth - width);
          return Container(
            height: 6,
            decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(3)),
            alignment: Alignment.centerLeft,
            padding: EdgeInsets.only(left: math.max(0, left)),
            child: Container(width: width, decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(3))),
          );
        },
      );
}

/// The address, and at its right a button to copy it, level with its middle. One longer than
/// [closedLines] is closed to them, with an arrow under the button: the two fill the height of the
/// closed address. A tap anywhere on it opens it whole, a long press copies it.
class _Path extends StatefulWidget {
  const _Path({required this.text, required this.color, required this.copyHint, required this.onCopy});
  final TextSpan text;
  final Color color;
  final String copyHint;
  final VoidCallback onCopy;

  static const closedLines = 3;

  @override
  State<_Path> createState() => _PathState();
}

class _PathState extends State<_Path> {
  bool _open = false;

  static const _side = 40.0;

  void _toggle() => setState(() => _open = !_open);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final p = TextPainter(
          text: widget.text,
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: _Path.closedLines,
        )..layout(maxWidth: math.max(0, box.maxWidth - _side));
        final long = p.didExceedMaxLines;
        // The signs keep their place when a long address opens under them.
        final height = math.max(long ? 56.0 : 32.0, p.height);
        p.dispose();
        Widget sign(Key key, String hint, IconData icon, double size, VoidCallback onTap) => Expanded(
              child: Tooltip(
                message: hint,
                child: InkResponse(key: key, onTap: onTap, radius: 18, child: Center(child: Icon(icon, size: size, color: widget.color))),
              ),
            );
        return GestureDetector(
          key: const ValueKey('flow-head-path'),
          behavior: HitTestBehavior.opaque,
          onTap: long ? _toggle : null,
          onLongPress: widget.onCopy,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Container(
                constraints: BoxConstraints(minHeight: height),
                alignment: AlignmentDirectional.centerStart,
                child: Text.rich(
                  widget.text,
                  maxLines: long && !_open ? _Path.closedLines : null,
                  overflow: long && !_open ? TextOverflow.ellipsis : null,
                ),
              ),
            ),
            // The signs end where the head's text does: half of their free room goes over its edge.
            Transform.translate(
              offset: const Offset(11, 0),
              child: SizedBox(
                width: _side,
                height: height,
                child: Column(children: [
                  sign(const ValueKey('flow-head-copy'), widget.copyHint, Icons.copy, 18, widget.onCopy),
                  if (long)
                    sign(const ValueKey('flow-head-toggle'), _open ? t.showLess : t.showMore, _open ? Icons.expand_less : Icons.expand_more, 22, _toggle),
                ]),
              ),
            ),
          ]),
        );
      });
}

/// The head's content, scrolled when it is taller than its share of the screen, with a bar that
/// says there is more.
class _HeadScroll extends StatefulWidget {
  const _HeadScroll({required this.child});
  final Widget child;

  @override
  State<_HeadScroll> createState() => _HeadScrollState();
}

class _HeadScrollState extends State<_HeadScroll> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // Without the system insets, which the bar would keep clear of although it is not at an edge.
  @override
  Widget build(BuildContext context) => MediaQuery.removePadding(
        context: context,
        removeLeft: true,
        removeTop: true,
        removeRight: true,
        removeBottom: true,
        child: Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: SingleChildScrollView(controller: _scroll, primary: false, child: widget.child),
        ),
      );
}

/// The flow's error in red under the status: two lines, the rest on a tap.
class _ErrorLine extends StatefulWidget {
  const _ErrorLine({required this.text});
  final String text;

  @override
  State<_ErrorLine> createState() => _ErrorLineState();
}

class _ErrorLineState extends State<_ErrorLine> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _open = !_open),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 1, right: 6),
            child: Icon(Icons.error_outline, size: 16, color: theme.colorScheme.error),
          ),
          Expanded(
            child: Text(
              widget.text,
              maxLines: _open ? null : 2,
              overflow: _open ? null : TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
            ),
          ),
        ]),
      ),
    );
  }
}

class _RequestTab extends StatelessWidget {
  const _RequestTab({required this.detail, required this.id});
  final FlowDetail detail;
  final int id;

  @override
  Widget build(BuildContext context) {
    final s = detail.summary;
    final query = queryRows(detail.url);
    final cookies = cookieRows(detail.requestHeaders.where((h) => h.name.toLowerCase() == 'cookie').map((h) => h.value));
    final headers = detail.requestHeaders.where((h) => h.name.toLowerCase() != 'cookie').toList();
    return ListView(padding: clearOfNavBar(context, const EdgeInsets.only(bottom: 24, top: 4)), children: [
      if (detail.mockTrace case final trace?) MockTraceSection(trace: trace, response: false),
      ConnectionSection(detail: detail),
      if (query.isNotEmpty) Section(title: t.queryParams, count: query.length, child: KeyValueTable(rows: query, code: true, secrets: true)),
      Section(
        title: t.headers(headers.length).split(' (').first,
        count: headers.length,
        child: KeyValueTable(rows: [for (final h in headers) (h.name, h.value)], code: true, secrets: true),
      ),
      if (cookies.isNotEmpty) Section(title: t.cookies, count: cookies.length, child: KeyValueTable(rows: cookies, code: true, allSecret: true)),
      BodySection(id: id, response: false, done: s.state != 'active', size: _bodySize(s, s.requestSize), headers: detail.requestHeaders, url: detail.url),
    ]);
  }
}

class _ResponseTab extends StatelessWidget {
  const _ResponseTab({required this.detail, required this.id});
  final FlowDetail detail;
  final int id;

  @override
  Widget build(BuildContext context) {
    final s = detail.summary;
    final setCookies = setCookieRows(detail.responseHeaders.where((h) => h.name.toLowerCase() == 'set-cookie').map((h) => h.value));
    final headers = detail.responseHeaders.where((h) => h.name.toLowerCase() != 'set-cookie').toList();
    if (s.status == null && s.state != 'active') {
      return ListView(padding: clearOfNavBar(context, const EdgeInsets.only(top: 4)), children: [
        // A rule that matched but was skipped (the app's body could not be read) explains why.
        if (detail.mockTrace case final trace?) MockTraceSection(trace: trace, response: true),
        Section(
          title: t.error,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.error == null ? t.noBody : t.flowError(s.error!), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ]),
        ),
      ]);
    }
    return ListView(padding: clearOfNavBar(context, const EdgeInsets.only(bottom: 24, top: 4)), children: [
      if (detail.mockTrace case final trace?) MockTraceSection(trace: trace, response: true),
      Section(
        title: t.headers(headers.length).split(' (').first,
        count: headers.length,
        child: KeyValueTable(rows: [for (final h in headers) (h.name, h.value)], code: true, secrets: true),
      ),
      if (setCookies.isNotEmpty) Section(title: t.setCookies, count: setCookies.length, child: KeyValueTable(rows: setCookies, code: true, allSecret: true)),
      BodySection(id: id, response: true, done: s.state != 'active', size: _bodySize(s, s.responseSize), headers: detail.responseHeaders, url: detail.url),
    ]);
  }
}

/// The size of a side as its body section watches it: a WebSocket's grows with its frames, which
/// are not a body.
int _bodySize(FlowSummary s, num size) => s.protocol == 'WebSocket' ? 0 : size.toInt();

enum _Mode { pretty, tree, parts, text, hex }

/// The body with its viewers: highlighted, JSON tree, the parts of a multipart body, raw text,
/// hex; images are shown. The body can be saved as a file.
class BodySection extends StatefulWidget {
  const BodySection({
    super.key,
    required this.id,
    required this.response,
    required this.done,
    this.size = 0,
    this.headers = const [],
    this.url = '',
  });
  final int id;
  final bool response;
  final bool done;

  /// How much of this side has come so far: the body is read again as it grows.
  final int size;

  /// The headers of this side, for the name of a saved file (Content-Disposition).
  final List<Header> headers;

  /// The flow's URL, for the name of a saved file.
  final String url;

  @override
  State<BodySection> createState() => _BodySectionState();
}

class _BodySectionState extends State<BodySection> {
  BodyView? _body;
  _Mode _mode = _Mode.pretty;

  /// The body read for the viewers: the formatted document, and JSON, XML or protobuf for the
  /// tree.
  PreparedBody? _prep;

  /// Built views of the modes that are not text (tree, image).
  final Map<_Mode, Widget> _views = {};

  /// Text and Hex as documents, made on first use, with the bytes each was made of. One of an
  /// earlier read is shown until the next is made, so the page does not jump.
  final Map<_Mode, (Uint8List, CodeDoc)> _docs = {};
  final Set<_Mode> _building = {};

  /// The user asked to highlight a body past the size limit.
  bool _highlightAll = false;
  bool _highlighting = false;

  /// The theme the cached views were built for.
  Brightness? _builtFor;
  int _loads = 0;

  /// The next read of a body still coming in, whether one is under way, and the pause between
  /// two: a second, longer for a body that takes long to read.
  Timer? _refresh;
  bool _reading = false;
  Duration _pause = const Duration(seconds: 1);

  final _codeKey = GlobalKey<CodeViewState>();
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';

  /// Start offsets of the matches in the shown document, and the one the arrows are on.
  List<int> _matches = const [];
  int _current = 0;
  CodeDoc? _matchesIn;
  String _matchesFor = '';

  /// Whether the JSON body has a base64 value worth the tree's marks: read once per body.
  JsonNode? _b64ScanOf;
  bool _b64InBody = false;

  bool _hasBase64(PreparedBody? p) {
    final j = p?.json;
    if (j == null) return false;
    if (!identical(j, _b64ScanOf)) {
      _b64ScanOf = j;
      _b64InBody = jsonHasBase64(j);
    }
    return _b64InBody;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _refresh?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant BodySection old) {
    super.didUpdateWidget(old);
    if (old.done != widget.done) {
      _load();
    } else if (!widget.done && old.size != widget.size) {
      _refreshSoon();
    }
  }

  /// Reads the grown body again, once a pause. Nothing more is kept of one cut at the capture
  /// limit, and a picture is of use only whole.
  void _refreshSoon({bool again = false}) {
    final b = _body;
    if (_refresh != null || (b != null && (b.truncated || _isImage(b)))) return;
    // The first bytes are shown at once.
    final first = !again && !_reading && (b == null || b.bytes.isEmpty);
    _refresh = Timer(first ? Duration.zero : _pause, () {
      _refresh = null;
      if (!mounted || widget.done) return;
      // A read under way is not overtaken, a selection is not taken away, and what is on the other
      // tab waits until it is shown.
      final tab = DefaultTabController.maybeOf(context)?.index;
      final hidden = tab != null && tab != (widget.response ? 1 : 0);
      if (hidden || _reading || (_codeKey.currentState?.hasSelection ?? false)) {
        _refreshSoon(again: true);
      } else {
        _load();
      }
    });
  }

  /// Reads the body and prepares it; a newer load supersedes one still under way.
  Future<void> _load() async {
    final load = ++_loads;
    final took = Stopwatch()..start();
    _refresh?.cancel();
    _refresh = null;
    _reading = true;
    try {
      final b = await core.getBody(id: widget.id, response: widget.response, decode: true);
      final p = b == null || b.bytes.isEmpty ? null : await _prepare(b, _highlightAll);
      if (!mounted || load != _loads) return;
      setState(() {
        _body = b;
        _prep = p;
        _highlighting = false;
        _views.clear();
      });
    } finally {
      if (load == _loads) {
        _reading = false;
        _pause = Duration(milliseconds: math.max(1000, 5 * took.elapsedMilliseconds));
      }
      // A read that failed must not leave the "highlight all" spinner turning.
      if (mounted && load == _loads && _highlighting) setState(() => _highlighting = false);
    }
  }

  /// Reads the body for the viewers; a large one (or one that formatting would blow up) in an
  /// isolate, so the screen does not freeze.
  static Future<PreparedBody> _prepare(BodyView b, bool highlightAll) async {
    // The Content-Type as sent: a multipart boundary is case-sensitive.
    final req = BodyRequest(b.bytes, b.contentType ?? '', highlightAll: highlightAll);
    try {
      return prepareInline(b.bytes) ? prepareBody(req) : await compute(prepareBody, req);
    } catch (_) {
      // Whatever went wrong, the body can still be read as text.
      return PreparedBody(pretty: textDoc(req));
    }
  }

  /// Colours a body past the size limit: it is read and prepared again with colours, as a new
  /// load, so a load already under way (the flow finishing) cannot put the plain one back or
  /// leave the spinner turning.
  Future<void> _highlightEverything() async {
    if (_body == null || _highlighting) return;
    setState(() {
      _highlightAll = true;
      _highlighting = true;
    });
    await _load();
  }

  /// The document a text mode shows; null while the first of a large body is still being made.
  CodeDoc? _docFor(_Mode m, BodyView b) {
    if (m == _Mode.pretty) return _prep?.pretty;
    final bytes = b.bytes;
    final last = _docs[m];
    if (last != null && identical(last.$1, bytes)) return last.$2;
    if (_building.contains(m)) return last?.$2;
    final req = BodyRequest(bytes, b.contentType ?? '');
    if (m == _Mode.hex || bytes.length < inlineLimit) {
      final doc = m == _Mode.hex ? hexDoc(bytes) : textDoc(req);
      _docs[m] = (bytes, doc);
      return doc;
    }
    _building.add(m);
    compute(textDoc, req).catchError((Object _) => textDoc(req)).then((d) {
      if (!mounted) return;
      // Of a body read again meanwhile too: newer than what is shown, and the next one is made then.
      setState(() {
        _docs[m] = (bytes, d);
        _building.remove(m);
      });
    });
    return last?.$2;
  }

  /// Finds the query in [doc] again when either changed.
  void _syncMatches(CodeDoc? doc) {
    if (identical(doc, _matchesIn) && _query == _matchesFor) return;
    _matchesIn = doc;
    _matchesFor = _query;
    _matches = doc == null || _query.isEmpty ? const [] : doc.findAll(_query);
    if (_current >= _matches.length) _current = 0;
  }

  bool get _wrap => capture.settings.bodyWrap;

  void _snack(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Saves [bytes] to Downloads under [name]; a body cut at the capture limit says that only
  /// its first bytes are in the file.
  Future<void> _saveBytes(String name, Uint8List bytes, {bool truncated = false}) async {
    try {
      final path = await Host.saveFile(name, bytes);
      _snack(truncated ? t.savedTruncated(path, bytes.length) : t.savedTo(path));
    } catch (e) {
      _snack(coreErrorText(e));
    }
  }

  /// The body as the viewers show it (decoded from gzip, br or zstd), under the name it was
  /// sent with, else the last segment of the URL, else `flow-<id>-request` or `-response`.
  void _saveBody(BodyView b) {
    String? disposition;
    for (final h in widget.headers) {
      if (h.name.toLowerCase() == 'content-disposition') disposition = h.value;
    }
    final name = bodyFileName(
      disposition: disposition,
      url: widget.url,
      fallback: 'flow-${widget.id}-${widget.response ? 'response' : 'request'}',
      contentType: b.contentType,
    );
    _saveBytes(name, b.bytes, truncated: b.truncated);
  }

  void _copyAll(BodyView b) {
    final pb = _prep?.pb;
    Clipboard.setData(ClipboardData(text: pb != null ? protobufToText(pb) : decodeText(b.bytes, b.contentType ?? '')));
  }

  @override
  Widget build(BuildContext context) {
    final b = _body;
    final theme = Theme.of(context);
    final size = b == null
        ? ''
        : formatSize(b.bytes.length) + (b.decoded ? ' · ${t.decoded}' : '') + (b.truncated ? ' · ${t.truncated}' : '');
    // The content first: it settles the mode.
    final content = _content(context, b);
    final has = b != null && b.bytes.isNotEmpty;
    // The wrap switch and copying sit in the title row, so the search field keeps the whole
    // width for the query; the size gives way when the row is short.
    return Section(
      title: t.body,
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
          child: Padding(
            // Without the buttons after it the size keeps the distance they would to the edge.
            padding: EdgeInsets.only(left: 8, right: has ? 0 : 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(size, style: plain.copyWith(fontSize: 12, color: theme.colorScheme.outline), maxLines: 1),
            ),
          ),
        ),
        // Hex has columns, which wrapping would break: it scrolls sideways instead.
        if (has && _searchable(_mode, b) && _mode != _Mode.hex) _wrapButton(context),
        if (has)
          IconButton(
            tooltip: t.copy,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () => _copyAll(b),
          ),
        if (has)
          IconButton(
            tooltip: t.saveAsFile,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.download, size: 18),
            onPressed: () => _saveBody(b),
          ),
      ]),
      child: content,
    );
  }

  static bool _isImage(BodyView b) {
    final ct = (b.contentType ?? '').toLowerCase();
    return ct.startsWith('image/') && !ct.contains('svg');
  }

  /// An x-www-form-urlencoded body: its pretty view is the table of fields.
  bool _isForm(BodyView b) => _prep?.pb == null && (b.contentType ?? '').toLowerCase().contains('x-www-form-urlencoded');

  /// Text modes can be searched; the trees, the parts, a picture and the table of form fields
  /// cannot.
  bool _searchable(_Mode m, BodyView b) =>
      m != _Mode.tree && m != _Mode.parts && !(m == _Mode.pretty && (_isImage(b) || _isForm(b)));

  Widget _content(BuildContext context, BodyView? b) {
    final scheme = Theme.of(context).colorScheme;
    // Cached views carry the theme's colours: drop them when the theme changes.
    final brightness = Theme.of(context).brightness;
    if (brightness != _builtFor) {
      _builtFor = brightness;
      _views.clear();
    }
    if (b == null) return const Text('…');
    if (b.bytes.isEmpty) {
      return Text(widget.done ? t.noBody : t.waitingBody, style: TextStyle(color: scheme.outline));
    }
    final p = _prep;
    final hasTree = p != null && (p.isJson || p.xml != null || p.pb != null);
    final hasParts = p?.parts != null;
    final modes = [_Mode.pretty, if (hasTree) _Mode.tree, if (hasParts) _Mode.parts, _Mode.text, _Mode.hex];
    if (!modes.contains(_mode)) _mode = _Mode.pretty;
    final searchable = _searchable(_mode, b);
    final hex = _mode == _Mode.hex;
    final Widget view;
    if (searchable) {
      final doc = _docFor(_mode, b);
      _syncMatches(doc);
      view = doc == null
          ? const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LinearProgressIndicator())
          : CodeView(
              key: _codeKey,
              doc: doc,
              wrap: _wrap && !hex,
              lineNumbers: !hex,
              guides: !hex,
              fontSize: hex ? 11 : 12,
              matches: _matches,
              matchLength: _query.length,
              current: _matches.isEmpty ? -1 : _current,
            );
    } else {
      view = _views[_mode] ??= _buildView(context, b);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SegmentedButton<_Mode>(
        showSelectedIcon: false,
        style: const ButtonStyle(
          visualDensity: VisualDensity.compact,
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 6)),
        ),
        segments: [
          for (final m in modes)
            ButtonSegment(
              value: m,
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  switch (m) {
                    _Mode.pretty => t.pretty,
                    _Mode.tree => t.tree,
                    _Mode.parts => t.bodyParts,
                    _Mode.text => t.text,
                    _Mode.hex => t.hex,
                  },
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
        ],
        selected: {_mode},
        onSelectionChanged: (s) => setState(() {
          _mode = s.first;
          _current = 0;
        }),
      ),
      if (searchable) ...[
        const SizedBox(height: 8),
        BodySearchField(
          controller: _search,
          query: _query,
          count: _matches.length,
          current: _current,
          onChanged: (v) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 250), () {
              if (mounted) _setQuery(v);
            });
          },
          onSubmitted: (v) {
            // Enter before the debounce fired: search the new text first, step on the next Enter.
            if (v != _query) {
              _debounce?.cancel();
              _setQuery(v);
            } else {
              _step(1);
            }
          },
          onStep: _step,
          onClear: () {
            _debounce?.cancel();
            _search.clear();
            setState(() {
              _query = '';
              _current = 0;
            });
          },
        ),
      ],
      if (searchable && _mode == _Mode.pretty && p != null && p.highlightSkipped) _bigNotice(context),
      // A base64 value lives in the JSON body: the tree marks each one, so point there from the
      // other modes.
      if (_mode != _Mode.tree && _hasBase64(p)) _base64Notice(context),
      const SizedBox(height: 8),
      Container(
        padding: searchable ? const EdgeInsets.fromLTRB(4, 8, 6, 8) : const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: RepaintBoundary(child: view),
      ),
    ]);
  }

  /// The wrap switch: long lines wrap to their indent or the text scrolls sideways.
  Widget _wrapButton(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: t.wrapLines,
      isSelected: _wrap,
      visualDensity: VisualDensity.compact,
      icon: const Icon(Icons.wrap_text, size: 20),
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? scheme.secondaryContainer : null),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? scheme.onSecondaryContainer : null),
      ),
      onPressed: () {
        // Kept in the settings, so every body opens the way it was last read.
        capture.updateSettings((s) => s.bodyWrap = !s.bodyWrap);
        setState(() {});
        if (_matches.isNotEmpty) _revealCurrent();
      },
    );
  }

  /// Past the size limit the body is shown without colours, with a button to colour it anyway.
  Widget _bigNotice(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(children: [
        Icon(Icons.info_outline, size: 16, color: theme.colorScheme.outline),
        const SizedBox(width: 8),
        Expanded(child: Text(t.highlightOffLarge, style: theme.textTheme.labelSmall)),
        _highlighting
            ? const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            : TextButton(onPressed: _highlightEverything, child: Text(t.highlightAll)),
      ]),
    );
  }

  /// Says the JSON body has base64 and switches to the tree, where each value is marked.
  Widget _base64Notice(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(children: [
        Icon(Icons.data_object, size: 16, color: theme.colorScheme.outline),
        const SizedBox(width: 8),
        Expanded(child: Text(t.base64InBody, style: theme.textTheme.labelSmall)),
        TextButton(
          onPressed: () => setState(() {
            _mode = _Mode.tree;
            _current = 0;
          }),
          child: Text(t.base64ShowInTree),
        ),
      ]),
    );
  }

  void _setQuery(String v) {
    setState(() {
      _query = v;
      _current = 0;
    });
    _revealCurrent();
  }

  void _step(int by) {
    if (_matches.isEmpty) return;
    setState(() {
      _current = (_current + by) % _matches.length;
      if (_current < 0) _current += _matches.length;
    });
    _revealCurrent();
  }

  /// Scrolls to the current match once the frame with its highlight is laid out.
  void _revealCurrent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _matches.isEmpty) return;
      _codeKey.currentState?.reveal(_matches[_current.clamp(0, _matches.length - 1)]);
    });
  }

  Widget _buildView(BuildContext context, BodyView b) {
    final p = _prep;
    if (p?.pb != null && _mode == _Mode.tree) return JsonTree(value: protobufToTree(p!.pb!));
    if (_mode == _Mode.tree && p != null && p.isJson) return JsonTree(value: p.json);
    if (_mode == _Mode.tree && p?.xml != null) return XmlTree(nodes: p!.xml!);
    if (_mode == _Mode.parts && p?.parts != null) {
      return MultipartParts(
        parts: p!.parts!,
        onSave: (name, bytes, partial) => _saveBytes(name, bytes, truncated: partial),
      );
    }
    // A form's fields as a table, its secrets hidden; the raw body (whole) is under Text.
    if (_mode == _Mode.pretty && _isForm(b)) {
      return KeyValueTable(rows: formRows(decodeText(b.bytes, b.contentType ?? '')), code: true, secrets: true);
    }
    return Image.memory(b.bytes, errorBuilder: (_, _, _) => Text(t.cannotRenderImage));
  }
}

/// WebSocket frames as TX (sent by the app) and RX (received) rows: kind, time, size, payload.
class _WsMessages extends StatelessWidget {
  const _WsMessages({required this.messages});
  final List<WsMessage> messages;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) return Center(child: Text(t.noMessages));
    return ListView.separated(
      padding: clearOfNavBar(context, const EdgeInsets.fromLTRB(10, 8, 10, 24)),
      itemCount: messages.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) => _WsFrame(message: messages[i]),
    );
  }
}

class _WsFrame extends StatelessWidget {
  const _WsFrame({required this.message});
  final WsMessage message;

  /// Text frames as text; a close frame as its code and reason; the rest as hex bytes.
  static String _payload(WsMessage m) {
    final p = m.payload;
    switch (m.kind) {
      case 'text':
        return utf8.decode(p, allowMalformed: true);
      case 'close':
        if (p.length < 2) return '';
        final reason = utf8.decode(p.sublist(2), allowMalformed: true);
        return '${(p[0] << 8) | p[1]}${reason.isEmpty ? '' : ' $reason'}';
      default:
        final n = p.length > 48 ? 48 : p.length;
        final hex = [for (var i = 0; i < n; i++) p[i].toRadixString(16).padLeft(2, '0')].join(' ');
        return p.length > n ? '$hex …' : hex;
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = message;
    final scheme = Theme.of(context).colorScheme;
    final tx = m.fromClient;
    // Sent frames in the GET blue, received ones in the success green.
    final tone = tx ? methodTone(context, 'GET') : statusClassTone(context, '2xx');
    final payload = _payload(m);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(Radii.sm)),
            child: Icon(tx ? Icons.arrow_upward : Icons.arrow_downward, size: 14, color: tone.fg),
          ),
          const SizedBox(width: 8),
          Text('${tx ? 'TX' : 'RX'} · ${m.kind.toUpperCase()}',
              style: plain.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: tone.fg)),
          const Spacer(),
          Text('${formatTime(m.timeMs.toInt())} · ${formatSize(m.payload.length)}',
              style: plain.copyWith(fontSize: 11, color: scheme.onSurfaceVariant)),
        ]),
        if (payload.isNotEmpty) ...[
          const SizedBox(height: 8),
          m.kind == 'text'
              ? SelectableText.rich(messageSpan(payload, CodeStyles.of(Theme.of(context).look)), maxLines: 12)
              : SelectableText(payload, style: mono.copyWith(color: scheme.onSurface), maxLines: 12),
        ],
      ]),
    );
  }
}

/// Request and Response tabs of a connection that was not decrypted as HTTP: say why.
class _NotDecrypted extends StatelessWidget {
  const _NotDecrypted({required this.detail});
  final FlowDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = detail.summary;
    final error = summary.error == null ? null : t.flowError(summary.error!);
    return ListView(padding: clearOfNavBar(context, const EdgeInsets.only(top: 4)), children: [
      Section(
        title: t.noHttpTitle(summary.protocol, summary.error != null),
        trailing: Icon(Icons.lock_outline, color: theme.colorScheme.outline, size: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.notDecryptedReason(summary.protocol, error,
              ca: certNoticeOf(user: capture.trust.user, system: capture.trust.system),
              logsMissing: capture.logsMissing)),
        ]),
      ),
      ConnectionSection(detail: detail, initiallyOpen: true),
    ]);
  }
}

/// The parts of a multipart body: field name, file name, type and size of each (and whether
/// the body ends inside it), with a button that saves the part's bytes as a file.
class MultipartParts extends StatelessWidget {
  const MultipartParts({super.key, required this.parts, required this.onSave});
  final List<MultipartPart> parts;

  /// [partial]: the body ends inside the part, so the file may hold only its beginning.
  final void Function(String name, Uint8List bytes, bool partial) onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = CodeColors(theme.look);
    final muted = plain.copyWith(fontSize: 11.5, color: theme.colorScheme.onSurfaceVariant);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < parts.length; i++) ...[
        if (i > 0) Divider(height: 12, color: theme.colorScheme.outlineVariant),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                parts[i].name ?? '#${i + 1}',
                style: mono.copyWith(fontWeight: FontWeight.w700, color: c.key),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (parts[i].filename != null)
                Text(parts[i].filename!, style: mono.copyWith(fontSize: 12, color: c.string), maxLines: 2, overflow: TextOverflow.ellipsis),
              Text(
                [
                  if (parts[i].contentType != null) parts[i].contentType!,
                  formatSize(parts[i].body.length),
                  if (parts[i].partial) t.truncated,
                ].join(' · '),
                style: muted,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ]),
          ),
          IconButton(
            tooltip: t.savePart,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.download, size: 18),
            onPressed: () => onSave(partFileName(parts[i], i), parts[i].body, parts[i].partial),
          ),
        ]),
      ],
    ]);
  }
}

/// The decisions on a held request, under its screen: the time left and what then happens,
/// Let through, Edit, Drop and the rest in the menu.
class HoldDecisionBar extends StatelessWidget {
  const HoldDecisionBar({
    super.key,
    required this.deadlineMs,
    required this.totalMs,
    required this.autoAction,
    required this.busy,
    required this.onForward,
    required this.onEdit,
    required this.onDrop,
    required this.onAbort,
    required this.onExtend,
    required this.onSkipHost,
    required this.onSkipPath,
    required this.onCopy,
  });
  final int deadlineMs;
  final int totalMs;
  final AutoAction autoAction;

  /// A decision is on its way: the buttons wait.
  final bool busy;
  final VoidCallback onForward, onEdit, onDrop, onAbort, onExtend, onSkipHost, onCopy;

  /// Null: no "Don't hold this path" (a path with "*", see [canSkipPath]).
  final VoidCallback? onSkipPath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final warn = interceptColor(context);
    Widget label(String text) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));
    final act = busy ? null : true;
    // Room for the words of three buttons in a row; the main one has the longest.
    const style = ButtonStyle(padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)));
    return Material(
      key: const ValueKey('hold-bar'),
      color: scheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: _BarLimit(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HeldClock(
                deadlineMs: deadlineMs,
                builder: (context, left) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LinearProgressIndicator(
                      value: totalMs <= 0 ? 0 : (left / totalMs).clamp(0.0, 1.0),
                      minHeight: 3,
                      color: warn,
                      backgroundColor: warn.withValues(alpha: 0.18),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(
                        children: [
                          Icon(Icons.pause_circle_outline_rounded, size: 16, color: warn),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              heldAutoText(autoAction, heldSeconds(left)),
                              key: const ValueKey('hold-countdown'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(color: warn, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 0, 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: FilledButton(
                        key: const ValueKey('hold-forward'),
                        style: style,
                        onPressed: act == null ? null : onForward,
                        child: label(t.heldForward),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: Tooltip(
                        message: t.heldEditForward,
                        child: FilledButton.tonal(
                          key: const ValueKey('hold-edit'),
                          style: style,
                          onPressed: act == null ? null : onEdit,
                          child: label(t.heldEdit),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: Tooltip(
                        message: t.heldDropHint,
                        child: OutlinedButton(
                          key: const ValueKey('hold-drop'),
                          style: style,
                          onPressed: act == null ? null : onDrop,
                          child: label(t.heldDrop),
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      key: const ValueKey('hold-menu'),
                      tooltip: t.heldMore,
                      enabled: !busy,
                      onSelected: (v) => switch (v) {
                        'abort' => onAbort(),
                        'extend' => onExtend(),
                        'host' => onSkipHost(),
                        'path' => onSkipPath?.call(),
                        _ => onCopy(),
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'extend',
                          key: const ValueKey('hold-extend'),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.more_time_rounded),
                            title: Text(t.heldExtend(heldExtendSeconds)),
                            subtitle: Text(t.heldExtendHint),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'abort',
                          key: const ValueKey('hold-abort'),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.link_off_rounded),
                            title: Text(t.interceptAutoAbort),
                            subtitle: Text(t.interceptAutoAbortText),
                          ),
                        ),
                        const PopupMenuDivider(),
                        PopupMenuItem(
                          value: 'host',
                          key: const ValueKey('hold-skip-host'),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.dns_outlined),
                            title: Text(t.heldSkipHost),
                          ),
                        ),
                        if (onSkipPath != null)
                          PopupMenuItem(
                            value: 'path',
                            key: const ValueKey('hold-skip-path'),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.alt_route_rounded),
                              title: Text(t.heldSkipPath),
                            ),
                          ),
                        PopupMenuItem(
                          value: 'copy',
                          key: const ValueKey('hold-copy'),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.edit_note),
                            title: Text(t.heldCopyToComposer),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A bar under a screen takes at most half of it (a large text size), scrolling beyond that.
class _BarLimit extends StatelessWidget {
  const _BarLimit({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.5),
    child: SingleChildScrollView(child: child),
  );
}

/// What came of a held request, once it is not held: our decision, someone else's (the web
/// page, the timer), or the app no longer waiting, with Send anyway then.
class HoldResolvedBar extends StatelessWidget {
  const HoldResolvedBar({
    super.key,
    required this.outcome,
    required this.status,
    required this.by,
    required this.onSendAnyway,
    required this.onCopy,
  });

  /// Null: not known yet (it is simply no longer held).
  final HoldOutcome? outcome;
  final int? status;

  /// Who decided, when it was not this screen.
  final DecidedBy? by;
  /// Null while it is being sent.
  final VoidCallback? onSendAnyway;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gone = outcome == HoldOutcome.clientGone;
    final text = (outcome == null ? null : heldOutcomeText(outcome!, status: status)) ?? t.heldNotHeld;
    final who = heldDecidedByText(by);
    final color = gone ? scheme.error : scheme.onSurfaceVariant;
    return Material(
      key: const ValueKey('hold-resolved'),
      color: scheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: _BarLimit(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(gone ? Icons.link_off_rounded : Icons.check_circle_outline_rounded, size: 18, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        text,
                        key: const ValueKey('hold-outcome'),
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                if (who != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 26, top: 2),
                    child: Text(
                      who,
                      key: const ValueKey('hold-by'),
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                if (gone)
                  Padding(
                    padding: const EdgeInsets.only(left: 26, top: 4, right: 8),
                    child: Text(t.heldGoneText, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: gone
                      ? Padding(
                          padding: const EdgeInsets.only(top: 6, right: 8, bottom: 2),
                          child: SendButton(
                            key: const ValueKey('hold-send-anyway'),
                            onPressed: onSendAnyway,
                            label: t.heldSendAnyway,
                          ),
                        )
                      : TextButton(
                          key: const ValueKey('hold-resolved-copy'),
                          onPressed: onCopy,
                          child: Text(t.heldCopyToComposer),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
