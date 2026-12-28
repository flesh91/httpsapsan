import 'dart:async';

import 'package:flutter/material.dart';

import '../host.dart';
import '../l10n.dart';
import '../main.dart';
import '../widgets/app_trust.dart';
import '../widgets/common.dart';
import '../widgets/undo_bar.dart';
import 'home.dart';

/// Which apps the picker lists.
enum _Kind { user, system }

/// Adds one app to capture: a tap on an app adds it and goes back with its name. Apps already
/// in the list carry a check and stay as they are. On top, the whole phone as a choice of its
/// own: it and the apps exclude each other (choosing it clears the list, an app ends it).
class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  List<InstalledApp>? _apps;
  _Kind _kind = _Kind.user;
  String _query = '';

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The last known list at once, the phone's own a moment later.
    _apps = Host.knownApps;
    _load();
    // Back from the store with a new app: the open list shows it too.
    _lifecycle = AppLifecycleListener(onResume: _load);
  }

  int _loads = 0;

  Future<void> _load() async {
    final load = ++_loads;
    final List<InstalledApp> a;
    try {
      a = await Host.listApps(refresh: true);
    } catch (e) {
      debugPrint('apps: $e');
      return;
    }
    if (!mounted || load != _loads) return;
    setState(() => _apps = a);
    // Those of the first list; the system's own are looked at only when they are shown.
    final users = [for (final x in a) if (_isUser(x, const {})) x.package];
    unawaited(capture.checkForecasts(users).then((_) => mounted ? setState(() {}) : null));
  }

  /// Apps taken out here whose requests wait to be deleted: hidden until the screen closes, so a
  /// second tap brings them back. The value is the hiding's token (see [Capture.hideAppFlows]).
  final Map<String, int> _removed = {};
  ScaffoldMessengerState? _messenger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    // The removal note speaks of this screen's taps: it goes with it.
    _messenger?.hideCurrentSnackBar();
    for (final e in _removed.entries) {
      capture.deleteAppFlows(e.key, e.value);
    }
    super.dispose();
  }

  /// A tap picks an app or takes it out again; the screen stays open for more.
  Future<void> _toggle(InstalledApp a) async {
    final picked = capture.settings.onlyApps;
    if (!picked.contains(a.package)) {
      _removed.remove(a.package);
      // Ends the whole-phone choice; a running capture picks up the new list.
      await capture.addScopeApp(a.package);
      _messenger?.hideCurrentSnackBar();
      if (mounted) setState(() {});
      return;
    }
    // The last choice of a running capture: as on the overview, only by stopping it.
    if (capture.running && picked.length == 1 && !await confirmStopForEmptyScope(context)) return;
    final flows = capture.appFlowCount(a.package);
    _removed[a.package] = capture.hideAppFlows(a.package);
    await capture.removeScopeApp(a.package);
    capture.scheduleRestart();
    if (!mounted) return;
    setState(() {});
    // Its requests go with it, as on the overview; a second tap keeps them.
    if (_messenger case final m?) {
      unawaited(showUndo(m, SnackBar(
        content: Text(flows == 0 ? t.appRemoved(a.label) : t.appRemovedWithFlows(a.label, flows)),
        persist: false,
        action: SnackBarAction(label: t.undo, onPressed: () => _toggle(a)),
      )));
    }
  }

  /// The whole phone instead of the picked apps: with apps in the list, not without asking.
  Future<void> _chooseWholePhone() async {
    final picked = capture.settings.onlyApps.length;
    if (picked > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(t.wholePhoneConfirmTitle),
          content: Text(t.wholePhoneConfirmText(picked)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.wholePhone)),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    await capture.chooseWholePhone();
    if (mounted) Navigator.of(context).pop(t.wholePhone);
  }

  void _show(_Kind kind) {
    setState(() => _kind = kind);
    if (kind != _Kind.system) return;
    final all = [for (final a in _apps ?? const <InstalledApp>[]) if (a.system) a.package];
    unawaited(capture.checkForecasts(all));
  }

  /// User apps are the ones a person opens: not system, or system with a launcher entry (Chrome,
  /// Gmail), and whatever is already in the list.
  bool _isUser(InstalledApp a, Set<String> picked) => !a.system || a.launchable || picked.contains(a.package);

  @override
  Widget build(BuildContext context) {
    final picked = capture.settings.onlyApps.toSet();
    final wholePhone = capture.settings.captureWholePhone;
    final q = _query.trim().toLowerCase();
    final all = _apps ?? const <InstalledApp>[];
    bool matches(InstalledApp a) => q.isEmpty || a.label.toLowerCase().contains(q) || a.package.toLowerCase().contains(q);
    final found = all.where(matches).toList();
    final users = found.where((a) => _isUser(a, picked)).length;
    final systems = found.where((a) => a.system).length;
    final apps = found
        .where((a) => switch (_kind) {
              _Kind.user => _isUser(a, picked),
              _Kind.system => a.system,
            })
        .toList()
      ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return HidingScaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.addApp),
          Text(wholePhone ? t.wholePhone : t.inListN(picked.length), style: theme.textTheme.labelSmall?.copyWith(color: HeaderColors.of(context).muted)),
        ]),
      ),
      body: (context) => _apps == null
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: clearOfHeader(context, const EdgeInsets.only(bottom: 24)),
              itemCount: apps.length + 1,
              itemBuilder: (_, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(10, 12, 10, 4),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      _WholePhoneTile(on: wholePhone, onTap: _chooseWholePhone),
                      const SizedBox(height: 12),
                      TextField(
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: t.searchApps,
                          prefixIcon: const Icon(Icons.search, size: 20),
                          filled: true,
                          fillColor: scheme.surfaceContainerLow,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Radii.base),
                            borderSide: BorderSide(color: scheme.outline),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Radii.base),
                            borderSide: BorderSide(color: scheme.outline),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Radii.base),
                            borderSide: BorderSide(color: scheme.primary, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Two halves across the width.
                      Row(children: [
                        for (final (k, label) in [
                          (_Kind.user, t.userAppsN(users)),
                          (_Kind.system, t.systemAppsN(systems)),
                        ]) ...[
                          if (k != _Kind.user) const SizedBox(width: 8),
                          Expanded(child: _KindChip(label: label, on: _kind == k, onTap: () => _show(k))),
                        ],
                      ]),
                      if (capture.forecastApplies) const AppTrustLegend(),
                      if (q.isNotEmpty && apps.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 24),
                          child: Text(
                            t.noMatches,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                      const SizedBox(height: 2),
                    ]),
                  );
                }
                final a = apps[index - 1];
                return _AppTile(app: a, added: picked.contains(a.package), onTap: () => _toggle(a));
              },
            ),
      bottomNavigationBar: _apps == null
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                key: const ValueKey('apps-done'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(t.done),
              ),
            ),
    );
  }
}

/// The whole phone, as a card above the apps: what it gives up under its title. Marked while
/// chosen; a tap chooses it.
class _WholePhoneTile extends StatelessWidget {
  const _WholePhoneTile({required this.on, required this.onTap});
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: const ValueKey('whole-phone-choice'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        side: BorderSide(color: on ? tonesOf(context).successStrong : scheme.outlineVariant, width: on ? 1.5 : 1),
      ),
      color: on ? tonesOf(context).success.bg.withValues(alpha: 0.35) : null,
      child: InkWell(
        onTap: on ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(Radii.sm)),
              child: Icon(Icons.smartphone_rounded, color: scheme.onPrimaryContainer),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(t.wholePhoneTitle, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  if (on) Pill(t.chosenBadge, tone: statusClassTone(context, '2xx')),
                ]),
                const SizedBox(height: 4),
                Text(t.wholePhoneNote, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
              ]),
            ),
            const SizedBox(width: 8),
            PickMark(on: on),
          ]),
        ),
      ),
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: on ? scheme.primary : scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.xs),
        side: BorderSide(color: on ? scheme.primary : scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Center(
            heightFactor: 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: on ? scheme.onPrimary : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One app as a card: icon, name with badges, package; a tap picks it or takes it out, a picked
/// one is green.
class _AppTile extends StatelessWidget {
  const _AppTile({required this.app, required this.added, required this.onTap});
  final InstalledApp app;
  final bool added;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final a = app;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        side: BorderSide(color: added ? tonesOf(context).successStrong : scheme.outlineVariant, width: added ? 1.5 : 1),
      ),
      color: added ? tonesOf(context).success.bg.withValues(alpha: 0.35) : null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.sm),
              child: AppIcon(package: a.package, size: 40),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(
                      a.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (added) ...[const SizedBox(width: 8), Pill(t.addedBadge, tone: statusClassTone(context, '2xx'))],
                  if (a.system) ...[const SizedBox(width: 8), Pill(t.systemBadge, tone: statusClassTone(context, ''))],
                  if (a.debuggable) ...[const SizedBox(width: 8), Pill(t.debuggable, tone: warnTone(context))],
                ]),
                const SizedBox(height: 2),
                Text(
                  a.package,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: plain.copyWith(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ]),
            ),
            const SizedBox(width: 8),
            AppTrustMark(package: a.package),
            PickMark(on: added),
          ]),
        ),
      ),
    );
  }
}

/// Picked or not, as a round mark: an empty ring, or a green disc with a tick.
class PickMark extends StatelessWidget {
  const PickMark({super.key, required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) {
    final green = tonesOf(context).successStrong;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? green : Colors.transparent,
        border: Border.all(color: on ? green : Theme.of(context).colorScheme.outline, width: 2),
      ),
      child: on ? const Icon(Icons.check_rounded, size: 18, color: Colors.white) : null,
    );
  }
}
