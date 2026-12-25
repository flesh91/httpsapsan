import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../findings.dart';
import '../format.dart';
import '../host.dart';
import '../l10n.dart';
import '../main.dart';
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'flow_detail.dart';
import 'home.dart';

/// The security findings: the row on the overview, the list, and one finding.

/// Not a shield: that is intercept's.
const findingsIcon = Icons.bug_report_outlined;

Tone riskTone(BuildContext context, RiskLevel l) => switch (l) {
  RiskLevel.high => tonesOf(context).danger,
  RiskLevel.medium => tonesOf(context).warning,
  RiskLevel.low => tonesOf(context).neutral,
};

/// The row on the overview, and only while there is something to look at.
class FindingsRow extends StatelessWidget {
  const FindingsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final open = capture.openFindings.toList();
    if (open.isEmpty) return const SizedBox.shrink();
    final top = open.first.found.level;
    final worst = open.where((f) => f.found.level == top).length;
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: cardPanel(context),
        child: InkWell(
          key: const ValueKey('findings-row'),
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FindingsScreen())),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
              child: Row(
                children: [
                  SizedBox(width: 32, child: Icon(findingsIcon, size: 22, color: riskTone(context, top).fg)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(t.findings, style: theme.textTheme.titleSmall)),
                  const SizedBox(width: 8),
                  // At a large text size the pills shrink rather than push the title out.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.35),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          Pill(switch (top) {
                            RiskLevel.high => t.riskHighN(worst),
                            RiskLevel.medium => t.riskMediumN(worst),
                            RiskLevel.low => t.riskLowN(worst),
                          }, tone: riskTone(context, top)),
                          if (open.length > worst) ...[
                            const SizedBox(width: 6),
                            Pill('+${open.length - worst}', tone: tonesOf(context).neutral),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 20, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// All the findings, the worst first, with a chip for each level and one for those marked false.
class FindingsScreen extends StatefulWidget {
  const FindingsScreen({super.key});

  @override
  State<FindingsScreen> createState() => _FindingsScreenState();
}

class _FindingsScreenState extends State<FindingsScreen> {
  /// Null: every level.
  RiskLevel? _level;
  bool _false = false;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    unawaited(capture.refreshFindings());
  }

  /// The false ones to a file, for tuning the rules. The core keeps an example of each, so those
  /// whose requests are gone are there too.
  Future<void> _saveFalse() async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
    try {
      final text = await core.findingsFalseExport();
      if ((jsonDecode(text)['examples'] as List).isEmpty) return say(t.findingsNoFalse);
      final day = DateTime.now().toIso8601String().split('T').first;
      say(t.savedTo(await Host.saveFile('httpsapsan-false-$day.json', 'application/json', Uint8List.fromList(utf8.encode(text)))));
    } catch (e) {
      say('$e');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: capture,
    builder: (context, _) {
      final open = capture.openFindings.toList();
      final wrong = [for (final f in capture.findings) if (f.verdict == FindingVerdict.falsePositive) f];
      final confirmed = [for (final f in capture.findings) if (f.verdict == FindingVerdict.confirmed) f];
      // The last one of a chip was marked: back to all.
      if (_false && wrong.isEmpty) _false = false;
      if (_confirmed && confirmed.isEmpty) _confirmed = false;
      if (_level != null && !open.any((f) => f.found.level == _level)) _level = null;
      final shown = _false
          ? wrong
          : _confirmed
          ? confirmed
          : [for (final f in open) if (_level == null || f.found.level == _level) f];
      void pick(RiskLevel? level, {bool wrong = false, bool confirmed = false}) => setState(() {
        _level = level;
        _false = wrong;
        _confirmed = confirmed;
      });
      return Scaffold(
        appBar: AppBar(
          title: Text(t.findings),
          actions: [
            PopupMenuButton<void>(
              key: const ValueKey('findings-menu'),
              itemBuilder: (_) => [
                PopupMenuItem(
                  onTap: _saveFalse,
                  child: Row(
                    children: [
                      Icon(Icons.file_download_outlined, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Flexible(child: Text(t.findingsSaveFalse)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        body: capture.findings.isEmpty
            ? EmptyState(icon: findingsIcon, title: t.findingsNone, text: t.findingsNoneText)
            : Column(
                children: [
                  QuickChips(
                    children: [
                      QuickChip('${t.allShort} ${open.length}', on: !_false && !_confirmed && _level == null, onTap: () => pick(null)),
                      for (final l in RiskLevel.values.reversed)
                        if (open.where((f) => f.found.level == l).length case final n when n > 0)
                          QuickChip(
                            '${(switch (l) { RiskLevel.high => t.findingsHigh, RiskLevel.medium => t.findingsMedium, RiskLevel.low => t.findingsLow }).toUpperCase()} $n',
                            on: _level == l,
                            tone: riskTone(context, l),
                            onTap: () => pick(_level == l ? null : l),
                          ),
                      if (confirmed.isNotEmpty)
                        QuickChip(
                          '${t.findingConfirmed.toUpperCase()} ${confirmed.length}',
                          on: _confirmed,
                          tone: tonesOf(context).success,
                          onTap: () => pick(null, confirmed: !_confirmed),
                        ),
                      if (wrong.isNotEmpty)
                        QuickChip(
                          '${t.findingsFalse.toUpperCase()} ${wrong.length}',
                          on: _false,
                          tone: tonesOf(context).neutral,
                          onTap: () => pick(null, wrong: !_false),
                        ),
                    ],
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.fromLTRB(10, 0, 10, 16 + MediaQuery.paddingOf(context).bottom),
                      itemCount: shown.length,
                      itemBuilder: (context, i) => _FindingCard(shown[i], key: ValueKey(shown[i].key)),
                    ),
                  ),
                ],
              ),
      );
    },
  );
}

/// What is not proven by the traffic alone, and what the user said of it.
Widget? _state(BuildContext context, Finding f) => switch (f.verdict) {
  FindingVerdict.confirmed => Pill(t.findingConfirmed, tone: tonesOf(context).success),
  FindingVerdict.falsePositive => null,
  null => f.found.unproven ? Pill(t.findingCheck, color: Theme.of(context).colorScheme.onSurfaceVariant, filled: false) : null,
};

class _FindingCard extends StatelessWidget {
  const _FindingCard(this.f, {super.key});
  final Finding f;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final meta = plain.copyWith(fontSize: 12, color: scheme.onSurfaceVariant);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FindingScreen(finding: f))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(findingTitle(f.found), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  Pill(riskName(f.found.level), tone: riskTone(context, f.found.level)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (f.path.isNotEmpty) ...[Pill(f.method, tone: methodTone(context, f.method)), const SizedBox(width: 8)],
                  Expanded(
                    child: Text('${f.host}${f.path}', maxLines: 1, overflow: TextOverflow.ellipsis, style: meta),
                  ),
                  if (_state(context, f) case final state?) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.35),
                      child: state,
                    ),
                  ],
                  if (f.flows.length > 1) ...[const SizedBox(width: 8), Text('×${f.flows.length}', style: meta)],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One finding: where it is (a tap opens the request), why it matters, how to fix it, the
/// requests it is in, and whether it is one.
class FindingScreen extends StatefulWidget {
  const FindingScreen({super.key, required this.finding});
  final Finding finding;

  @override
  State<FindingScreen> createState() => _FindingScreenState();
}

class _FindingScreenState extends State<FindingScreen> {
  bool _revealed = false;
  late Finding _last = widget.finding;

  Future<void> _mark(FindingVerdict v) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await capture.markFinding(_last, _last.verdict == v ? null : v);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  void _open(int id) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FlowDetailScreen(id: id)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: capture,
    builder: (context, _) {
      // Its requests may have been removed meanwhile: then what is known of it stays.
      final now = capture.findings.where((f) => f.key == widget.finding.key).firstOrNull;
      _last = now ?? _last;
      final f = _last;
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;
      final muted = theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
      final flows = now == null ? const <int>[] : [for (final id in f.flows) id.toInt()];
      return Scaffold(
        appBar: AppBar(title: Text(t.finding)),
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            Text(findingTitle(f.found), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Pill(riskName(f.found.level), tone: riskTone(context, f.found.level)),
                ?_state(context, f),
                Text(findingRefs(f.found), style: plain.copyWith(fontSize: 12, color: scheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 16),
            _evidence(context, f, flows.lastOrNull),
            _part(t.findingWhy, findingWhy(f.found), muted),
            _part(t.findingFix, findingFix(f.found), muted),
            const SizedBox(height: 20),
            if (flows.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Material(
                  color: Colors.transparent,
                  child: Ink(
                    decoration: cardPanel(context),
                    child: ListTile(
                      key: const ValueKey('finding-requests'),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
                      title: Text(t.findingRequests, style: theme.textTheme.titleSmall),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${flows.length}', style: plain.copyWith(fontSize: 13, color: scheme.onSurfaceVariant)),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right, size: 20, color: scheme.onSurfaceVariant),
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => PickedFlowsScreen(title: findingTitle(f.found), ids: flows.toSet())),
                      ),
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(child: _verdict(FindingVerdict.confirmed, Icons.check, t.findingConfirmed, statusClassTone(context, '2xx'))),
                const SizedBox(width: 12),
                Expanded(child: _verdict(FindingVerdict.falsePositive, Icons.close, t.findingFalse, tonesOf(context).neutral)),
              ],
            ),
          ],
        ),
      );
    },
  );

  Widget _part(String title, String text, TextStyle? style) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(text, style: style),
      ],
    ),
  );

  /// A second tap takes the mark off.
  Widget _verdict(FindingVerdict v, IconData icon, String label, Tone tone) {
    final scheme = Theme.of(context).colorScheme;
    final on = _last.verdict == v;
    return Semantics(
      selected: on,
      child: OutlinedButton.icon(
        key: ValueKey('finding-${v.name}'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          foregroundColor: on ? tone.fg : scheme.onSurface,
          backgroundColor: on ? tone.bg : null,
          side: BorderSide(color: on ? tone.fg.withValues(alpha: 0.7) : scheme.outlineVariant),
        ),
        onPressed: () => _mark(v),
        icon: Icon(icon, size: 18),
        label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
      ),
    );
  }

  Widget _evidence(BuildContext context, Finding f, int? flow) {
    final scheme = Theme.of(context).colorScheme;
    final text = f.found.text;
    final secret = f.found.secret;
    final at = secret == null ? -1 : text.indexOf(secret);
    final tone = riskTone(context, f.found.level);
    final code = mono.copyWith(fontSize: 13, color: scheme.onSurface);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: cardPanel(context),
        child: InkWell(
          key: const ValueKey('finding-evidence'),
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: flow == null ? null : () => _open(flow),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    children: [
                      if (f.path.isNotEmpty) ...[Pill(f.method, tone: methodTone(context, f.method)), const SizedBox(width: 8)],
                      Expanded(
                        child: Text(
                          breakable('${f.host}${f.path}'),
                          semanticsLabel: '${f.host}${f.path}',
                          style: plain.copyWith(fontSize: 12, color: scheme.onSurfaceVariant),
                        ),
                      ),
                      if (at >= 0)
                        IconButton(
                          key: const ValueKey('finding-reveal'),
                          tooltip: _revealed ? t.hideValue : t.showValue,
                          icon: Icon(_revealed ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                          onPressed: () => setState(() => _revealed = !_revealed),
                        )
                      else
                        const SizedBox(width: 8),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4, right: 8),
                  child: Text.rich(
                    at < 0
                        ? TextSpan(text: text)
                        : TextSpan(
                            children: [
                              TextSpan(text: text.substring(0, at)),
                              TextSpan(
                                text: _revealed ? secret : maskedSecret(secret!),
                                style: TextStyle(color: tone.fg, backgroundColor: tone.bg),
                              ),
                              TextSpan(text: text.substring(at + secret!.length)),
                            ],
                          ),
                    style: code,
                  ),
                ),
                const SizedBox(height: 8),
                Text(switch (f.found.place) {
                  FindingPlace.url => 'URL',
                  FindingPlace.requestHeader => t.findingRequestHeader,
                  FindingPlace.requestBody => t.bodyHint,
                  FindingPlace.responseHeader => t.findingResponseHeader,
                  FindingPlace.responseBody => t.mockResponseBodyHint,
                }, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
