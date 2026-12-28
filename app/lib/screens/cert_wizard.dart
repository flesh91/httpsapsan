import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../host.dart';
import '../l10n.dart';
import '../main.dart';
import '../root.dart';
import '../src/rust/api.dart' as core;
import '../src/rust/api/model.dart' show CaInfo;
import '../theme.dart';
import '../widgets/common.dart' show HidingScaffold, clearOfHeader;
import 'settings.dart' show askRoot;

enum _Page { why, save, settings, done }

/// Installing the certificate, one step on the screen at a time: for the first start and for
/// whoever is told that it is missing. Everything else about it is on the Certificate screen.
class CertWizard extends StatefulWidget {
  const CertWizard({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CertWizard()));

  @override
  State<CertWizard> createState() => _CertWizardState();
}

class _CertWizardState extends State<CertWizard> with WidgetsBindingObserver {
  _Page _page = _Page.why;
  bool _working = false;

  /// How to install by hand on this phone; null until it answered.
  CaGuide? _guide;

  /// The name of the saved file, to look for in Settings.
  String? _file;

  /// Settings were opened from here: coming back without the certificate gets a word about it.
  bool _left = false;
  bool _notYet = false;

  bool get _trusted => capture.trust.user || capture.trust.system;

  /// The Play build cannot use root; elsewhere it is offered where there is a sign of it.
  bool get _rootWay => rootBuild && capture.root != RootState.absent;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _readGuide();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _readGuide(); // a screen lock may have been set
    _look();
  }

  /// Whether the certificate is there by now.
  Future<void> _look() async {
    try {
      await capture.refreshTrust();
    } catch (e) {
      debugPrint('trust: $e');
      return;
    }
    if (!mounted || _page == _Page.done) return;
    setState(() {
      if (_trusted) {
        _page = _Page.done;
      } else {
        _notYet = _left;
      }
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _working = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        final lost = rootBuild && e is PlatformException && e.code == 'root_unavailable';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lost ? t.rootLost : '$e')));
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  /// su runs only from this press: the root manager may ask.
  Future<void> _byRoot(CaInfo ca) => _run(() async {
        if (capture.root != RootState.granted) await askRoot(context);
        if (!mounted || capture.root != RootState.granted) return;
        await Host.installSystemCa(ca.pem, ca.subjectHash);
        await core.forgetAutoBypass();
        await _look();
      });

  Future<void> _save(CaInfo ca) => _run(() async {
        final path = await Host.saveFile(
            'httpsapsan-ca-${ca.subjectHash}.crt', utf8.encode(ca.pem));
        if (!mounted) return;
        setState(() {
          _file = path.split('/').last;
          _page = _Page.settings;
        });
      });

  Future<void> _openSettings(CaInfo ca) => _run(() async {
        _left = true;
        await Host.openCertInstaller(ca.der, 'HttpSapsan CA');
      });

  /// Before Android 11 the system takes the certificate from the app: nothing to save or to find.
  bool get _direct => _guide?.direct ?? false;

  void _back() => setState(() {
        _notYet = false;
        _page = _page == _Page.settings && !_direct ? _Page.save : _Page.why;
      });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: capture,
        builder: (context, _) {
          final ca = capture.ca;
          final last = _page == _Page.why || _page == _Page.done;
          return PopScope(
            canPop: last,
            onPopInvokedWithResult: (popped, _) {
              if (!popped) _back();
            },
            child: HidingScaffold(
              appBar: AppBar(
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(4),
                  child: _working || ca == null || capture.rootAsking
                      ? const LinearProgressIndicator()
                      : const SizedBox(height: 4),
                ),
              ),
              body: (context) => ca == null
                  ? const SizedBox()
                  : SafeArea(
                      top: false,
                      child: Column(children: [
                        Expanded(
                          child: ListView(
                            key: ValueKey(_page),
                            padding: clearOfHeader(context, const EdgeInsets.fromLTRB(24, 16, 24, 16)),
                            children: _content(context),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _buttons(ca)),
                        ),
                      ]),
                    ),
            ),
          );
        },
      );

  List<Widget> _content(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final warn = warnColor(context);
    final (icon, title, text) = switch (_page) {
      _Page.why => (Icons.lock_open_rounded, t.certWhy, t.certWhyText),
      _Page.save => (Icons.download_rounded, t.caSave, t.certSaveText),
      _Page.settings when _direct => (Icons.settings_outlined, t.caInstallTitle, null),
      _Page.settings => (Icons.settings_outlined, t.caInstall, null),
      _Page.done => (
          Icons.check_rounded,
          t.certDone,
          rootBuild && capture.trust.system ? t.certDoneSystem : t.certDoneUser,
        ),
    };
    final steps = _guide?.steps ?? const <String>[];
    return [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
          child: Icon(icon, size: 32, color: scheme.onPrimaryContainer),
        ),
      ),
      const SizedBox(height: 20),
      Text(title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      if (text != null) Text(text, style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
      if (_page == _Page.why && rootBuild && capture.root == RootState.denied && !capture.rootAsking)
        _Note(color: warn, text: t.rootDenied),
      if (_page == _Page.settings) ...[
        if (!(_guide?.secure ?? true)) _Note(color: warn, text: t.caNeedsLock),
        if (_notYet) _Note(color: warn, text: t.certNotYet),
        if (!_direct) ...[
          const SizedBox(height: 8),
          if (steps.isEmpty) ...[
            Text(t.userInstallSteps, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 12),
            Text(t.certPickFile(_file ?? ''), style: theme.textTheme.bodyLarge),
          ] else ...[
            for (final (i, step) in [...steps, t.certPickFile(_file ?? '')].indexed) _Row(number: i + 1, text: step),
            if (steps.length > 1)
              Text(t.caOtherPath(steps[steps.length - 2]),
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ],
      ],
    ];
  }

  List<Widget> _buttons(CaInfo ca) {
    final busy = _working || capture.rootAsking;
    void byHand() => setState(() => _page = _direct ? _Page.settings : _Page.save);
    return switch (_page) {
      _Page.why => [
          if (_rootWay) ...[
            FilledButton(onPressed: busy ? null : () => _byRoot(ca), child: Text(t.certByRoot)),
            const SizedBox(height: 4),
            OutlinedButton(onPressed: busy ? null : byHand, child: Text(t.certByHand)),
          ] else
            FilledButton(onPressed: busy ? null : byHand, child: Text(t.certNext)),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(t.notNow)),
        ],
      _Page.save => [FilledButton(onPressed: busy ? null : () => _save(ca), child: Text(t.savePart))],
      _Page.settings => [
          FilledButton(
            onPressed: busy ? null : () => _openSettings(ca),
            child: Text(_direct ? t.certInstall : t.openSettings),
          ),
        ],
      _Page.done => [FilledButton(onPressed: () => Navigator.pop(context), child: Text(t.done))],
    };
  }
}

/// What stands in the way, in the tone of a warning.
class _Note extends StatelessWidget {
  const _Note({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ]),
      );
}

/// One thing to press in Settings, by the name it has there.
class _Row extends StatelessWidget {
  const _Row({required this.number, required this.text});
  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: scheme.primaryContainer,
          child: Text('$number',
              textScaler: TextScaler.noScaling,
              style: theme.textTheme.labelMedium?.copyWith(color: scheme.onPrimaryContainer)),
        ),
        const SizedBox(width: 16),
        Expanded(child: Text(text, style: theme.textTheme.titleMedium)),
      ]),
    );
  }
}
