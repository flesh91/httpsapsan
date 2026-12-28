import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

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
    final open = capture.openGroups;
    if (open.isEmpty) return const SizedBox.shrink();
    final top = open.first.first.found.level;
    final worst = open.where((g) => g.first.found.level == top).length;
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
                            const SizedBox(width: 8),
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

/// The row on the overview of what the user saved.
class SavedFindingsRow extends StatelessWidget {
  const SavedFindingsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: cardPanel(context),
        child: InkWell(
          key: const ValueKey('saved-findings-row'),
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: () => openSavedFindings(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
              child: Row(
                children: [
                  SizedBox(width: 32, child: Icon(savedIcon, size: 22, color: scheme.primary)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(t.findingsSaved, style: Theme.of(context).textTheme.titleSmall)),
                  const SizedBox(width: 8),
                  Text('${groupFindings(capture.savedFindings).length}', style: plain.copyWith(fontSize: 13, color: scheme.onSurfaceVariant)),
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

const savedIcon = Icons.bookmark_outline;

void openSavedFindings(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavedFindingsScreen()));

/// The findings the user saved: they are here until deleted here, whatever leaves the traffic.
class SavedFindingsScreen extends StatefulWidget {
  const SavedFindingsScreen({super.key});

  @override
  State<SavedFindingsScreen> createState() => _SavedFindingsScreenState();
}

class _SavedFindingsScreenState extends State<SavedFindingsScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(capture.refreshFindings());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: capture,
    builder: (context, _) {
      final groups = groupFindings(capture.savedFindings);
      return HidingScaffold(
        appBar: AppBar(title: screenTitle(t.findingsSaved)),
        body: (context) => groups.isEmpty
            ? EmptyState(icon: savedIcon, title: t.findingsSavedNone, text: t.findingsSavedNoneText)
            : ListView.builder(
                padding: clearOfBars(context, const EdgeInsets.fromLTRB(10, 10, 10, 16)),
                itemCount: groups.length,
                itemBuilder: (context, i) => _FindingCard(groups[i], saved: true, key: ValueKey((groups[i].first.group, groups[i].first.verdict))),
              ),
      );
    },
  );
}

/// All the findings by what the user said of them: open, confirmed, false. In each of the three the
/// worst are first, and the levels narrow them.
class FindingsScreen extends StatefulWidget {
  const FindingsScreen({super.key, this.onlyFalse = false});

  /// Opens on those marked false.
  final bool onlyFalse;

  @override
  State<FindingsScreen> createState() => _FindingsScreenState();
}

class _FindingsScreenState extends State<FindingsScreen> with SingleTickerProviderStateMixin {
  static const _tabs = [null, FindingVerdict.confirmed, FindingVerdict.falsePositive];

  List<FindingGroup> _of(FindingVerdict? v) => groupFindings(capture.findings.where((f) => f.verdict == v));

  /// The overview counts the confirmed ones, too: with no other, it leads to them.
  late final _tab = TabController(
    length: _tabs.length,
    vsync: this,
    initialIndex: widget.onlyFalse ? 2 : (_of(null).isEmpty && _of(FindingVerdict.confirmed).isNotEmpty ? 1 : 0),
  );

  @override
  void initState() {
    super.initState();
    unawaited(capture.refreshFindings());
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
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
      say(t.savedTo(await Host.saveFile('httpsapsan-false-$day.json', Uint8List.fromList(utf8.encode(text)))));
    } catch (e) {
      say(coreErrorText(e));
    }
  }

  /// Equal tabs, unless a name does not fit its third (a long language, a large text): then each
  /// takes what it needs, over the whole width while they fit it, and the row scrolls.
  TabBar _bar(BuildContext context, List<(String, int)> tabs) {
    const side = 8.0;
    final style = Theme.of(context).textTheme.titleSmall!;
    final width = MediaQuery.sizeOf(context).width;
    var widest = 0.0, all = 0.0;
    for (final (name, n) in tabs) {
      final p = TextPainter(
        text: TextSpan(text: '$name$n', style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      // With what is between the name and the count.
      final needs = p.width.ceilToDouble() + 6;
      widest = math.max(widest, needs);
      all += needs;
      p.dispose();
    }
    final fits = widest <= width / tabs.length - 2 * side;
    final apart = math.max(10.0, ((width - all) / (2 * tabs.length)).floorToDouble());
    return TabBar(
      controller: _tab,
      isScrollable: !fits,
      tabAlignment: fits ? TabAlignment.fill : TabAlignment.start,
      labelPadding: EdgeInsets.symmetric(horizontal: fits ? side : apart),
      labelStyle: style,
      unselectedLabelStyle: style,
      tabs: [
        for (final (name, n) in tabs)
          Tab(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: name),
                  const WidgetSpan(child: SizedBox(width: 6)),
                  TextSpan(text: '$n', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
              maxLines: 1,
              semanticsLabel: '$name $n',
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: capture,
    builder: (context, _) {
      final all = [for (final v in _tabs) _of(v)];
      final any = capture.findings.isNotEmpty;
      return HidingScaffold(
        appBar: AppBar(
          title: screenTitle(t.findings),
          actions: [
            if (capture.savedFindings.isNotEmpty)
              IconButton(
                key: const ValueKey('findings-saved'),
                tooltip: t.findingsSaved,
                icon: const Icon(savedIcon),
                onPressed: () => openSavedFindings(context),
              ),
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
          bottom: any ? _bar(context, [(t.findingsOpen, all[0].length), (t.findingsConfirmed, all[1].length), (t.findingsFalse, all[2].length)]) : null,
        ),
        body: (context) => any
            ? TabBarView(
                controller: _tab,
                children: [
                  _FindingsList(all[0], key: const ValueKey('findings-open'), title: t.findingsNoOpen, text: t.findingsNoOpenText),
                  _FindingsList(all[1], key: const ValueKey('findings-confirmed'), title: t.findingsNoConfirmed, text: t.findingsNoConfirmedText),
                  _FindingsList(all[2], key: const ValueKey('findings-false'), title: t.findingsNoFalse, text: t.findingsNoFalseText),
                ],
              )
            : EmptyState(icon: findingsIcon, title: t.findingsNone, text: t.findingsNoneText),
      );
    },
  );
}

/// One tab: its findings under the levels they are of. Several levels may be on; none is all.
class _FindingsList extends StatefulWidget {
  const _FindingsList(this.groups, {super.key, required this.title, required this.text});
  final List<FindingGroup> groups;

  /// What is said when there is none.
  final String title, text;

  @override
  State<_FindingsList> createState() => _FindingsListState();
}

class _FindingsListState extends State<_FindingsList> with AutomaticKeepAliveClientMixin {
  final _levels = <RiskLevel>{};

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final groups = widget.groups;
    final counts = <RiskLevel, int>{};
    for (final g in groups) {
      counts.update(g.first.found.level, (n) => n + 1, ifAbsent: () => 1);
    }
    // The last one of a level was marked or is gone: nothing to choose there.
    _levels.removeWhere((l) => !counts.containsKey(l));
    if (groups.isEmpty) return EmptyState(icon: findingsIcon, title: widget.title, text: widget.text);
    final shown = [for (final g in groups) if (_levels.isEmpty || _levels.contains(g.first.found.level)) g];
    // All of one level: no choice to offer.
    final chips = counts.length > 1;
    return ListView.builder(
      // As far under the tabs as the cards are where there are no chips.
      padding: clearOfBars(context, const EdgeInsets.only(top: 4, bottom: 16)),
      itemCount: shown.length + 1,
      itemBuilder: (context, i) {
        if (i > 0) {
          return Padding(
            key: ValueKey((shown[i - 1].first.group, shown[i - 1].first.verdict)),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: _FindingCard(shown[i - 1]),
          );
        }
        if (!chips) return const SizedBox(height: 8);
        return QuickChips(
          children: [
            for (final l in RiskLevel.values.reversed)
              if (counts[l] case final n?)
                QuickChip(
                  '${switch (l) { RiskLevel.high => t.findingsHigh, RiskLevel.medium => t.findingsMedium, RiskLevel.low => t.findingsLow }} $n',
                  key: ValueKey('findings-${l.name}'),
                  on: _levels.contains(l),
                  tone: riskTone(context, l),
                  onTap: () => setState(() => _levels.contains(l) ? _levels.remove(l) : _levels.add(l)),
                ),
          ],
        );
      },
    );
  }
}

/// What the user said of it, or that the traffic alone does not prove it.
Widget? _state(BuildContext context, FlowFinding f, FindingVerdict? verdict) => switch (verdict) {
  FindingVerdict.confirmed => Pill(t.findingConfirmed, tone: tonesOf(context).success),
  FindingVerdict.falsePositive => Pill(t.findingFalse, tone: tonesOf(context).neutral),
  null => f.unproven ? Pill(t.findingCheck, color: Theme.of(context).colorScheme.onSurfaceVariant, filled: false) : null,
};

class _FindingCard extends StatelessWidget {
  const _FindingCard(this.group, {super.key, this.saved = false});
  final FindingGroup group;

  /// One of the saved ones.
  final bool saved;

  @override
  Widget build(BuildContext context) {
    final f = group.first;
    final several = group.length > 1;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final meta = plain.copyWith(fontSize: 12, color: scheme.onSurfaceVariant);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FindingScreen(finding: f, saved: saved))),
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
                  if (f.path.isNotEmpty && !several) ...[Pill(f.method, tone: methodTone(context, f.method)), const SizedBox(width: 8)],
                  Expanded(
                    child: several
                        ? Text('${f.host} · ${t.endpointsN(group.length)}', maxLines: 2, overflow: TextOverflow.ellipsis, style: meta)
                        : Text('${f.host}${f.path}', maxLines: 1, overflow: TextOverflow.ellipsis, style: meta),
                  ),
                  // A tab says it of all in it; the saved ones are together.
                  if ((saved || f.verdict == null ? _state(context, f.found, f.verdict) : null) case final state?) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.35),
                      child: state,
                    ),
                  ],
                  if (f.flows.length > 1 && !several) ...[const SizedBox(width: 8), Text('×${f.flows.length}', style: meta)],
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
/// requests it is in, and whether it is one. In several endpoints: those, each opens on its own,
/// and what is said here is said of them all.
class FindingScreen extends StatefulWidget {
  const FindingScreen({super.key, required this.finding, this.alone = false, this.saved = false});
  final Finding finding;

  /// This endpoint only, not the others with the same problem.
  final bool alone;

  /// One of the saved ones: with a copy of its request, not those of the traffic.
  final bool saved;

  @override
  State<FindingScreen> createState() => _FindingScreenState();
}

class _FindingScreenState extends State<FindingScreen> {
  bool _revealed = false;
  bool _allEndpoints = false;

  /// What is shown; those marked together stay together.
  late FindingGroup _last = [widget.finding];
  late FindingVerdict? _verdict = widget.finding.verdict;

  /// More endpoints than this are behind "Show more".
  static const _fewEndpoints = 6;

  Future<void> _mark(FindingVerdict v) async {
    final messenger = ScaffoldMessenger.of(context);
    final before = _verdict;
    final to = before == v ? null : v;
    try {
      _verdict = to;
      await capture.markFindings(_last, to);
    } catch (e) {
      if (mounted) setState(() => _verdict = before);
      messenger.showSnackBar(SnackBar(content: Text(coreErrorText(e))));
    }
  }

  bool _saving = false;

  /// Saves what is shown, or deletes it from the saved ones once asked.
  Future<void> _save(bool on) async {
    if (_saving) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    final all = _last;
    if (!on) {
      final go = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(t.findingUnsaveTitle),
          content: Text(t.findingUnsaveText),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.cancel)),
            FilledButton(key: const ValueKey('finding-unsave-yes'), onPressed: () => Navigator.pop(context, true), child: Text(t.delete)),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }
    _saving = true;
    try {
      await capture.saveFindings(all, on);
      if (on) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(t.findingSavedText)));
      } else if (widget.saved && route != null && route.isActive) {
        // Nothing is left of it here. The user may have gone on or back meanwhile.
        route.isCurrent ? navigator.pop() : navigator.removeRoute(route);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(coreErrorText(e))));
    } finally {
      _saving = false;
    }
  }

  /// What the core has of it now; empty when its requests are gone.
  FindingGroup _now() {
    final all = widget.saved ? capture.savedFindings : capture.findings;
    if (widget.alone) return [for (final f in all) if (f.key == widget.finding.key) f];
    FindingGroup marked(FindingVerdict? v) => [for (final f in all) if (f.group == widget.finding.group && f.verdict == v) f];
    final now = marked(_verdict);
    if (now.isNotEmpty) return now;
    // Marked elsewhere: on the web page, or each on its own.
    final keys = {for (final f in _last) f.key};
    final moved = all.where((f) => keys.contains(f.key)).firstOrNull;
    if (moved == null) return const [];
    _verdict = moved.verdict;
    return marked(_verdict);
  }

  void _open(int id) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FlowDetailScreen(id: id)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: capture,
    builder: (context, _) {
      // Its requests may have been removed meanwhile: then what is known of it stays, with the mark
      // the other list has of it (it may be a saved one, or the saved one deleted).
      final now = _now();
      if (now.isNotEmpty) {
        _last = now;
        if (widget.alone) _verdict = now.first.verdict;
      } else {
        final keys = {for (final f in _last) f.key};
        final marks = {for (final f in widget.saved ? capture.findings : capture.savedFindings) if (keys.contains(f.key)) f.key: f.verdict};
        if (marks.isNotEmpty) {
          // As in [_now]: those marked on their own leave the others.
          if (!marks.containsValue(_verdict)) _verdict = marks.values.first;
          _last = [for (final f in _last) if (marks.containsKey(f.key) && marks[f.key] == _verdict) f];
        }
      }
      final group = _last;
      final f = group.first;
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;
      final muted = theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
      final flows = {for (final f in now) for (final id in f.flows) id.toInt()}.toList();
      return HidingScaffold(
        appBar: AppBar(title: screenTitle(t.finding)),
        body: (context) => ListView(
          padding: clearOfBars(context, const EdgeInsets.fromLTRB(16, 16, 16, 24)),
          children: [
            Text(findingTitle(f.found), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Pill(riskName(f.found.level), tone: riskTone(context, f.found.level)),
                if (_verdict != FindingVerdict.falsePositive) ?_state(context, f.found, _verdict),
                Text(findingRefs(f.found), style: plain.copyWith(fontSize: 12, color: scheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 16),
            if (group.length > 1) _endpoints(context, group) else _evidence(context, f, flows.lastOrNull),
            // A rule of the user's may say neither.
            for (final (title, text) in [(t.findingWhy, findingWhy(f.found)), (t.findingFix, findingFix(f.found))])
              if (text.isNotEmpty) _part(title, text, muted),
            const SizedBox(height: 20),
            if (flows.length > 1 && !widget.saved)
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
                Expanded(child: _verdictButton(FindingVerdict.confirmed, Icons.check, t.findingConfirmed, statusClassTone(context, '2xx'))),
                const SizedBox(width: 12),
                Expanded(child: _verdictButton(FindingVerdict.falsePositive, Icons.close, t.findingFalse, tonesOf(context).neutral)),
              ],
            ),
            const SizedBox(height: 12),
            _saveButton(gone: now.isEmpty),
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
  Widget _verdictButton(FindingVerdict v, IconData icon, String label, Tone tone) {
    final scheme = Theme.of(context).colorScheme;
    final on = _verdict == v;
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

  /// [gone]: its requests are, so there is nothing to copy.
  Widget _saveButton({required bool gone}) {
    final scheme = Theme.of(context).colorScheme;
    final on = capture.isSaved(_last);
    return Semantics(
      selected: on,
      child: OutlinedButton.icon(
        key: const ValueKey('finding-save'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          foregroundColor: on ? scheme.primary : scheme.onSurface,
          side: BorderSide(color: on ? scheme.primary.withValues(alpha: 0.7) : scheme.outlineVariant),
        ),
        onPressed: gone && !on ? null : () => _save(!on),
        icon: Icon(on ? Icons.bookmark : savedIcon, size: 18),
        label: FittedBox(fit: BoxFit.scaleDown, child: Text(on ? t.findingSaved : t.findingSave)),
      ),
    );
  }

  /// The endpoints that have it; a tap opens one on its own, with what was found in it.
  Widget _endpoints(BuildContext context, FindingGroup group) {
    final scheme = Theme.of(context).colorScheme;
    final meta = plain.copyWith(fontSize: 12, color: scheme.onSurfaceVariant);
    final few = !_allEndpoints && group.length > _fewEndpoints;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t.endpointsN(group.length), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Material(
          color: Colors.transparent,
          child: Ink(
            decoration: cardPanel(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, f) in group.take(few ? _fewEndpoints - 1 : group.length).indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  InkWell(
                    key: ValueKey('finding-endpoint-${f.key}'),
                    borderRadius: BorderRadius.circular(Radii.md),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FindingScreen(finding: f, alone: true, saved: widget.saved))),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                        child: Row(
                          children: [
                            Pill(f.method, tone: methodTone(context, f.method)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(breakable(f.path), semanticsLabel: f.path, style: meta.copyWith(color: scheme.onSurface)),
                            ),
                            if (f.flows.length > 1) ...[const SizedBox(width: 8), Text('×${f.flows.length}', style: meta)],
                            const SizedBox(width: 4),
                            Icon(Icons.chevron_right, size: 20, color: scheme.onSurfaceVariant),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                if (few) ...[
                  const Divider(height: 1),
                  TextButton(
                    key: const ValueKey('finding-endpoints-more'),
                    onPressed: () => setState(() => _allEndpoints = true),
                    child: Text(t.showMore),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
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
