import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../widgets/common.dart';

/// The network security config that lets a debug build accept user certificates. Android reads the
/// block only in a debuggable build.
const debugNetworkConfig = '''
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <debug-overrides>
        <trust-anchors>
            <certificates src="system" />
            <certificates src="user" />
        </trust-anchors>
    </debug-overrides>
</network-security-config>
''';

const debugManifestLine = 'android:networkSecurityConfig="@xml/network_security_config"';

/// For who builds the app: how to let HttpSapsan read its debug build without root.
class OwnAppScreen extends StatelessWidget {
  const OwnAppScreen({super.key});

  static void open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OwnAppScreen()));

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return HidingScaffold(
      appBar: AppBar(title: screenTitle(t.ownApp)),
      body: (context) => ListView(padding: clearOfBars(context, const EdgeInsets.all(16)), children: [
        Text(t.ownAppText),
        const SizedBox(height: 16),
        const _Code(name: 'res/xml/network_security_config.xml', code: debugNetworkConfig),
        const SizedBox(height: 8),
        Text(t.ownAppHave, style: small),
        const SizedBox(height: 16),
        const _Code(name: 'AndroidManifest.xml, <application>', code: debugManifestLine),
        const SizedBox(height: 20),
        Text(t.ownAppPins, style: small),
        const SizedBox(height: 12),
        Text(t.ownAppFlutter, style: small),
      ]),
    );
  }
}

/// A piece of a file: its name, a button that copies it and the text, scrolled sideways.
class _Code extends StatelessWidget {
  const _Code({required this.name, required this.code});
  final String name;
  final String code;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 14, end: 4),
          child: Row(children: [
            Expanded(child: Text(name, style: theme.textTheme.labelLarge)),
            IconButton(
              tooltip: t.copy,
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.copied(name.split(',').first.split('/').last))));
              },
            ),
          ]),
        ),
        Divider(height: 1, color: scheme.outlineVariant),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(14),
          child: Text(code.trimRight(), style: mono.copyWith(fontSize: 12, color: scheme.onSurface)),
        ),
      ]),
    );
  }
}
