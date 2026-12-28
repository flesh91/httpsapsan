import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../capture.dart';
import '../format.dart';
import '../l10n.dart';
import '../main.dart';
import '../src/rust/api/model.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/live.dart';
import '../theme.dart' show accentOf;
import 'home.dart';
import 'intercept.dart';
import 'mocks.dart';

/// Traffic analytics over the whole session, as the overview and Hosts count it (the traffic
/// list's filters and search do not apply): requests over time, the busiest
/// endpoints, status mix and latency, for the last 15 minutes, the last hour or everything.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

enum _Window { m15, h1, all }

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  _Window _window = _Window.m15;
  Timer? _tick;
  bool _shown = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown = TickerMode.valuesOf(context).enabled;
  }

  @override
  void initState() {
    super.initState();
    // The window slides on even when nothing new arrives.
    _tick = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && _shown) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// The window, across the whole width; what the section is, its tab says.
  Widget _header() {
    Widget label(String text) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, softWrap: false));
    return SegmentedButton<_Window>(
      showSelectedIcon: false,
      expandedInsets: EdgeInsets.zero,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [
        ButtonSegment(value: _Window.m15, label: label(t.minutes15)),
        ButtonSegment(value: _Window.h1, label: label(t.hour1)),
        ButtonSegment(value: _Window.all, label: label(t.allTime)),
      ],
      selected: {_window},
      onSelectionChanged: (v) => setState(() => _window = v.first),
    );
  }

  @override
  Widget build(BuildContext context) {
    // A section of the bottom navigation: still while another section is shown.
    return ShownListenableBuilder(
      listenable: capture,
      builder: (context) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final since = switch (_window) {
          _Window.m15 => now - 15 * 60 * 1000,
          _Window.h1 => now - 60 * 60 * 1000,
          _Window.all => 0,
        };
        final filter = capture.analyticsFilter;
        final inWindow = capture.sessionFlows.where((f) => f.startedMs.toInt() >= since);
        final flows = inWindow.where(filter.matchesFlow).toList();
        final s = _Stats.of(flows, since == 0 ? null : since, now);
        final theme = Theme.of(context);
        return HidingScaffold(
          // The same header as the other sections: the brand, the filter (as on Hosts), the menu.
          appBar: AppBar(
            title: const BrandTitle(),
            actions: [
              Badge(
                isLabelVisible: filter.active > 0,
                alignment: AlignmentDirectional.topEnd,
                offset: const Offset(-6, 6),
                backgroundColor: theme.colorScheme.primary,
                textColor: theme.colorScheme.onPrimary,
                label: Text('${filter.active}'),
                child: IconButton(
                  key: const ValueKey('analytics-filter'),
                  tooltip: t.filters,
                  icon: const Icon(Icons.filter_list),
                  onPressed: () => showSessionFilterSheet(context, filter, t.analyticsFilters),
                ),
              ),
              MocksIndicator(),
              InterceptShield(),
              const MoreMenu(),
            ],
          ),
          body: (context) => capture.sessionFlows.isEmpty
              // Nothing captured yet: the same empty view, in the same place, as the other sections.
              ? sectionEmpty(EmptySection.analytics)
              : flows.isEmpty
              ? SafeArea(bottom: false, child: Column(children: [
                  Padding(padding: const EdgeInsets.fromLTRB(10, 10, 10, 0), child: _header()),
                  Expanded(
                    child: inWindow.isEmpty
                        ? sectionEmpty(EmptySection.analytics, hint: t.noDataInWindow)
                        // The filter hides them: another period would not help.
                        : EmptyState(
                            icon: Icons.bar_chart_rounded,
                            title: t.noMatches,
                            text: '${t.analyticsFilters}: ${filter.active}',
                            extra: OutlinedButton(
                              key: const ValueKey('analytics-reset'),
                              onPressed: () {
                                filter.reset();
                                capture.filterChanged();
                              },
                              child: Text(t.resetFilters),
                            ),
                          ),
                  ),
                ]))
              : ListView(
            padding: clearOfBars(context, const EdgeInsets.fromLTRB(10, 10, 10, 96)), // room for Start/Stop below
            children: [
              _header(),
              const SizedBox(height: 12),
              ...[
                _OverTime(stats: s),
                _TopEndpoints(stats: s),
                _Statuses(stats: s),
                _Latency(stats: s),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Everything the screen shows, counted once per build.
class _Stats {
  _Stats({
    required this.total,
    required this.buckets,
    required this.peakPerMin,
    required this.startMs,
    required this.endMs,
    required this.classes,
    required this.p50,
    required this.p95,
    required this.max,
    required this.top,
  });

  final int total;
  final List<int> buckets;
  final int peakPerMin;
  final int startMs;
  final int endMs;
  final Map<String, int> classes;
  final int? p50, p95, max;
  final List<({String method, String host, String path, int count, int avgMs, int lastId})> top;

  /// Never over the peak: the last minute of a short session is not a whole one.
  double get avgPerMin => math.min(total * _minute / (endMs - startMs), peakPerMin.toDouble());

  static const _minute = 60 * 1000;

  /// The most requests within one minute, wherever it starts: a part of a minute times its share
  /// would tell of more requests than there were.
  static int _peak(List<FlowSummary> flows) {
    final at = [for (final f in flows) f.startedMs.toInt()]..sort();
    var most = 0, from = 0;
    for (var i = 0; i < at.length; i++) {
      while (at[i] - at[from] >= _minute) {
        from++;
      }
      most = math.max(most, i - from + 1);
    }
    return most;
  }

  static const _bucketCount = 30;

  static _Stats of(List<FlowSummary> flows, int? since, int now) {
    final first = flows.isEmpty ? now : flows.map((f) => f.startedMs.toInt()).reduce(math.min);
    // At least a minute: the axis, the chart and the average all go by it.
    final start = since ?? math.min(first, now - _minute);
    final bucketMs = ((now - start) / _bucketCount).ceil();
    final buckets = List<int>.filled(_bucketCount, 0);
    final classes = <String, int>{'2xx': 0, '3xx': 0, '4xx': 0, '5xx': 0, 'error': 0};
    final durations = <int>[];
    final endpoints = <(String, String, String), (int, int, int, int)>{}; // count, sum ms, timed, the last one's id
    for (final f in flows) {
      final at = f.startedMs.toInt();
      buckets[((at - start) ~/ bucketMs).clamp(0, _bucketCount - 1)]++;
      final cls = FlowFilter.statusOf(f);
      if (classes.containsKey(cls)) classes[cls] = classes[cls]! + 1;
      final ms = f.durationMs?.toInt();
      if (f.method.isNotEmpty && ms != null && f.state != 'active') durations.add(ms);
      if (f.method.isNotEmpty) {
        final key = (f.method, f.host, endpointPath(f.path));
        final (c, sum, timed, _) = endpoints[key] ?? (0, 0, 0, 0);
        endpoints[key] = (c + 1, sum + (ms ?? 0), timed + (ms == null ? 0 : 1), f.id.toInt());
      }
    }
    durations.sort();
    int? pct(double p) => durations.isEmpty ? null : durations[((durations.length - 1) * p).round()];
    final top = [
      for (final e in endpoints.entries)
        (
          method: e.key.$1,
          host: e.key.$2,
          path: e.key.$3,
          count: e.value.$1,
          avgMs: e.value.$3 == 0 ? 0 : e.value.$2 ~/ e.value.$3,
          lastId: e.value.$4,
        ),
    ]..sort((a, b) => b.count.compareTo(a.count));
    return _Stats(
      total: flows.length,
      buckets: buckets,
      peakPerMin: _peak(flows),
      startMs: start,
      endMs: now,
      classes: classes,
      p50: pct(0.5),
      p95: pct(0.95),
      max: durations.isEmpty ? null : durations.last,
      top: top.take(5).toList(),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child, this.trailing});
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                ),
                // Large text: the figure shrinks to fit rather than push the title off the screen.
                if (trailing != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.5),
                    child: FittedBox(fit: BoxFit.scaleDown, child: trailing!),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _OverTime extends StatelessWidget {
  const _OverTime({required this.stats});
  final _Stats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = stats;
    final muted = plain.copyWith(fontSize: 11.5, color: scheme.onSurfaceVariant);
    String hm(int ms) => formatTime(ms).substring(0, 5);
    return _Panel(
      title: t.requestsOverTime,
      trailing: Text(
        '${s.total}',
        style: plain.copyWith(fontSize: 18, color: accentOf(context), fontWeight: FontWeight.w600),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.peakAvg(s.peakPerMin, s.avgPerMin), style: muted),
          const SizedBox(height: 12),
          SizedBox(
            height: 110,
            child: RepaintBoundary(child: CustomPaint(painter: _AreaChart(s.buckets, scheme.secondary, scheme.outlineVariant))),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final ms in [s.startMs, s.startMs + (s.endMs - s.startMs) ~/ 2, s.endMs])
                Flexible(child: Text(hm(ms), maxLines: 1, softWrap: false, overflow: TextOverflow.clip, style: muted)),
            ],
          ),
        ],
      ),
    );
  }
}

/// A line with a soft area under it and two dashed guides, as in the design.
class _AreaChart extends CustomPainter {
  _AreaChart(this.values, this.color, this.guide);
  final List<int> values;
  final Color color;
  final Color guide;

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = math.max(1, values.fold<int>(0, math.max));
    final dash = Paint()
      ..color = guide
      ..strokeWidth = 1;
    for (final f in [0.25, 0.6]) {
      final y = size.height * f;
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, size.width), y), dash);
      }
    }
    if (values.length < 2) return;
    final dx = size.width / (values.length - 1);
    final points = [for (var i = 0; i < values.length; i++) Offset(i * dx, size.height - 2 - (values[i] / maxV) * (size.height - 8))];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.18));
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _AreaChart old) => true;
}

/// The status classes there are: one bar of their shares and a line for each. What has no status
/// (a tunnel, a request under way) is the bar's empty rest.
class _Statuses extends StatelessWidget {
  const _Statuses({required this.stats});
  final _Stats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = stats;
    final rows = [
      for (final (cls, label) in [
        ('2xx', t.status2xx),
        ('3xx', t.status3xx),
        ('4xx', t.status4xx),
        ('5xx', t.status5xx),
        ('error', t.statusErrors),
      ])
        if ((s.classes[cls] ?? 0) > 0) (cls, label, s.classes[cls]!),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    final rest = s.total - rows.fold<int>(0, (sum, r) => sum + r.$3);
    // A rare class still shows: no part is under 1% of the bar.
    int flex(int n) => math.max(n * 100, s.total);
    return _Panel(
      title: t.statusDistribution,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: Row(
                // A gap between the parts: 4xx, 5xx and errors are all red.
                spacing: 2,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (cls, _, n) in rows)
                    Expanded(
                      key: ValueKey('status-part-$cls'),
                      flex: flex(n),
                      child: ColoredBox(color: statusClassColor(context, cls)),
                    ),
                  if (rest > 0)
                    Expanded(
                      flex: flex(rest),
                      child: ColoredBox(color: scheme.surfaceContainerHigh),
                    ),
                ],
              ),
            ),
          ),
          for (final (cls, label, n) in rows)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(label, style: plain.copyWith(fontSize: 12.5, color: statusClassTone(context, cls).fg)),
                  ),
                  // Large text: the figure shrinks to fit rather than push the row off the screen.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.45),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$n (${t.decimal(100 * n / s.total, 1)}%)',
                        style: plain.copyWith(fontSize: 12.5, color: scheme.onSurface),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Latency extends StatelessWidget {
  const _Latency({required this.stats});
  final _Stats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tones = tonesOf(context);
    Widget tile(String label, int? ms, Color color) => Expanded(
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 5),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  ms == null ? '—' : formatDuration(ms),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // One height for the three, whichever label takes two lines.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          tile(t.latencyP50, stats.p50, scheme.onSurface),
          const SizedBox(width: 8),
          tile(t.latencyP95, stats.p95, tones.warning.fg),
          const SizedBox(width: 8),
          tile(t.latencyMax, stats.max, tones.danger.fg),
        ],
      ),
    );
  }
}

class _TopEndpoints extends StatelessWidget {
  const _TopEndpoints({required this.stats});
  final _Stats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (stats.top.isEmpty) return const SizedBox.shrink();
    return _Panel(
      title: t.topEndpoints,
      child: Column(
        children: [
          for (var i = 0; i < stats.top.length; i++) ...[
            if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
            InkWell(
              // The period or the filter may leave one request of several: the one counted opens.
              onTap: () => HostFlowsScreen.open(
                context,
                host: stats.top[i].host,
                method: stats.top[i].method,
                path: stats.top[i].path,
                only: stats.top[i].count == 1 ? stats.top[i].lastId : null,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Pill(stats.top[i].method, tone: methodTone(context, stats.top[i].method), minWidth: 44),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${stats.top[i].host}${stats.top[i].path}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: plain.copyWith(fontSize: 12, color: scheme.onSurface),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // At most 45% of the screen: in large text the figures shrink to fit rather
                    // than push the row off the screen.
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.45),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${t.reqShort(stats.top[i].count)} · ${formatDuration(stats.top[i].avgMs)}',
                          style: plain.copyWith(fontSize: 12, color: accentOf(context)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
