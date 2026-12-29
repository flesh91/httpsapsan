import 'dart:async';

import 'package:flutter/material.dart';

import '../host.dart';
import '../l10n.dart';
import '../main.dart';
import '../root.dart';
import '../theme.dart';
import '../updates.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';

/// Opens [url] (see [Host.openUrl]), or says that nothing on the phone does.
Future<void> openLink(BuildContext context, String url, {bool browser = false}) async {
  final messenger = ScaffoldMessenger.of(context);
  if (!await Host.openUrl(url, browser: browser)) messenger.showSnackBar(SnackBar(content: Text(t.noLinkApp)));
}

/// "33 MB".
String _megabytes(int bytes) => '${t.count((bytes / (1 << 20)).round())} ${t.unitMB}';

/// As Android's own screen of system updates: the version, whether it is the latest, and one button
/// for the next step, down to the APK of the new one.
class UpdatesScreen extends StatefulWidget {
  const UpdatesScreen({super.key, this.start = false});

  /// Goes on with the update at once: the user pressed "Update" on the overview.
  final bool start;

  @override
  State<UpdatesScreen> createState() => _UpdatesScreenState();
}

class _UpdatesScreenState extends State<UpdatesScreen> {
  /// "Just now" does not stay true.
  late final Timer _minutes = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _minutes;
    if (widget.start && capture.updates.apk) WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_download()));
  }

  /// What went wrong was read by now.
  @override
  void dispose() {
    _minutes.cancel();
    capture.updates.silent = false;
    super.dispose();
  }

  /// The user is on this screen still, and not in another app.
  bool get _here =>
      mounted && !capture.pip && (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) == AppLifecycleState.resumed;

  bool _opening = false;

  /// Sends the browser for the APK of the new version; Android installs it over this one once the
  /// user opens the file. Asks for the latest version first when the last answer is old: there may be
  /// a later one by now, or this one may be gone. Whoever left meanwhile is not sent anywhere.
  Future<void> _download() async {
    if (_opening) return;
    _opening = true;
    try {
      final u = capture.updates;
      if (u.stale && !await u.checkNow()) return;
      final version = u.available;
      if (version == null || !_here) return;
      setState(() => u.silent = false);
      await openLink(context, '${apkOf(version)}', browser: true);
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) => HidingScaffold(
    appBar: AppBar(title: screenTitle(t.updates)),
    body: (context) => ListenableBuilder(
      listenable: Listenable.merge([capture, capture.updates]),
      // In the middle of the screen, the button at its end; with large letters, or the phone on its
      // side, all of it scrolls.
      builder: (context, _) => LayoutBuilder(
        builder: (context, room) => SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: room.maxHeight, maxWidth: 480),
              child: Padding(padding: clearOfBars(context, const EdgeInsets.fromLTRB(20, 16, 20, 20)), child: _body(context)),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final u = capture.updates;
    final version = u.version ?? '';
    final out = u.available;
    // The answer of before is put away until there is a new one.
    final latest = !u.asking && !u.silent && u.upToDate;

    final title = u.asking
        ? t.versionChecking
        : out != null
        ? t.updateOut(out)
        : latest
        ? t.versionLatest
        : 'HttpSapsan $version';
    final under = [
      if (u.asking)
        'HttpSapsan $version'
      else if (out != null)
        [t.versionMine(version), if (u.size case final size?) _megabytes(size)].join(' · ')
      else ...[
        if (latest) 'HttpSapsan $version',
        // Without an answer now, this is when there was one.
        if (u.checked case final at?) u.silent ? t.versionChecked(_when(context, at)) : _checked(context, at),
      ],
    ];

    final news = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: BrandHead(height: 84)),
        const SizedBox(height: 24),
        // Read out when it changes: it is the answer to the button.
        Semantics(
          liveRegion: true,
          child: Text.rich(
            TextSpan(children: [
              // In the line, so that it stays with the words where they take two.
              if (latest)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Icon(Icons.check_circle_rounded, key: const ValueKey('updates-latest'), size: 26, color: tonesOf(context).successStrong),
                  ),
                ),
              TextSpan(text: title),
            ]),
            key: const ValueKey('updates-title'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 8),
        for (final line in under)
          Text(line, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: muted, height: 1.5)),
        if (u.asking)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.xs),
              child: LinearProgressIndicator(
                minHeight: 6,
                color: accentOf(context),
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
          )
        else if (out != null && u.apk)
          Center(
            child: TextButton(key: const ValueKey('updates-notes'), onPressed: () => openLink(context, notesOf(out)), child: Text(t.whatsNew)),
          ),
        if (u.silent) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(t.versionNoAnswer, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: tonesOf(context).danger.fg)),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
    final end = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _automatic(context),
        const SizedBox(height: 16),
        if (out != null && u.apk) ...[
          for (final line in [t.updateInBrowser, if (capture.running) t.updateStops])
            Text(line, textAlign: TextAlign.center, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
          const SizedBox(height: 12),
        ],
        _button(context, out: out),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      // The first has no height: the room left over is shared out above the news and under it.
      children: [const SizedBox(), news, end],
    );
  }

  Widget _automatic(BuildContext context) => Material(
    color: Colors.transparent,
    child: Ink(
      decoration: cardPanel(context),
      child: SwitchListTile(
        key: const ValueKey('settings-updates'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
        contentPadding: const EdgeInsets.fromLTRB(16, 0, 10, 0),
        title: Text(t.updatesSetting),
        subtitle: Text(t.updatesSettingText),
        value: capture.settings.updateCheck ?? false,
        onChanged: capture.setUpdateCheck,
      ),
    ),
  );

  /// The one next step.
  Widget _button(BuildContext context, {required String? out}) {
    final u = capture.updates;
    const size = Size.fromHeight(48);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md));
    // Also before an update, when the last answer is old.
    if (out == null || u.asking) {
      return FilledButton.tonal(
        key: const ValueKey('updates-check'),
        style: FilledButton.styleFrom(minimumSize: size, shape: shape),
        onPressed: u.asking ? null : () => unawaited(u.checkNow()),
        child: Text(t.versionCheck, textAlign: TextAlign.center),
      );
    }
    return FilledButton(
      key: const ValueKey('updates-download'),
      style: FilledButton.styleFrom(minimumSize: size, shape: shape),
      onPressed: () => unawaited(_download()),
      child: Text(t.updateDownload, textAlign: TextAlign.center),
    );
  }

  static String _checked(BuildContext context, DateTime at) {
    final gone = DateTime.now().difference(at);
    return !gone.isNegative && gone < const Duration(minutes: 1) ? t.versionCheckedNow : t.versionChecked(_when(context, at));
  }

  /// "12:26" today, "23 Dec, 12:26" on another day.
  static String _when(BuildContext context, DateTime at) {
    final words = MaterialLocalizations.of(context);
    final local = at.toLocal(), now = DateTime.now();
    final time = words.formatTimeOfDay(TimeOfDay.fromDateTime(local), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
    return DateUtils.isSameDay(local, now) ? time : '${words.formatShortMonthDay(local)}, $time';
  }
}

/// In Settings: the version of this app, and the way to the screen of updates. Google Play brings the
/// new versions itself, so there it is the version alone.
class UpdatesTile extends StatelessWidget {
  // Not const: it reads the capture.
  // ignore: prefer_const_constructors_in_immutables
  UpdatesTile({super.key});

  @override
  Widget build(BuildContext context) {
    final u = capture.updates;
    final version = u.version;
    if (version == null) return const SizedBox.shrink();
    if (!updatesBuild) {
      return ListTile(
        key: const ValueKey('settings-version'),
        leading: const Icon(Icons.info_outline_rounded),
        title: Text(t.versionTitle(version)),
      );
    }
    final out = u.available;
    return ListTile(
      key: const ValueKey('settings-version'),
      leading: Icon(Icons.system_update_rounded, color: out == null ? null : accentOf(context)),
      title: Text(t.updates),
      subtitle: Text(
        out != null
            ? t.updateOut(out)
            : u.upToDate
            ? t.versionIsLatest(version)
            : t.versionTitle(version),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (out != null)
            Container(
              key: const ValueKey('settings-update-out'),
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(color: accentOf(context), shape: BoxShape.circle),
            ),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const UpdatesScreen())),
    );
  }
}
