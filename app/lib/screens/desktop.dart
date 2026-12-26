import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../host.dart';
import '../l10n.dart';
import '../main.dart';
import '../widgets/common.dart';
import '../theme.dart' show accentOf;

/// A SHA-256 in groups of four digits, four lines of them: easier to compare than one long row.
String fingerprintLines(String hex) => [
      for (var line = 0; line < hex.length; line += 16)
        [for (var i = line; i < line + 16 && i < hex.length; i += 4) hex.substring(i, (i + 4).clamp(0, hex.length))].join(' '),
    ].join('\n');

/// The desktop mode: the login code, how to reach the page over USB or Wi-Fi, and who tried.
class DesktopScreen extends StatefulWidget {
  const DesktopScreen({super.key});

  /// The screen is on the navigation stack (a tap on the notification does not open it twice).
  static bool get isOpen => _DesktopScreenState._open > 0;

  @override
  State<DesktopScreen> createState() => _DesktopScreenState();
}

class _DesktopScreenState extends State<DesktopScreen> {
  static int _open = 0;

  @override
  void initState() {
    super.initState();
    _open++;
  }

  @override
  void dispose() {
    _open--;
    super.dispose();
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.copied(text)), persist: false));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: capture,
        builder: (context, _) {
          final s = capture.settings;
          final d = capture.desktop;
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final port = d?.port ?? s.desktopPort;
          final wifi = d?.lan ?? s.desktopWifi;
          Widget command(String text) => Container(
                margin: const EdgeInsets.only(top: 6, bottom: 4),
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  border: Border.all(color: scheme.outlineVariant),
                  borderRadius: BorderRadius.circular(Radii.base),
                ),
                child: Row(children: [
                  Expanded(child: SelectableText(text, style: mono.copyWith(fontSize: 13, color: scheme.onSurface))),
                  IconButton(tooltip: t.copy, icon: const Icon(Icons.copy, size: 18), onPressed: () => _copy(text)),
                ]),
              );
          Widget note(IconData icon, String text, Color color) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
              ]);
          return Scaffold(
            appBar: AppBar(title: screenTitle(t.desktopTitle)),
            body: ListView(
              padding: clearOfNavBar(context, const EdgeInsets.fromLTRB(10, 8, 10, 24)),
              children: [
                Card(
                  child: Column(children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.desktop_windows_outlined),
                      title: Text(t.desktopMode),
                      subtitle: Text(t.desktopModeText),
                      value: s.desktopMode,
                      onChanged: capture.setDesktopMode,
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.wifi),
                      title: Text(t.desktopWifi),
                      subtitle: Text(t.desktopWifiText),
                      value: s.desktopWifi,
                      onChanged: s.desktopMode ? capture.setDesktopWifi : null,
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.timer_outlined),
                      title: Text(t.desktopAutoOff),
                      subtitle: Text(t.desktopAutoOffText),
                      value: s.desktopAutoOff,
                      onChanged: s.desktopMode ? capture.setDesktopAutoOff : null,
                    ),
                  ]),
                ),
                if (!s.desktopMode && capture.desktopOffReason == 'idle')
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: note(Icons.timer_off_outlined, t.desktopOffIdle, scheme.onSurfaceVariant),
                    ),
                  ),
                if (s.desktopMode) ...[
                  // The code and the server's state, or why there is no server.
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (d == null)
                          Text(capture.desktopError != null ? t.desktopFailed(capture.desktopError!) : t.desktopWaiting,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                  color: capture.desktopError != null ? scheme.error : scheme.onSurfaceVariant)),
                        if (d == null && capture.desktopError != null)
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              key: const ValueKey('desktop-retry'),
                              onPressed: () => capture.setDesktopMode(true),
                              child: Text(t.retry),
                            ),
                          ),
                        if (d != null) ...[
                          Text(t.desktopCode, style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant)),
                          const SizedBox(height: 4),
                          SelectableText(
                            '${d.code.substring(0, 3)} ${d.code.substring(3)}',
                            style: mono.copyWith(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: 4, color: accentOf(context)),
                          ),
                          const SizedBox(height: 6),
                          // The server runs (code and sessions stay); only the Wi-Fi address
                          // could not be listened on, and the app keeps trying.
                          if (d.error != null)
                            note(Icons.error_outline, t.desktopCannotListen(d.error!), scheme.error)
                          else if (d.waitingWifi)
                            note(Icons.wifi_off, t.desktopWaitingWifi, statusClassColor(context, '3xx'))
                          else
                            Text(t.desktopRunning(d.lan ? '${d.address}:${d.port}' : 'localhost:${d.port}', d.sessions),
                                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                          if (d.failedLogins > 0) ...[
                            const SizedBox(height: 8),
                            note(Icons.warning_amber_rounded, t.desktopFailedLogins(d.failedLogins, d.lan),
                                statusClassColor(context, '3xx')),
                          ],
                        ],
                      ]),
                    ),
                  ),
                  if (d != null && capture.desktopNotificationHidden)
                    // Without the notification nothing outside the app shows the server runs.
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          note(Icons.notifications_off_outlined, t.desktopNoNotification, statusClassColor(context, '3xx')),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(onPressed: Host.openNotificationSettings, child: Text(t.openSettings)),
                          ),
                        ]),
                      ),
                    ),
                  // No server to connect to: no steps either.
                  if (d == null && capture.desktopError != null)
                    const SizedBox.shrink()
                  else if (!wifi)
                    // USB: adb forward, then localhost.
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Row(children: [
                            const Icon(Icons.usb, size: 20),
                            const SizedBox(width: 8),
                            Text(t.desktopUsbTitle, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          ]),
                          const SizedBox(height: 8),
                          Text(t.desktopUsbStep1, style: theme.textTheme.bodyMedium),
                          const SizedBox(height: 6),
                          Text(t.desktopUsbStep2, style: theme.textTheme.bodyMedium),
                          command('adb forward tcp:$port tcp:$port'),
                          Text(t.desktopUsbStep3, style: theme.textTheme.bodyMedium),
                          command('http://localhost:$port'),
                        ]),
                      ),
                    )
                  else
                    // Wi-Fi: the one address the server listens on, the phone's Wi-Fi.
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Row(children: [
                            const Icon(Icons.wifi, size: 20),
                            const SizedBox(width: 8),
                            Text(t.desktopWifiTitle, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          ]),
                          const SizedBox(height: 8),
                          // The address only once the server listens on it; waiting for Wi-Fi
                          // and a port that could not be opened are told in the card above.
                          if (d?.address != null) ...[
                            Text(t.desktopWifiStep, style: theme.textTheme.bodyMedium),
                            command('https://${d!.address}:$port'),
                            const SizedBox(height: 4),
                          ],
                          Text(t.desktopWifiNote, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                          if (d?.address != null && d?.fingerprint != null) ...[
                            const SizedBox(height: 10),
                            Text(t.desktopFingerprint, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                            const SizedBox(height: 4),
                            SelectableText(
                              fingerprintLines(d!.fingerprint!),
                              key: const Key('fingerprint'),
                              style: mono.copyWith(fontSize: 13, height: 1.5, color: scheme.onSurface),
                            ),
                          ],
                        ]),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                    child: Text(t.desktopSecurity, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                ],
              ],
            ),
          );
        },
      );
}
