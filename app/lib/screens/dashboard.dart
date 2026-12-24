import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';

import '../capture.dart';
import '../format.dart';
import '../host.dart';
import '../l10n.dart';
import '../main.dart';
import '../root.dart';
import '../src/rust/api/model.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/live.dart';
import 'cert_wizard.dart';
import 'certificate.dart';
import 'home.dart';
import 'intercept.dart';
import 'mocks.dart';
import '../widgets/held.dart';
import '../theme.dart' show accentOf;

/// The overview: a card with the apps to capture, removed by a swipe and added from the last
/// row, the same before Start and while capturing (then with the session's time), with Start or
/// Stop floating under it. Once requests come, four counters of the
/// session; the requests themselves are on the traffic, a tap on their counter away.
class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key, required this.onOpenTraffic, required this.onOpenHosts});
  final VoidCallback onOpenTraffic;

  /// Opens the Hosts section with its kind filter ('all' or 'tunnelled').
  final void Function(String kind) onOpenHosts;

  /// The overview counts the whole session: the counter of requests shows all of it on the traffic, without
  /// the filters or search left there.
  void _viewAll() {
    capture.showAllTraffic();
    onOpenTraffic();
  }

  @override
  Widget build(BuildContext context) {
    return ShownListenableBuilder(
      listenable: capture,
      builder: (context) {
        final flows = capture.sessionFlows;
        final groups = capture.sessionHostGroups;
        // A restart with a new app list (after a swipe) is still the same session: the running
        // form stays, rather than the pre-start list flashing for the second it takes.
        final session = capture.sessionOn;
        return Scaffold(
          appBar: AppBar(title: const BrandTitle(), actions: [MocksIndicator(), InterceptShield(), const MoreMenu()]),
          body: Column(
            children: [
              // Not const: these read the capture, and a const widget is not rebuilt with it.
              CaptureNotices(certNotes: false),
              // Nothing picked and not running: one big "+" over the whole screen, as before the
              // Overview existed; the picker offers the whole phone at its top.
              if (!capture.settings.hasScope && !session && flows.isEmpty)
                Expanded(child: _AddAppsHero())
              else
                Expanded(
                  child: ListView(
                    // Room under the end of the list for the floating Start / Stop (see HomeScreen).
                    padding: EdgeInsets.fromLTRB(16, 12, 16, session || capture.settings.hasScope ? 96 : 24),
                    children: [
                      // Not const: these read the capture.
                      _CaptureCard(),
                      // Held requests in short under the capture card; all of them on Traffic.
                      if (capture.interceptState?.held.isNotEmpty ?? false) ...[
                        const SizedBox(height: 12),
                        HeldSection(max: 2, onViewAll: onOpenTraffic),
                      ],
                      if (flows.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _Tiles(flows: flows, groups: groups, onViewAll: _viewAll, onOpenHosts: onOpenHosts),
                      ] else if (session)
                        // Running with nothing caught yet: one line instead of zeros.
                        KeyedSubtree(
                          key: const ValueKey('waiting-traffic'),
                          child: EmptyState(icon: Icons.hourglass_empty_rounded, title: t.waitingTitle, text: t.waitingText, inList: true),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

const _tabular = [FontFeature.tabularFigures()];

/// 1,482 in English, 1 482 in Ukrainian: the language's thousands separator.
String _count(int n) {
  final digits = '$n';
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(t.groupSeparator);
    out.write(digits[i]);
  }
  return out.toString();
}

/// What is captured, the same card before Start, while capturing and after Stop, so nothing moves
/// when the button is pressed: a title that tells the state, with the session's time at its end,
/// a line for all the apps together, the apps, each removed by a swipe, the row that adds one, and
/// the intercept row. Over it, a certificate that limits decryption in one line, and only then.
/// Start and Stop float at the bottom.
class _CaptureCard extends StatelessWidget {
  const _CaptureCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final session = capture.sessionOn;
    final since = capture.sessionSince;
    final ca = capture.ca == null ? null : certNoticeOf(user: capture.trust.user, system: capture.trust.system);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (ca != null && ca != CertNotice.none) ...[_CertLine(notice: ca), const SizedBox(height: 4)],
      if (capture.privateDns) ...[
        _NoteLine(
          key: const ValueKey('private-dns-line'),
          icon: Icons.dns_outlined,
          color: statusClassColor(context, '3xx'),
          text: t.privateDnsNote,
          onTap: Host.openNetworkSettings,
        ),
        const SizedBox(height: 4),
      ],
      Container(
        key: const ValueKey('capture-card'),
        decoration: cardPanel(context),
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  // One line in both states, whatever the language and the text size.
                  Expanded(
                    child: Text(
                      session ? t.capturingTitle : t.appsToCapture,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: scheme.onSurface),
                    ),
                  ),
                  if (session && since != null) ...[
                    const SizedBox(width: 12),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.secondary),
                    ),
                    const SizedBox(width: 8),
                    _SessionClock(
                      since: since,
                      style: mono.copyWith(fontSize: 13, color: scheme.onSurfaceVariant, fontFeatures: _tabular),
                    ),
                  ],
                ],
              ),
            ),
            if (capture.settings.onlyApps.isNotEmpty) _ScopeLine() else const SizedBox(height: 4),
            // Not const: it reads the capture.
            ScopeAppsList(),
            Divider(height: 1, color: scheme.outlineVariant),
            // Not const: it reads the capture.
            InterceptCardRow(),
          ],
        ),
      ),
    ]);
  }
}

/// Under the card's title, one line for all the picked apps: how many there are. Under it a thin
/// line.
class _ScopeLine extends StatelessWidget {
  // Not const: it reads the capture.
  // ignore: prefer_const_constructors_in_immutables
  _ScopeLine();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = t.appsSelected(capture.settings.onlyApps.length);
    return Column(
      key: const ValueKey('scope-line'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        SizedBox(
          height: 2,
          child: Align(alignment: Alignment.bottomCenter, child: Divider(height: 1, color: scheme.outlineVariant)),
        ),
      ],
    );
  }
}

/// The session's running time, ticking each second on its own so the rest of the overview does
/// not rebuild with it. It stops while its section is hidden.
class _SessionClock extends StatefulWidget {
  const _SessionClock({required this.since, required this.style});
  final DateTime since;
  final TextStyle style;

  @override
  State<_SessionClock> createState() => _SessionClockState();
}

class _SessionClockState extends State<_SessionClock> {
  Timer? _tick;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tick?.cancel();
    _tick = TickerMode.valuesOf(context).enabled ? Timer.periodic(const Duration(seconds: 1), (_) => setState(() {})) : null;
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.now().difference(widget.since);
    String two(int v) => v.toString().padLeft(2, '0');
    final text = '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
    return Text(text, style: widget.style);
  }
}

/// A certificate that limits decryption, as one line that opens the Certificate screen: not
/// installed in the error tone, the user store in the warning tone where root could do more.
class _CertLine extends StatelessWidget {
  const _CertLine({required this.notice});
  final CertNotice notice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = switch (notice) {
      CertNotice.none => (Icons.verified_user_outlined, statusClassColor(context, '2xx')),
      // As good as it gets without root: told, not warned about.
      CertNotice.userOnly when capture.root == RootState.absent => (Icons.info_outline, scheme.onSurfaceVariant),
      CertNotice.userOnly => (Icons.gpp_maybe_outlined, statusClassColor(context, '3xx')),
      CertNotice.missing => (Icons.gpp_bad_outlined, statusClassColor(context, '5xx')),
    };
    return _NoteLine(
      key: const ValueKey('cert-line'),
      icon: icon,
      color: color,
      text: t.certState(notice),
      onTap: () => notice == CertNotice.missing
          ? CertWizard.open(context)
          : Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CertificateScreen())),
    );
  }
}

/// No certificate yet, before anything else was done: what that means and a button that installs it.
class _InstallCert extends StatelessWidget {
  const _InstallCert();

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(
          t.certState(CertNotice.missing),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: () => CertWizard.open(context),
          icon: const Icon(Icons.verified_user_outlined),
          label: Text(t.certInstall),
        ),
      ]);
}

/// Something that limits decryption, as one line over the capture card that leads to where it is
/// set right.
class _NoteLine extends StatelessWidget {
  const _NoteLine({super.key, required this.icon, required this.color, required this.text, required this.onTap});
  final IconData icon;
  final Color color;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.sm),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, size: 18, color: scheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rebuilds [builder] every [period] while its section is shown, so a value that depends on the
/// time goes on changing when no new flow arrives.
class _Ticking extends StatefulWidget {
  const _Ticking({required this.period, required this.builder});
  final Duration period;
  final WidgetBuilder builder;

  @override
  State<_Ticking> createState() => _TickingState();
}

class _TickingState extends State<_Ticking> {
  Timer? _tick;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tick?.cancel();
    _tick = TickerMode.valuesOf(context).enabled ? Timer.periodic(widget.period, (_) => setState(() {})) : null;
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

/// Requests started in the last minute of a running capture; none while it is stopped.
int requestsLastMinute(List<FlowSummary> flows, {required bool running, DateTime? now}) {
  if (!running) return 0;
  final at = (now ?? DateTime.now()).millisecondsSinceEpoch;
  var n = 0;
  for (final f in flows) {
    if (at - f.startedMs.toInt() < 60 * 1000) n++;
  }
  return n;
}

/// The four counters of the session, two by two, and why some hosts show metadata only.
class _Tiles extends StatelessWidget {
  const _Tiles({required this.flows, required this.groups, required this.onViewAll, required this.onOpenHosts});
  final List<FlowSummary> flows;
  final List<HostGroup> groups;
  final VoidCallback onViewAll;
  final void Function(String kind) onOpenHosts;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.secondary;
    var up = 0, down = 0;
    for (final f in flows) {
      up += f.requestSize.toInt();
      down += f.responseSize.toInt();
    }
    // Hosts behind TLS that was not decrypted. Plain TCP is not decrypted either, but no
    // certificate would change that, so it is not counted here (nor as decrypted).
    final metadata = groups.where((g) => g.encryptedOnly).length;
    final decrypted = groups.where((g) => g.decrypted).length;
    // Two tiles of one height with their numbers on one line, whatever is above and below them: a
    // title that takes two lines in one gives the other the same room.
    Widget pair(String titleA, String titleB, Widget Function(double titleHeight) a, Widget Function(double titleHeight) b) => LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - 12) / 2 - _Tile.aroundTitle;
        double height(String title) {
          final p = TextPainter(
            text: TextSpan(text: title, style: DefaultTextStyle.of(context).style.merge(_Tile.titleStyle(context))),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(maxWidth: math.max(0, width));
          final h = p.height;
          p.dispose();
          return h;
        }

        final title = math.max(height(titleA), height(titleB));
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: a(title)),
              const SizedBox(width: 12),
              Expanded(child: b(title)),
            ],
          ),
        );
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pair(
          t.capturedRequests,
          t.uniqueHosts,
          // The pace goes down by itself when the traffic goes quiet.
          (title) => _Ticking(
            period: const Duration(seconds: 5),
            builder: (context) {
              final lastMinute = requestsLastMinute(flows, running: capture.running);
              return _Tile(
                key: const ValueKey('tile-requests'),
                titleHeight: title,
                label: t.capturedRequests,
                icon: Icons.radar,
                iconColor: accent,
                value: _count(flows.length),
                big: true,
                sub: t.perMinute(lastMinute),
                subColor: lastMinute > 0 ? statusClassTone(context, '2xx').fg : null,
                subMono: true,
                onTap: onViewAll,
              );
            },
          ),
          (title) => _Tile(
            key: const ValueKey('tile-hosts'),
            titleHeight: title,
            label: t.uniqueHosts,
            icon: Icons.dns_outlined,
            iconColor: accentOf(context),
            value: _count(groups.length),
            big: true,
            sub: t.hostsSplit(decrypted, metadata),
            subMono: true,
            onTap: () => onOpenHosts('all'),
          ),
        ),
        const SizedBox(height: 12),
        pair(
          t.uploaded,
          t.downloaded,
          (title) => _Tile(
            titleHeight: title,
            label: t.uploaded,
            icon: Icons.north_east,
            iconColor: methodColor(context, 'POST'),
            value: formatSize(up),
            sub: t.uploadedText,
          ),
          (title) => _Tile(
            titleHeight: title,
            label: t.downloaded,
            icon: Icons.south_west,
            iconColor: accent,
            value: formatSize(down),
            sub: t.downloadedText,
          ),
        ),
        if (metadata > 0) ...[const SizedBox(height: 12), _MetadataNote(count: metadata, onTap: () => onOpenHosts('tunnelled'))],
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.titleHeight,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.sub,
    this.big = false,
    this.subColor,
    this.subMono = false,
    this.onTap,
  });
  final String label;
  final IconData icon;
  final Color iconColor;
  final String value;
  final String sub;
  final bool big;
  final Color? subColor;
  final bool subMono;

  final VoidCallback? onTap;

  /// The height of the higher of the two titles in the row.
  final double titleHeight;

  /// What the width of a tile has besides its title: the padding, the gap and the icon.
  static const double aroundTitle = 2 * 14 + 4 + 16;

  static TextStyle titleStyle(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.labelMedium!.copyWith(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final valueStyle = (big ? theme.textTheme.headlineLarge! : theme.textTheme.headlineSmall!)
        .copyWith(fontWeight: FontWeight.w600, color: scheme.onSurface, fontFeatures: _tabular);
    final subStyle = subMono
        ? mono.copyWith(fontSize: 11.5, color: subColor ?? scheme.onSurfaceVariant, fontFeatures: _tabular)
        : theme.textTheme.bodySmall?.copyWith(color: subColor ?? scheme.onSurfaceVariant);
    return Material(
      color: panelColor(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SizedBox(height: titleHeight, child: Text(label, style: titleStyle(context))),
                  ),
                  const SizedBox(width: 4),
                  Icon(icon, size: 16, color: iconColor),
                ],
              ),
              const SizedBox(height: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Large numbers and a large text size shrink the value rather than cut it; the line
                  // keeps its height, so the text under it stays level with the other tile's.
                  SizedBox(
                    height: MediaQuery.textScalerOf(context).scale(valueStyle.fontSize!) * (valueStyle.height ?? 1.25),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(value, maxLines: 1, style: valueStyle),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(sub, style: subStyle),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Some hosts were not decrypted: how many, why in one line, and a way to them in Hosts.
class _MetadataNote extends StatelessWidget {
  const _MetadataNote({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ca = certNoticeOf(user: capture.trust.user, system: capture.trust.system);
    return Material(
      key: const ValueKey('metadata-note'),
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.base),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(Icons.shield_outlined, size: 18, color: statusClassColor(context, '3xx')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.metadataOnlyNote(count, decrypt: capture.settings.decryptTls, ca: ca),
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                t.show,
                style: theme.textTheme.labelLarge?.copyWith(color: accentOf(context), fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The first thing to do when nothing is picked: a big "+" that opens the app picker.
class _AddAppsHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ca = capture.ca == null ? null : certNoticeOf(user: capture.trust.user, system: capture.trust.system);
    return KeyedSubtree(
      key: const ValueKey('add-apps-hero'),
      // The same empty look as every section; "Add apps" floats below.
      child: EmptyState(
        icon: Icons.dashboard_outlined,
        title: t.emptyOverviewTitle,
        text: t.emptyOverviewText,
        // A certificate that limits decryption is worth knowing before the first Start.
        extra: switch (ca) {
          null || CertNotice.none => null,
          CertNotice.userOnly => _CertLine(notice: ca),
          CertNotice.missing => const _InstallCert(),
        },
      ),
    );
  }
}
