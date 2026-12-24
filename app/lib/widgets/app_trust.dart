import 'package:flutter/material.dart';

import '../app_trust.dart';
import '../l10n.dart';
import '../main.dart';
import '../screens/own_app.dart';
import 'common.dart';

(IconData, Color) _look(BuildContext context, AppTrust trust) => switch (trust) {
      AppTrust.yes => (Icons.lock_open_rounded, tonesOf(context).successStrong),
      AppTrust.part => (Icons.lock_open_rounded, statusClassColor(context, '3xx')),
      AppTrust.no => (Icons.lock_outline_rounded, Theme.of(context).colorScheme.outline),
      AppTrust.maybe => (Icons.help_outline_rounded, Theme.of(context).colorScheme.outline),
    };

String _title(AppTrust trust) => switch (trust) {
      AppTrust.yes => t.trustYes,
      AppTrust.part => t.trustPart,
      AppTrust.no => t.tunnelledBadge,
      AppTrust.maybe => t.trustMaybe,
    };

/// What is known of the certificates [package] accepts, or null while it is not known or does not
/// apply.
AppForecast? appForecast(String package) => capture.forecastApplies ? capture.forecasts[package] : null;

/// In a few words, that not all of [package]'s requests will be decrypted. Null when all is well,
/// or nothing is known.
String? appTrustNote(String package) {
  final trust = appForecast(package)?.trust;
  return trust == null || trust == AppTrust.yes ? null : _title(trust);
}

/// Whether the requests of [package] will be decrypted, as a lock: open or closed. Nothing while
/// it is not known, or does not apply.
class AppTrustMark extends StatelessWidget {
  const AppTrustMark({super.key, required this.package});
  final String package;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: capture,
        builder: (context, _) {
          final forecast = appForecast(package);
          if (forecast == null) return const SizedBox.shrink();
          final (icon, color) = _look(context, forecast.trust);
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 10),
            child: Icon(icon, size: 20, color: color, semanticLabel: _title(forecast.trust)),
          );
        },
      );
}

/// Explains what [appForecast] says of the app.
Future<void> showAppTrust(BuildContext context, AppForecast forecast, String label) {
  final (icon, color) = _look(context, forecast.trust);
  return showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      icon: Icon(icon, color: color),
      title: Text(_title(forecast.trust)),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: Theme.of(c).textTheme.titleSmall),
          const SizedBox(height: 8),
          Text(switch (forecast.trust) {
            AppTrust.yes => t.trustYesText,
            AppTrust.part => t.trustPartText(forecast.hosts.join('\n')),
            AppTrust.no => t.trustNoText,
            AppTrust.maybe => '${t.trustMaybeText}\n\n${t.firefoxSteps}',
          }),
        ]),
      ),
      actions: [
        if (forecast.trust == AppTrust.no)
          TextButton(
            onPressed: () {
              Navigator.pop(c);
              OwnAppScreen.open(context);
            },
            child: Text(t.trustHow),
          ),
        TextButton(onPressed: () => Navigator.pop(c), child: Text(MaterialLocalizations.of(c).okButtonLabel)),
      ],
    ),
  );
}

/// What the locks in the list of apps mean.
class AppTrustLegend extends StatelessWidget {
  const AppTrustLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
      child: Wrap(spacing: 16, runSpacing: 4, children: [
        for (final trust in [AppTrust.yes, AppTrust.no])
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(_look(context, trust).$1, size: 16, color: _look(context, trust).$2),
            const SizedBox(width: 5),
            Flexible(
              child: Text(_title(trust), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ),
          ]),
        // The locks tell what the apps allow: without the certificate nothing is decrypted yet.
        if (!capture.trust.user && !capture.trust.system)
          Text(t.certNotInstalled, style: theme.textTheme.bodySmall?.copyWith(color: statusClassColor(context, '3xx'))),
      ]),
    );
  }
}
