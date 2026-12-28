import 'desktop.dart';
import 'package:flutter/material.dart';

import '../host.dart';
import '../l10n.dart';
import '../main.dart';
import '../root.dart';
import '../src/rust/api.dart' as core;
import '../theme.dart';
import '../widgets/live.dart';
import '../widgets/common.dart';
import '../widgets/menu_field.dart';
import 'findings.dart';
import 'security_rules.dart';
import 'updates.dart';

/// What is changed now and then: the language and the theme, how requests are watched, what is decrypted. The
/// rest is a tap away, in [AdvancedSettingsScreen] and [UndecryptedHostsScreen].
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _auto = 0;

  @override
  void initState() {
    super.initState();
    _countAuto();
  }

  Future<void> _countAuto() async {
    final n = (await core.autoBypassedHosts()).length;
    if (mounted) setState(() => _auto = n);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    // Some may have been forgotten there, or added by the capture meanwhile.
    await _countAuto();
  }

  @override
  Widget build(BuildContext context) {
    return ShownListenableBuilder(
      listenable: capture,
      builder: (context) {
        final s = capture.settings;
        return HidingScaffold(
          appBar: AppBar(title: screenTitle(t.settings)),
          body: (context) => ListView(
            children: [
              _ChoiceTile(
                icon: Icons.language,
                title: t.language,
                value: s.language,
                choices: {'system': t.languageSystem, for (final l in appLanguages) l: languageNames[l] ?? l},
                onChanged: (v) => capture.updateSettings((s) => s.language = v),
              ),
              _ChoiceTile(
                key: const ValueKey('settings-theme'),
                icon: Icons.palette_outlined,
                title: t.theme,
                value: ThemeChoice.of(s.theme).name,
                choices: {for (final c in ThemeChoice.values) c.name: t.themeName(c.name)},
                onChanged: (v) => capture.updateSettings((s) => s.theme = v),
              ),
              SwitchListTile(
                key: const ValueKey('settings-blur'),
                secondary: const Icon(Icons.blur_on),
                title: Text(t.blur),
                subtitle: Text(t.blurText),
                value: s.blur,
                onChanged: (v) => capture.updateSettings((s) => s.blur = v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.picture_in_picture_alt_outlined),
                title: Text(t.floating),
                subtitle: Text(t.floatingText),
                value: s.floating,
                onChanged: (v) => capture.updateSettings((s) => s.floating = v),
              ),
              SwitchListTile(
                key: const ValueKey('settings-hold-notify'),
                secondary: const Icon(Icons.notifications_active_outlined),
                title: Text(t.holdNotify),
                subtitle: capture.holdNotifyBlocked
                    ? Text(s.floating ? '${t.holdNotifyBlocked} ${t.holdNotifyBlockedFloating}' : t.holdNotifyBlocked,
                        style: TextStyle(color: tonesOf(context).warning.fg))
                    : Text(t.holdNotifyText),
                value: s.holdNotify,
                onChanged: capture.setHoldNotify,
              ),
              if (capture.holdNotifyBlocked)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: TextButton(onPressed: Host.openNotificationSettings, child: Text(t.openSettings)),
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.desktop_windows_outlined),
                title: Text(t.desktopMode),
                subtitle: Text(s.desktopMode ? (s.desktopWifi ? 'Wi-Fi' : 'USB') : t.desktopModeText),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(const DesktopScreen()),
              ),
              const Divider(),
              SwitchListTile(
                secondary: const Icon(Icons.https_outlined),
                title: Text(t.decryptHttps),
                // What it means to have it off is said only then.
                subtitle: s.decryptTls ? null : Text(t.decryptHttpsText),
                value: s.decryptTls,
                onChanged: (v) => capture.updateSettings((s) => s.decryptTls = v),
              ),
              ListTile(
                key: const ValueKey('settings-hosts'),
                leading: const Icon(Icons.dns_outlined),
                title: Text(t.undecryptedHosts),
                subtitle: Text(t.undecryptedHostsCounts(s.bypassHosts.length, _auto)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(const UndecryptedHostsScreen()),
              ),
              SwitchListTile(
                key: const ValueKey('settings-history'),
                secondary: const Icon(Icons.history),
                title: Text(t.keepHistory),
                subtitle: Text(t.keepHistoryText),
                value: s.keepHistory,
                onChanged: (v) => capture.updateSettings((s) => s.keepHistory = v),
              ),
              SwitchListTile(
                key: const ValueKey('settings-findings'),
                secondary: const Icon(findingsIcon),
                title: Text(t.findings),
                subtitle: Text(t.findingsText),
                value: s.findProblems,
                onChanged: (v) {
                  // Its chip is gone with it.
                  if (!v) capture.filter.onlyFindings = false;
                  capture.updateSettings((s) => s.findProblems = v);
                },
              ),
              ListTile(
                key: const ValueKey('settings-rules'),
                leading: const Icon(Icons.policy_outlined),
                title: Text(t.settingsRules),
                subtitle: Text(t.settingsRulesText),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(const SecurityRulesScreen()),
              ),
              const Divider(),
              ListTile(
                key: const ValueKey('settings-advanced'),
                leading: const Icon(Icons.tune),
                title: Text(t.advancedSettings),
                // The one switch in there that hides an attack is named here while it is on.
                subtitle: s.upstreamInsecure
                    ? Text(t.insecureOn, style: TextStyle(color: tonesOf(context).warning.fg))
                    : null,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(const AdvancedSettingsScreen()),
              ),
              // Not const: it reads the capture.
              UpdatesTile(),
              if (supportUrl != null)
                ListTile(
                  key: const ValueKey('settings-support'),
                  leading: const Icon(Icons.favorite_border_rounded),
                  title: Text(t.supportDev),
                  subtitle: Text(t.supportDevText),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 20),
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    if (!await Host.openUrl(supportUrl!)) {
                      messenger.showSnackBar(SnackBar(content: Text(t.noLinkApp)));
                    }
                  },
                ),
              ListTile(
                leading: const Icon(Icons.gavel_outlined),
                title: Text(t.licences),
                subtitle: Text(t.licencesText),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'HttpSapsan',
                  applicationLegalese: '© 2026 $copyrightHolder. $openLicence',
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.info_outline, size: 18, color: Theme.of(context).hintColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(t.lawfulUse, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor)),
                  ),
                ]),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One of several values, picked from a menu at the end of the row.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({super.key, required this.icon, required this.title, required this.value, required this.choices, required this.onChanged});
  final IconData icon;
  final String title;
  final String value;

  /// Each value and its name, in the menu's order.
  final Map<String, String> choices;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        // Half the screen at most: a long name in large text would push the title out otherwise; it is
        // cut with an ellipsis (the menu shows it whole).
        trailing: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.5),
          child: MenuField<String>(
            value: value,
            fill: false,
            labels: {
              // An explicit style so the value in the row and the entries in the menu match: without it
              // the row inherits ListTile's small trailing style and the menu its own larger one.
              for (final e in choices.entries)
                e.key: Text(e.value, style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
            },
            onChanged: onChanged,
          ),
        ),
      );
}

/// Settings for apps and servers that need something special.
class AdvancedSettingsScreen extends StatefulWidget {
  const AdvancedSettingsScreen({super.key});

  @override
  State<AdvancedSettingsScreen> createState() => _AdvancedSettingsScreenState();
}

class _AdvancedSettingsScreenState extends State<AdvancedSettingsScreen> {

  @override
  Widget build(BuildContext context) {
    return ShownListenableBuilder(
      listenable: capture,
      builder: (context) {
        final s = capture.settings;
        return HidingScaffold(
          appBar: AppBar(title: screenTitle(t.advancedSettings)),
          body: (context) => ListView(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.alt_route),
                title: Text(t.autoBypass),
                subtitle: Text(t.autoBypassText),
                value: s.autoBypass,
                onChanged: (v) => capture.updateSettings((s) => s.autoBypass = v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.bolt_outlined),
                title: Text(t.blockQuic),
                subtitle: Text(t.blockQuicText),
                value: s.blockQuic,
                onChanged: (v) => capture.updateSettings((s) => s.blockQuic = v),
              ),
              SwitchListTile(
                key: const ValueKey('settings-insecure'),
                secondary: const Icon(Icons.gpp_maybe_outlined),
                title: Text(t.insecure),
                subtitle: Text(t.insecureText),
                value: s.upstreamInsecure,
                onChanged: (v) => capture.updateSettings((s) => s.upstreamInsecure = v),
              ),
              ListTile(
                leading: const Icon(Icons.data_usage),
                title: Text(t.bodyLimit(s.bodyLimitMb)),
                subtitle: Slider(
                  min: 1,
                  max: 64,
                  divisions: 63,
                  value: s.bodyLimitMb.toDouble(),
                  onChanged: (v) => capture.updateSettings((s) => s.bodyLimitMb = v.round()),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The hosts that go through without decryption: the ones listed by hand, and under them the ones
/// left out by themselves because an app refused the certificate.
class UndecryptedHostsScreen extends StatefulWidget {
  const UndecryptedHostsScreen({super.key});

  @override
  State<UndecryptedHostsScreen> createState() => _UndecryptedHostsScreenState();
}

class _UndecryptedHostsScreenState extends State<UndecryptedHostsScreen> {
  late final _listed = TextEditingController(text: capture.settings.bypassHosts.join('\n'));

  /// What is typed there and can be no host: it would be on the list and never match.
  late List<String> _bad = nameHosts(_listed.text).bad;
  List<String> _auto = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _listed.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final hosts = await core.autoBypassedHosts();
    if (mounted) setState(() => _auto = hosts);
  }

  Future<void> _forget([String? host]) async {
    await core.forgetAutoBypass(host: host);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return HidingScaffold(
      appBar: AppBar(title: screenTitle(t.undecryptedHosts)),
      body: (context) => ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(t.neverDecrypt, style: Theme.of(context).textTheme.titleSmall),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _listed,
              maxLines: 6,
              minLines: 3,
              decoration: InputDecoration(
                hintText: '*.googleapis.com\nbank.example.com',
                helperText: t.bypassHelper,
                errorText: _bad.isEmpty ? null : t.hostInvalid(_bad.join(', ')),
                errorMaxLines: 4,
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) {
                final (:hosts, :bad) = nameHosts(v);
                setState(() => _bad = bad);
                capture.updateSettings((s) => s.bypassHosts = hosts);
              },
            ),
          ),
          if (_auto.isNotEmpty) ...[
            const Divider(),
            ListTile(
              title: Text(t.autoBypassed(_auto.length)),
              subtitle: Text(t.autoBypassedText),
              // At most 40% of the screen, so in large text the label wraps instead of taking the tile.
              trailing: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
                child: TextButton(onPressed: _forget, child: Text(t.resetAll, textAlign: TextAlign.center)),
              ),
            ),
            for (final h in _auto)
              ListTile(
                dense: true,
                title: Text(h),
                trailing: IconButton(tooltip: t.delete, icon: const Icon(Icons.close), onPressed: () => _forget(h)),
              ),
          ],
        ],
      ),
    );
  }
}

/// Asks the root manager for root (from a press only: it runs su). When su is still nowhere to be
/// seen, says what to do in the root manager, since no prompt came and nothing else changed.
Future<void> askRoot(BuildContext context) async {
  final state = await capture.requestRoot();
  if (state == RootState.absent && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.rootStillMissing)));
  }
}

/// Where root stands, with a button that asks the root manager, or checks a grant again (the
/// root manager remembers it, so no prompt). Asking runs su, so it happens only from here and the
/// certificate screen.
class RootAccessTile extends StatelessWidget {
  const RootAccessTile({super.key, required this.root, required this.asking});
  final RootState root;
  final bool asking;

  @override
  Widget build(BuildContext context) {
    final label = switch (root) {
      RootState.granted => t.checkRootAgain,
      RootState.present => t.askRoot,
      RootState.denied => t.askRootAgain,
      RootState.absent => t.iHaveRoot,
    };
    return ListTile(
      leading: const Icon(Icons.admin_panel_settings_outlined),
      title: Text(t.rootAccess),
      subtitle: Text(asking ? t.askingRoot : t.rootStateText(root.name)),
      trailing: asking
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
          // At most 40% of the screen, so in large text the label wraps instead of taking the tile.
          : ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
              child: TextButton(onPressed: () => askRoot(context), child: Text(label, textAlign: TextAlign.center)),
            ),
    );
  }
}
