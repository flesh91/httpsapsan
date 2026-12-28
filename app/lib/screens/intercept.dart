import 'dart:async';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../format.dart' show coreErrorText;
import '../host.dart';
import '../intercept.dart';
import '../l10n.dart';
import '../main.dart';
import '../src/rust/api/model.dart';
import '../widgets/common.dart';
import '../widgets/leave_guard.dart';
import 'desktop.dart';
import 'mocks.dart';
import '../widgets/held.dart';
import '../widgets/undo_bar.dart';

/// Intercept on the phone: the switch, the held requests, the rules with their editor, the time
/// to decide and what happens when it runs out. Held requests are decided from their rows here
/// and on top of Traffic, on their own screen, in the floating window or in the desktop web page.

void openIntercept(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InterceptScreen()));

/// The colour of intercept being on: the warning tone, as a held request is something waiting.
Color interceptColor(BuildContext context) => warnColor(context);

/// Lets every held request go and says how many.
Future<void> releaseAllHeld(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final n = await capture.releaseAllHeld();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.interceptReleased(n)), persist: false));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(t.interceptReleaseFailed(coreErrorText(e)))));
  }
}

/// The shield in a section's header while intercept is on (or something is still held), with
/// the number of held requests. A tap opens the intercept screen.
class InterceptShield extends StatelessWidget {
  const InterceptShield({super.key});

  static bool get shown => capture.interceptOn || capture.heldCount > 0;

  @override
  Widget build(BuildContext context) {
    if (!shown) return const SizedBox.shrink();
    final color = interceptColor(context);
    final scheme = Theme.of(context).colorScheme;
    return Badge(
      key: const ValueKey('intercept-shield'),
      isLabelVisible: capture.heldCount > 0,
      alignment: AlignmentDirectional.topEnd,
      offset: const Offset(-4, 4),
      backgroundColor: color,
      textColor: scheme.brightness == Brightness.dark ? Colors.black : Colors.white,
      label: Text('${capture.heldCount}'),
      child: IconButton(
        tooltip: capture.heldCount > 0 ? t.interceptHeldNow(capture.heldCount) : t.interceptShieldTooltip,
        icon: Icon(capture.interceptOn ? Icons.shield : Icons.shield_outlined, color: color),
        onPressed: () => openIntercept(context),
      ),
    );
  }
}

/// The intercept line of the capture card on the overview: a tap on the name opens the rules, where
/// it is explained; the switch beside it (set off by a thin line, a target of its own) turns
/// intercept on or off in one touch, before Start too.
class InterceptCardRow extends StatelessWidget {
  const InterceptCardRow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final on = capture.interceptOn;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: InkWell(
                key: const ValueKey('intercept-row'),
                borderRadius: BorderRadius.circular(Radii.base),
                onTap: () => openIntercept(context),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
                  child: Row(
                    children: [
                      // As wide as the icons of the apps over it.
                      SizedBox(
                        width: 32,
                        child: Icon(on ? Icons.shield : Icons.shield_outlined, size: 22, color: on ? interceptColor(context) : scheme.onSurfaceVariant),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(t.interceptToggle, style: theme.textTheme.titleSmall)),
                      Icon(Icons.chevron_right, size: 20, color: scheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
            VerticalDivider(width: 17, thickness: 1, indent: 13, endIndent: 13, color: scheme.outlineVariant),
            Center(
              child: Switch(
                key: const ValueKey('intercept-card-switch'),
                value: on,
                onChanged: capture.setInterceptEnabled,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The intercept screen: the switch, held requests, the rules, the time to decide.
class InterceptScreen extends StatefulWidget {
  const InterceptScreen({super.key});

  @override
  State<InterceptScreen> createState() => _InterceptScreenState();
}

class _InterceptScreenState extends State<InterceptScreen> {
  /// The slider's value while it is dragged; saved when it is let go.
  double? _timer;

  void _edit([InterceptRule? rule]) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => InterceptRuleScreen(rule: rule)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: capture,
        builder: (context, _) {
          final s = capture.settings;
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final on = capture.interceptOn;
          final warn = interceptColor(context);
          Widget note(IconData icon, String text, {Color? color}) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: 18, color: color ?? scheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
              ]);
          Widget heading(String text) => Padding(
                padding: const EdgeInsets.fromLTRB(6, 16, 6, 6),
                child: Text(text, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              );
          final held = capture.interceptState?.held ?? const <HeldItem>[];
          final limits = capture.interceptLimits;
          final seconds = (_timer ?? s.interceptTimeoutS.toDouble()).round();
          return HidingScaffold(
            appBar: AppBar(title: screenTitle(t.interceptTitle)),
            body: (context) => ListView(
              padding: clearOfBars(context, const EdgeInsets.fromLTRB(10, 8, 10, 32)),
              children: [
                Card(
                  child: SwitchListTile(
                    key: const ValueKey('intercept-switch'),
                    secondary: Icon(on ? Icons.shield : Icons.shield_outlined, color: on ? warn : null),
                    title: Text(t.interceptToggle),
                    subtitle: Text(!on
                        ? t.interceptOffText
                        : capture.running || activeHoldRules(s.interceptRules) == 0
                            ? t.interceptOnText(activeHoldRules(s.interceptRules))
                            : t.interceptArmedText),
                    value: on,
                    onChanged: capture.setInterceptEnabled,
                  ),
                ),
                if (on && !s.desktopMode && !s.floating && !capture.holdsInNotifications)
                  Card(
                    key: const ValueKey('intercept-no-decider'),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        note(Icons.warning_amber_rounded, t.interceptNoDecider, color: warn),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: () =>
                                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DesktopScreen())),
                            child: Text(t.interceptOpenDesktop),
                          ),
                        ),
                      ]),
                    ),
                  ),
                if (capture.heldCount > 0)
                  Card(
                    key: const ValueKey('intercept-held'),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(t.interceptHeldNow(capture.heldCount),
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: warn)),
                        const SizedBox(height: 4),
                        // The same rows as on top of Traffic: a tap opens the request, the buttons
                        // let it through or drop it.
                        for (final h in held) HeldRow(held: h, dense: true, margin: const EdgeInsets.symmetric(vertical: 3)),
                        const SizedBox(height: 4),
                        Text(t.interceptHeldHint, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            key: const ValueKey('intercept-release-all'),
                            onPressed: () => releaseAllHeld(context),
                            child: Text(t.interceptReleaseAll),
                          ),
                        ),
                      ]),
                    ),
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      note(Icons.desktop_windows_outlined, t.interceptStageNote),
                      const SizedBox(height: 12),
                      note(Icons.speed_outlined, t.interceptQuicNote),
                    ]),
                  ),
                ),
                heading(t.interceptRules),
                if (s.interceptRules.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                    child: Text(t.interceptNoRules, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                for (final r in s.interceptRules) _RuleTile(rule: r, onTap: () => _edit(r)),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
                    child: FilledButton.tonalIcon(
                      key: const ValueKey('intercept-add-rule'),
                      onPressed: _edit,
                      icon: const Icon(Icons.add),
                      label: Text(t.interceptAddRule),
                    ),
                  ),
                ),
                // Rules that act on their own, without anyone deciding, are on their own screen.
                Card(
                  margin: const EdgeInsets.fromLTRB(4, 14, 4, 4),
                  child: ListTile(
                    key: const ValueKey('intercept-open-mocks'),
                    leading: Icon(mocksIcon, color: capture.mocksActive ? mockColor(context) : null),
                    title: Text(t.mocksTitle),
                    subtitle: Text(capture.mocksActive
                        ? t.mocksOnText(capture.mocks.rules.where((r) => r.enabled).length)
                        : t.mocksLinkText),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openMocks(context),
                  ),
                ),
                heading(t.interceptTimer),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        Expanded(
                          child: Slider(
                            key: const ValueKey('intercept-timer'),
                            min: interceptMinTimeoutS.toDouble(),
                            max: interceptMaxTimeoutS.toDouble(),
                            divisions: interceptMaxTimeoutS - interceptMinTimeoutS,
                            value: seconds.toDouble(),
                            label: t.interceptSeconds(seconds),
                            onChanged: (v) => setState(() => _timer = v),
                            onChangeEnd: (v) async {
                              await capture.setInterceptTimeout(v.round());
                              if (mounted) setState(() => _timer = null);
                            },
                          ),
                        ),
                        SizedBox(
                          width: 64,
                          child: Text(t.interceptSeconds(seconds),
                              textAlign: TextAlign.end,
                              style: plain.copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: scheme.onSurface)),
                        ),
                        const SizedBox(width: 8),
                      ]),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(t.interceptTimerText, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                      ),
                    ]),
                  ),
                ),
                heading(t.interceptAutoAction),
                Card(
                  child: RadioGroup<AutoAction>(
                    groupValue: s.interceptAutoAction,
                    onChanged: (v) {
                      if (v != null) capture.setInterceptAutoAction(v);
                    },
                    child: Column(children: [
                      for (final (a, title, text) in [
                        (AutoAction.forward, t.interceptAutoForward, null),
                        (AutoAction.synthetic, t.interceptAutoSynthetic, t.interceptAutoSyntheticText),
                        (AutoAction.abort, t.interceptAutoAbort, t.interceptAutoAbortText),
                      ])
                        RadioListTile<AutoAction>(
                          key: ValueKey('intercept-auto-${a.name}'),
                          value: a,
                          title: Text(title),
                          subtitle: text == null ? null : Text(text),
                        ),
                    ]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
                  child: Text(
                    t.interceptLimits(limits.maxHeld, limits.maxHeldPerAppHost, (limits.maxBodyBytes.toInt() / (1024 * 1024)).round()),
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          );
        },
      );
}

/// One rule in the list: what it matches, for which apps, and its switch.
class _RuleTile extends StatelessWidget {
  const _RuleTile({required this.rule, required this.onTap});
  final InterceptRule rule;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hold = rule.action == RuleAction.hold;
    final details = [
      hold ? t.interceptActionHold : t.interceptActionSkip,
      rule.apps.isEmpty ? t.interceptAnyApp : rule.apps.join(', '),
      if (rule.httpsOnly) t.interceptHttpsOnly,
    ].join(' · ');
    return Card(
      key: ValueKey('intercept-rule-${rule.id}'),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          hold ? Icons.pan_tool_outlined : Icons.do_not_disturb_on_outlined,
          color: !rule.enabled ? scheme.outline : (hold ? interceptColor(context) : scheme.onSurfaceVariant),
        ),
        title: Text(
          ruleSummary(rule),
          style: plain.copyWith(fontSize: 13.5, color: rule.enabled ? scheme.onSurface : scheme.outline),
        ),
        subtitle: Text(details, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        trailing: Switch(
          key: ValueKey('intercept-rule-switch-${rule.id}'),
          value: rule.enabled,
          onChanged: (v) => capture.setInterceptRuleEnabled(rule.id, v),
        ),
      ),
    );
  }
}

/// What a rule matches, being edited: the apps, hosts, path, methods and HTTPS only. Shared by the
/// intercept rule editor and the mock rule editor; [changed] tells the screen to check it again.
class RuleTarget extends ChangeNotifier {
  RuleTarget({List<String> apps = const [], List<String> hosts = const [], PathMatch? path, List<String> methods = const [], this.httpsOnly = false})
      : apps = {...apps},
        hosts = TextEditingController(text: hosts.join(', ')),
        pathKind = path?.kind ?? PathMatchKind.prefix,
        path = TextEditingController(text: path?.pattern ?? ''),
        methods = {...methods},
        // Apps offered as chips: the ones picked for capture, and any the rule names besides.
        appChoices = [
          ...capture.settings.onlyApps,
          for (final a in apps)
            if (!capture.settings.onlyApps.contains(a)) a,
        ];

  final Set<String> apps;
  final List<String> appChoices;
  final TextEditingController hosts;
  PathMatchKind pathKind;
  final TextEditingController path;
  final Set<String> methods;
  bool httpsOnly;
  final package = TextEditingController();

  /// Names of the installed apps, once the host has listed them.
  Map<String, String> labels = {};

  void changed() => notifyListeners();

  /// Asks the host for the apps' names (shown on the chips instead of packages).
  void loadLabels() {
    Host.listApps().then((list) {
      labels = {for (final a in list) a.package: a.label};
      notifyListeners();
    }).catchError((Object _) {});
  }

  void addPackage() {
    final p = package.text.trim();
    if (p.isEmpty) return;
    if (!appChoices.contains(p)) appChoices.add(p);
    apps.add(p);
    package.clear();
    notifyListeners();
  }

  /// What is wrong with the hosts typed, if anything.
  String? get hostsError {
    final bad = parseHosts(hosts.text).bad;
    return bad.isEmpty ? null : t.interceptHostInvalid(bad.join(', '));
  }

  /// What is wrong with the path typed, if anything.
  String? get pathError => normalizePathPattern(path.text, pathKind) == null ? t.interceptPathPrefixStar : null;

  bool get valid => hostsError == null && pathError == null;

  List<String> get appList => [for (final a in appChoices) if (apps.contains(a)) a];

  /// As the core compares them: a host without scheme or path.
  List<String> get hostList => parseHosts(hosts.text).hosts;

  /// As the core compares it: a path from "/"; null for any path.
  PathMatch? get pathMatch {
    final pattern = normalizePathPattern(path.text, pathKind) ?? '';
    return pattern.isEmpty ? null : PathMatch(kind: pathKind, pattern: pattern);
  }

  /// The methods offered as chips: the usual ones, then any other the rule names.
  List<String> get methodChoices => [...interceptMethods, ...methods.where((m) => !interceptMethods.contains(m))];

  List<String> get methodList => [for (final m in methodChoices) if (methods.contains(m)) m];

  /// What is set here, to compare: an editor asks before it loses a change.
  List<Object?> get state => [appList.join(','), package.text.trim(), hosts.text, pathKind, path.text, methodList.join(','), httpsOnly];

  @override
  void dispose() {
    hosts.dispose();
    path.dispose();
    package.dispose();
    super.dispose();
  }
}

/// The cards of what a rule matches: app, host, path, methods, and with [httpsOnlyCard] the
/// HTTPS only switch. Keys start with [keyPrefix] ("intercept-hosts", "mock-hosts").
class RuleTargetCards extends StatelessWidget {
  const RuleTargetCards({super.key, required this.target, required this.keyPrefix, this.httpsOnlyCard = true, this.httpsOnlyText, this.extra = const []});
  final RuleTarget target;
  final String keyPrefix;
  final bool httpsOnlyCard;

  /// What HTTPS only means for this kind of rule; the hold rule's text when null.
  final String? httpsOnlyText;

  /// More cards after the methods (the mock editor's query parameter).
  final List<Widget> extra;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: target,
        builder: (context, _) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final r = target;
          Widget label(String text) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(text, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              );
          Widget card(List<Widget> children) => Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                ),
              );
          final noPicked = capture.settings.onlyApps.isEmpty;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            card([
              label(t.interceptApp),
              Wrap(spacing: 8, runSpacing: 4, children: [
                ChoiceChip(
                  key: ValueKey('$keyPrefix-any-app'),
                  label: Text(t.interceptAnyApp),
                  selected: r.apps.isEmpty,
                  onSelected: (_) {
                    r.apps.clear();
                    r.changed();
                  },
                ),
                for (final p in r.appChoices)
                  FilterChip(
                    key: ValueKey('$keyPrefix-app-$p'),
                    label: Text(r.labels[p] ?? p),
                    selected: r.apps.contains(p),
                    onSelected: (v) {
                      v ? r.apps.add(p) : r.apps.remove(p);
                      r.changed();
                    },
                  ),
              ]),
              // Capturing the whole phone (or nothing picked yet): any app may be named.
              if (noPicked) ...[
                const SizedBox(height: 8),
                TextField(
                  key: ValueKey('$keyPrefix-package'),
                  controller: r.package,
                  decoration: InputDecoration(
                    hintText: t.interceptAppPackageHint,
                    isDense: true,
                    suffixIcon: IconButton(tooltip: t.interceptAddPackage, icon: const Icon(Icons.add), onPressed: r.addPackage),
                  ),
                  onChanged: (_) => r.changed(),
                  onSubmitted: (_) => r.addPackage(),
                ),
              ],
            ]),
            card([
              label(t.interceptHost),
              TextField(
                key: ValueKey('$keyPrefix-hosts'),
                controller: r.hosts,
                keyboardType: TextInputType.url,
                autocorrect: false,
                onChanged: (_) => r.changed(),
                decoration: InputDecoration(
                  hintText: t.interceptHostHint,
                  helperText: t.interceptHostHelp,
                  helperMaxLines: 4,
                  errorText: r.hostsError,
                  errorMaxLines: 4,
                ),
              ),
            ]),
            card([
              label(t.interceptPath),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final (k, text) in [(PathMatchKind.prefix, t.interceptPathPrefix), (PathMatchKind.glob, t.interceptPathGlob)])
                  ChoiceChip(
                    key: ValueKey('$keyPrefix-path-${k.name}'),
                    label: Text(text),
                    selected: r.pathKind == k,
                    onSelected: (_) {
                      r.pathKind = k;
                      r.changed();
                    },
                  ),
              ]),
              const SizedBox(height: 8),
              TextField(
                key: ValueKey('$keyPrefix-path'),
                controller: r.path,
                keyboardType: TextInputType.url,
                autocorrect: false,
                style: plain.copyWith(fontSize: 14, color: scheme.onSurface),
                onChanged: (_) => r.changed(),
                decoration: InputDecoration(
                  hintText: r.pathKind == PathMatchKind.prefix ? '/v1/transfer' : '/v1/*/transfer',
                  helperText: t.interceptPathHelp,
                  helperMaxLines: 3,
                  errorText: r.pathError,
                  errorMaxLines: 3,
                ),
              ),
            ]),
            card([
              label(t.interceptMethods),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final m in r.methodChoices)
                  FilterChip(
                    key: ValueKey('$keyPrefix-method-$m'),
                    label: Text(m, style: plain.copyWith(fontSize: 13, color: scheme.onSurface)),
                    selected: r.methods.contains(m),
                    onSelected: (v) {
                      v ? r.methods.add(m) : r.methods.remove(m);
                      r.changed();
                    },
                  ),
              ]),
              if (r.methods.isEmpty) ...[
                const SizedBox(height: 8),
                Text(t.interceptAnyMethod, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ]),
            ...extra,
            if (httpsOnlyCard)
              Card(
                child: SwitchListTile(
                  key: ValueKey('$keyPrefix-https-only'),
                  title: Text(t.interceptHttpsOnly),
                  subtitle: Text(httpsOnlyText ?? t.interceptHttpsOnlyText),
                  value: r.httpsOnly,
                  onChanged: (v) {
                    r.httpsOnly = v;
                    r.changed();
                  },
                ),
              ),
          ]);
        },
      );
}

/// Adds or edits a rule: intercept or not, the apps, hosts, path, methods, HTTPS only.
class InterceptRuleScreen extends StatefulWidget {
  const InterceptRuleScreen({super.key, this.rule});

  /// The rule edited; null for a new one.
  final InterceptRule? rule;

  @override
  State<InterceptRuleScreen> createState() => _InterceptRuleScreenState();
}

class _InterceptRuleScreenState extends State<InterceptRuleScreen> {
  late RuleAction _action = widget.rule?.action ?? RuleAction.hold;
  late final _target = RuleTarget(
    apps: widget.rule?.apps ?? const [],
    hosts: widget.rule?.hosts ?? const [],
    path: widget.rule?.path,
    methods: widget.rule?.methods ?? const [],
    httpsOnly: widget.rule?.httpsOnly ?? false,
  );

  @override
  void initState() {
    super.initState();
    _target
      ..addListener(_changed)
      ..loadLabels();
    _opened = _state;
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  bool get _valid => _target.valid;

  List<Object?> get _state => [_action, ..._target.state];
  late final List<Object?> _opened;
  bool _done = false;

  InterceptRule _build() {
    final old = widget.rule;
    return InterceptRule(
      id: old?.id ?? nextRuleId(capture.settings.interceptRules),
      enabled: old?.enabled ?? true,
      action: _action,
      apps: _target.appList,
      hosts: _target.hostList,
      path: _target.pathMatch,
      methods: _target.methodList,
      httpsOnly: _target.httpsOnly,
    );
  }

  /// While [work] is done the screen is on its way out: "back" asks nothing then.
  Future<R> _leaving<R>(Future<R> work) async {
    _done = true;
    try {
      return await work;
    } catch (_) {
      _done = false;
      rethrow;
    }
  }

  Future<void> _save() async {
    if (!_valid) return;
    // Typed but not added with "+": without it the rule would be for every app.
    _target.addPackage();
    await _leaving(capture.saveInterceptRule(_build()));
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final rule = widget.rule!;
    final messenger = ScaffoldMessenger.of(context);
    final at = await _leaving(capture.deleteInterceptRule(rule.id));
    if (!mounted) return;
    Navigator.of(context).pop();
    if (at < 0) return;
    unawaited(showUndo(messenger, SnackBar(
        content: Text(t.interceptRuleDeleted),
        // With an action it would stay until it is dismissed.
        persist: false,
        action: SnackBarAction(label: t.undo, onPressed: () => capture.restoreInterceptRule(rule, at)),
      )));
  }

  @override
  Widget build(BuildContext context) {
    return LeaveGuard(changed: () => !_done && !listEquals(_state, _opened), child: HidingScaffold(
      appBar: AppBar(
        title: screenTitle(widget.rule == null ? t.interceptNewRule : t.interceptEditRule),
        actions: [
          if (widget.rule != null)
            IconButton(
              key: const ValueKey('intercept-rule-delete'),
              tooltip: t.interceptDeleteRule,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: (context) => ListView(
        padding: clearOfBars(context, const EdgeInsets.fromLTRB(10, 8, 10, 24)),
        children: [
          // Radio rows rather than a segmented button: the labels run long in some languages.
          Card(
            child: RadioGroup<RuleAction>(
              groupValue: _action,
              onChanged: (v) => setState(() => _action = v ?? _action),
              child: Column(children: [
                for (final (a, title, text, icon) in [
                  (RuleAction.hold, t.interceptActionHold, t.interceptActionHoldText, Icons.pan_tool_outlined),
                  (RuleAction.skip, t.interceptActionSkip, t.interceptActionSkipText, Icons.do_not_disturb_on_outlined),
                ])
                  RadioListTile<RuleAction>(
                    key: ValueKey('intercept-action-${a.name}'),
                    value: a,
                    title: Text(title),
                    subtitle: Text(text),
                    secondary: Icon(icon),
                  ),
              ]),
            ),
          ),
          RuleTargetCards(target: _target, keyPrefix: 'intercept'),
        ],
      ),
      form: true,
      foot: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: const ValueKey('intercept-rule-save'),
            onPressed: _valid ? _save : null,
            child: Text(t.interceptSave),
          ),
        ),
      ),
    ));
  }
}
