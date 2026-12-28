import 'package:flutter/material.dart';

import '../l10n.dart';
import '../main.dart';
import '../root.dart';
import '../screens/updates.dart';
import '../theme.dart';
import '../updates.dart';
import 'brand.dart';
import 'common.dart';

/// On the overview: asks once whether to look for new versions, and then tells of one.
class UpdateCard extends StatelessWidget {
  // Not const: it reads the capture.
  // ignore: prefer_const_constructors_in_immutables
  UpdateCard({super.key});

  static bool get _asks => capture.settings.updateCheck == null && capture.updates.version != null;

  static bool get shown => updatesBuild && (_asks || capture.updates.announced);

  @override
  Widget build(BuildContext context) => _asks ? _question(context) : _news(context);

  Widget _question(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('update-question'),
      decoration: cardPanel(context),
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.updateAsk, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Text(t.updateAskText, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ),
        const SizedBox(height: 8),
        // Under one another where they do not fit side by side.
        OverflowBar(
          alignment: MainAxisAlignment.end,
          overflowAlignment: OverflowBarAlignment.end,
          spacing: 8,
          children: [
            TextButton(key: const ValueKey('update-no'), onPressed: () => capture.setUpdateCheck(false), child: Text(t.updateAskNo)),
            FilledButton.tonal(key: const ValueKey('update-yes'), onPressed: () => capture.setUpdateCheck(true), child: Text(t.updateAskYes)),
          ],
        ),
      ]),
    );
  }

  Widget _news(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final u = capture.updates;
    final version = u.available ?? '';
    void open({bool start = false}) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => UpdatesScreen(start: start)));
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: cardPanel(context).copyWith(border: Border.all(color: accentOf(context).withValues(alpha: .6))),
        child: InkWell(
          key: const ValueKey('update-out'),
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 4, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const BrandHead(height: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.updateOut(version), style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(t.versionMine(u.version ?? ''), style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ]),
                ),
                IconButton(
                  key: const ValueKey('update-close'),
                  tooltip: t.close,
                  onPressed: u.close,
                  icon: Icon(Icons.close_rounded, size: 20, color: scheme.onSurfaceVariant),
                ),
              ]),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: OverflowBar(
                  alignment: MainAxisAlignment.end,
                  overflowAlignment: OverflowBarAlignment.end,
                  spacing: 8,
                  children: [
                    if (u.apk)
                      TextButton(key: const ValueKey('update-notes'), onPressed: () => openLink(context, notesOf(version)), child: Text(t.whatsNew)),
                    FilledButton(key: const ValueKey('update-now'), onPressed: () => open(start: true), child: Text(t.updateNow)),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
