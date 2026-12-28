import 'package:flutter/material.dart';

import '../l10n.dart';
import '../main.dart';
import '../root.dart';
import '../theme.dart';

/// What the capture shows and what it does with the traffic, before the first one. Returns whether
/// the user agreed; leaving any other way is a no, and Start asks again.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  /// Shows it, over whatever is open, and keeps the answer.
  static Future<bool> ask(BuildContext context) async {
    final agreed = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const WelcomeScreen())) ?? false;
    await capture.updateSettings((s) => s.vpnAgreed = agreed);
    return agreed;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget point(IconData icon, Color color, String title, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
              ]),
            ),
          ]),
        );
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 32, 24, 16), children: [
              Text(t.welcomeTitle, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(t.welcomeIntro, style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 28),
              point(Icons.swap_vert_rounded, accentOf(context), t.welcomeAll, t.welcomeAllText),
              point(Icons.lock_open_rounded, tonesOf(context).successStrong, t.welcomeContent, t.welcomeContentText),
              // Root is found out a moment after the certificate, which this screen waits for.
              ListenableBuilder(
                listenable: capture,
                builder: (context, _) => point(
                  Icons.lock_outline_rounded,
                  scheme.outline,
                  t.welcomeMeta,
                  !rootBuild || capture.root == RootState.absent ? t.welcomeMetaText : '${t.welcomeMetaText} ${t.welcomeRootText}',
                ),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.welcomeVpn, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Text(t.welcomeVpnText, style: theme.textTheme.bodyMedium),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.info_outline, size: 18, color: scheme.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(t.lawfulUse, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(t.agree)),
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.notNow)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Start from a button: asks first what [WelcomeScreen] says, if that was not agreed to yet.
Future<void> startCapture(BuildContext context) async {
  if (!capture.settings.mayCapture && !await WelcomeScreen.ask(context)) return;
  await capture.start();
}
