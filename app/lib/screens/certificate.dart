import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../host.dart';
import '../l10n.dart';
import '../main.dart';
import '../root.dart';
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart' show CaInfo;
import '../widgets/common.dart';
import 'own_app.dart';
import 'settings.dart' show askRoot;

class CertificateScreen extends StatefulWidget {
  const CertificateScreen({super.key});

  @override
  State<CertificateScreen> createState() => _CertificateScreenState();
}

class _CertificateScreenState extends State<CertificateScreen>
    with WidgetsBindingObserver {
  bool _working = false;

  /// How to install by hand here; null until the phone answered.
  CaGuide? _guide;

  /// Where the certificate was saved, since this screen is open.
  String? _saved;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    capture.refreshTrust();
    _readGuide();
  }

  Future<void> _readGuide() async {
    try {
      final guide = await Host.caGuide();
      if (mounted) setState(() => _guide = guide);
    } catch (e) {
      debugPrint('guide: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from Settings: the user may have installed it.
    if (state != AppLifecycleState.resumed) return;
    capture.refreshTrust();
    _readGuide(); // a screen lock may have been set
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _run(Future<String?> Function() action) async {
    setState(() => _working = true);
    try {
      final msg = await action();
      if (msg != null) _say(msg);
    } catch (e) {
      // root_unavailable: the kept grant stopped working; the screen now offers to ask again.
      _say(
        rootBuild && e is PlatformException && e.code == 'root_unavailable'
            ? t.rootLost
            : '$e',
      );
    } finally {
      if (mounted) setState(() => _working = false);
      capture.refreshTrust();
    }
  }

  Future<void> _confirmRemove(String subjectHash) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.removeCaQuestion),
        content: Text(t.removeCaText),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
              foregroundColor: Theme.of(c).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.removeShort),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() async {
      await Host.removeSystemCa(subjectHash);
      return t.removedCa;
    });
  }

  String _rootText(RootState root) => switch (root) {
        _ when capture.rootAsking => t.askingRoot,
        RootState.granted => t.rootGranted,
        RootState.present => t.rootPresent,
        RootState.denied => t.rootDenied,
        RootState.absent => t.rootMissing,
      };

  /// Having su is not having root: su runs only from this press (the root manager may ask),
  /// never by itself.
  Widget _rootButton(RootState root) => (root == RootState.absent ? OutlinedButton.icon : FilledButton.icon)(
        onPressed: capture.rootAsking || _working ? null : () => askRoot(context),
        icon: const Icon(Icons.admin_panel_settings_outlined),
        label: Text(switch (root) {
          RootState.present => t.askRoot,
          RootState.denied => t.askRootAgain,
          _ => t.iHaveRoot,
        }),
      );

  /// Installing by hand: save the file, then pick it in Settings, by the names this phone uses.
  /// The steps stay readable here, so they are separate from the button that leaves for Settings.
  List<Widget> _byHand(CaInfo ca) {
    final small = Theme.of(context).textTheme.bodySmall;
    final guide = _guide;
    final steps = guide?.steps ?? const <String>[];
    void open() => _run(() async {
          await Host.openCertInstaller(ca.der, 'HttpSapsan CA');
          return null;
        });
    return [
      if (guide != null && !guide.secure) ...[
        Text(t.caNeedsLock, style: small?.copyWith(color: statusClassColor(context, '3xx'))),
        const SizedBox(height: 12),
      ],
      // Before Android 11 the system takes the certificate from the app at once.
      if (guide?.direct ?? false)
        FilledButton.icon(onPressed: _working ? null : open, icon: const Icon(Icons.download), label: Text(t.caInstallTitle))
      else ...[
        _Step(
          number: 1,
          done: _saved != null,
          title: t.caSave,
          children: [
            if (_saved != null) ...[Text(t.savedTo(_saved!), style: small), const SizedBox(height: 6)],
            FilledButton.tonal(
              onPressed: _working
                  ? null
                  : () => _run(() async {
                        final path = await Host.saveFile(
                            'httpsapsan-ca-${ca.subjectHash}.crt', 'application/x-x509-ca-cert', utf8.encode(ca.pem));
                        if (mounted) setState(() => _saved = path);
                        return null;
                      }),
              child: Text(t.savePart),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _Step(
          number: 2,
          title: t.caInstall,
          children: [
            Text(steps.isEmpty ? t.userInstallSteps : steps.join(' › '),
                style: steps.isEmpty ? small : small?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(t.caPick, style: small),
            if (steps.length > 1) ...[const SizedBox(height: 6), Text(t.caOtherPath(steps[steps.length - 2]), style: small)],
            const SizedBox(height: 8),
            FilledButton.tonal(onPressed: _working ? null : open, child: Text(t.openSettings)),
          ],
        ),
      ],
    ];
  }

  /// Without root the app cannot take the old certificate out of the user store: the user is
  /// shown where to.
  Future<void> _oldCaLeft(String name) async {
    final open = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.oldCaTitle),
        content: Text(t.oldCaText(name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.notNow)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.openCerts)),
        ],
      ),
    );
    if (open == true) await Host.openUserCertificates();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: capture,
      builder: (context, _) {
        final ca = capture.ca;
        final theme = Theme.of(context);
        if (ca == null)
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          );
        final root = capture.root;
        final granted = root == RootState.granted;
        // No sign of root: installing by hand is the way, and root an aside.
        // The Play build cannot use root: always by hand, wherever the certificate is.
        final manual = !rootBuild || (root == RootState.absent && !capture.trust.system);
        final trusted = capture.trust.user || capture.trust.system;
        return Scaffold(
          appBar: AppBar(title: Text(t.certificate)),
          body: ListView(
            padding: clearOfNavBar(context, const EdgeInsets.all(16)),
            children: [
              // Always there, or the cards below would shift by one and fold themselves.
              SizedBox(height: 4, child: _working ? const LinearProgressIndicator() : null),
              Text(ca.commonName, style: theme.textTheme.titleLarge),
              // The system store is out of reach without root: not a word of it then.
              if (!manual) Text(t.storeName('${ca.subjectHash}.0'), style: theme.textTheme.bodySmall),
              const SizedBox(height: 12),
              _TrustChip(label: t.userStore, ok: capture.trust.user),
              if (!manual || capture.trust.system) ...[
                const SizedBox(height: 6),
                _TrustChip(label: t.systemStore, ok: capture.trust.system),
              ],
              const SizedBox(height: 4),
              Text(manual && trusted ? t.caUserDone : t.certIntro, style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              // The way that applies here first, in a card of its own; the other one folded below.
              if (manual && trusted)
                _Folded(icon: Icons.download_outlined, title: t.reinstall, children: _byHand(ca))
              else if (manual)
                _Section(icon: Icons.download_outlined, title: t.caInstallTitle, children: _byHand(ca))
              else if (rootBuild && granted)
                _Section(
                  icon: Icons.verified_user_outlined,
                  title: t.systemInstallTitle,
                  text: t.installNowHint,
                  children: [
                    FilledButton.icon(
                      onPressed: _working
                          ? null
                          : () => _run(() async {
                              final out = await Host.installSystemCa(ca.pem, ca.subjectHash);
                              await core.forgetAutoBypass();
                              return out.trim().isEmpty
                                  ? t.installedUntilReboot
                                  : '${t.installedUntilReboot}: ${out.trim()}';
                            }),
                      icon: const Icon(Icons.bolt),
                      label: Text(capture.trust.system ? t.reinstall : t.installNow),
                    ),
                    Wrap(spacing: 4, children: [
                      TextButton.icon(
                        onPressed: _working
                            ? null
                            : () => _run(() async => t.moduleSaved(await Host.buildModule(ca.pem, ca.subjectHash))),
                        icon: const Icon(Icons.extension_outlined, size: 18),
                        label: Text(t.saveModuleShort),
                      ),
                      // Only when there is something to remove; asked first, like a new CA.
                      if (capture.trust.user || capture.trust.system)
                        TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                          onPressed: _working ? null : () => _confirmRemove(ca.subjectHash),
                          icon: const Icon(Icons.remove_circle_outline, size: 18),
                          label: Text(t.removeShort),
                        ),
                    ]),
                  ],
                )
              else if (rootBuild)
                _Section(
                  icon: Icons.admin_panel_settings_outlined,
                  title: t.withRoot,
                  text: _rootText(root),
                  children: [_rootButton(root)],
                ),
              if (rootBuild && !manual) ...[
                const SizedBox(height: 12),
                _Folded(
                  icon: Icons.download_outlined,
                  title: t.withoutRoot,
                  initiallyExpanded: !granted,
                  children: [Text(t.withoutRootText, style: theme.textTheme.bodySmall), const SizedBox(height: 14), ..._byHand(ca)],
                ),
              ],
              const SizedBox(height: 8),
              _Folded(
                icon: Icons.public,
                title: 'Firefox',
                children: [Text(t.firefoxSteps, style: theme.textTheme.bodySmall)],
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: const Icon(Icons.code, size: 20),
                  title: Text(t.ownApp, style: theme.textTheme.titleSmall),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => OwnAppScreen.open(context),
                ),
              ),
              const SizedBox(height: 8),
              _Folded(
                icon: Icons.help_outline,
                title: t.stillRefuse,
                children: [Text(t.stillRefuseText, style: theme.textTheme.bodySmall)],
              ),
              if (rootBuild && manual) ...[
                const SizedBox(height: 8),
                _Folded(
                  icon: Icons.admin_panel_settings_outlined,
                  title: t.withRoot,
                  children: [Text(_rootText(root), style: theme.textTheme.bodySmall), const SizedBox(height: 10), _rootButton(root)],
                ),
              ],
              const Divider(height: 32),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                onPressed: _working
                    ? null
                    : () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: Text(t.newCertQuestion),
                            content: Text(rootBuild && granted ? t.newCertRootText : t.newCertText),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(c, false),
                                child: Text(t.cancel),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(c, true),
                                child: Text(t.makeNew),
                              ),
                            ],
                          ),
                        );
                        if (ok != true) return;
                        final left = capture.trust.user && !granted ? ca.commonName : null;
                        await _run(() async {
                          await capture.regenerateCa();
                          if (mounted) setState(() => _saved = null);
                          return t.newCertDone;
                        });
                        if (left != null && mounted && capture.ca?.commonName != left) await _oldCaLeft(left);
                      },
                icon: const Icon(Icons.refresh),
                label: Text(t.newCert),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TrustChip extends StatelessWidget {
  const _TrustChip({required this.label, required this.ok});
  final String label;
  final bool ok;

  /// A store's state as a frame across the width.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.base),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(children: [
        Icon(
          ok ? Icons.check_circle : Icons.cancel_outlined,
          size: 20,
          color: ok ? statusClassColor(context, '2xx') : scheme.outline,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text('$label: ${t.trusted(ok)}', style: Theme.of(context).textTheme.labelLarge)),
      ]),
    );
  }
}


/// One way to install, in a card: what it does and its buttons.
class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, this.text, required this.children});
  final IconData icon;
  final String title;
  final String? text;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(icon, size: 20, color: accentOf(context)),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
          ]),
          const SizedBox(height: 6),
          if (text != null) ...[Text(text!, style: theme.textTheme.bodySmall), const SizedBox(height: 6)],
          const SizedBox(height: 6),
          ...children,
        ]),
      ),
    );
  }
}

/// A numbered step of installing by hand; a check instead of the number once [done].
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.children, this.done = false});
  final int number;
  final String title;
  final bool done;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (done)
        Icon(Icons.check_circle, size: 24, color: statusClassColor(context, '2xx'))
      else
        CircleAvatar(
          radius: 12,
          backgroundColor: scheme.primaryContainer,
          child: Text('$number',
              textScaler: TextScaler.noScaling,
              style: theme.textTheme.labelMedium?.copyWith(color: scheme.onPrimaryContainer)),
        ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          ...children,
        ]),
      ),
    ]);
  }
}

/// A way that does not apply now, or help: folded, opened on demand.
class _Folded extends StatelessWidget {
  const _Folded({required this.icon, required this.title, required this.children, this.initiallyExpanded = false});
  final IconData icon;
  final String title;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          leading: Icon(icon, size: 20),
          title: Text(title, style: Theme.of(context).textTheme.titleSmall),
          initiallyExpanded: initiallyExpanded,
          shape: const Border(),
          collapsedShape: const Border(),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
}
