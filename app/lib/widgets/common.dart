import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'highlight.dart';
import 'kv_value.dart';

export '../theme.dart'
    show
        Tone,
        tonesOf,
        methodTone,
        methodColor,
        statusTone,
        statusClassTone,
        statusClassColor,
        statusColorOf,
        statusClassOf,
        warnTone,
        warnColor,
        dangerTone,
        dangerColor,
        Radii,
        Brand,
        HeaderColors,
        Look,
        ThemeLook,
        panelColor;

/// [padding] of a list that reaches the bottom of the screen, plus the height of the system's
/// navigation bar: a list with a padding of its own does not add it, and its end stays under the
/// bar. Inside a body above a bottom bar of ours the height is zero already.
EdgeInsets clearOfNavBar(BuildContext context, EdgeInsets padding) =>
    padding.copyWith(bottom: padding.bottom + MediaQuery.paddingOf(context).bottom);

/// A card with rows in it: a raised tonal surface with a thin outline.
BoxDecoration cardPanel(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return BoxDecoration(
    color: panelColor(context),
    borderRadius: BorderRadius.circular(Radii.md),
    border: Border.all(color: scheme.outlineVariant),
  );
}

/// Small text of rows and labels, in the phone's own font: hosts, paths, times, sizes.
const plain = TextStyle(fontSize: 12, height: 1.35);

/// What is code: bodies, headers, patterns, commands.
const mono = TextStyle(
  fontFamily: 'JetBrains Mono',
  fontSize: 12,
  height: 1.35,
  fontFeatures: exactCharacters,
);

/// The title of a screen: one that does not fit beside the buttons, or with large text in the
/// phone's settings, gets smaller rather than cut.
Widget screenTitle(String text) => FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(text));

/// Small coloured label: method, status, protocol. With [tone] it is a filled badge in the
/// design system's colours; with [color] alone, an outlined one in that colour.
class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    this.color,
    this.tone,
    this.filled = true,
    this.minWidth = 0,
  }) : assert(color != null || tone != null);
  final String text;
  final Color? color;
  final Tone? tone;
  final bool filled;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final fg = tone?.fg ?? color!;
    final bg = tone?.bg ?? (filled ? color!.withValues(alpha: 0.15) : null);
    return Container(
      constraints: BoxConstraints(minWidth: minWidth),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        border: tone == null && !filled
            ? Border.all(color: fg.withValues(alpha: 0.6))
            : null,
        borderRadius: BorderRadius.circular(Radii.xs),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: plain.copyWith(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
          height: 1.3,
        ),
      ),
    );
  }
}

/// A titled card that can be collapsed, used for every section of a request or response.
class Section extends StatefulWidget {
  const Section({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.initiallyOpen = true,
    this.count,
  });
  final String title;
  final Widget child;
  final Widget? trailing;
  final bool initiallyOpen;
  final int? count;

  @override
  State<Section> createState() => _SectionState();
}

class _SectionState extends State<Section> {
  late bool _open = widget.initiallyOpen;

  /// The most the trailing part may take of a [row] of the title's: what the title leaves, and past
  /// that about two thirds, so with large text a long title wraps and neither pushes the other out.
  double _trailingRoom(BuildContext context, double row, TextStyle? style) {
    final title = TextPainter(
      text: TextSpan(text: widget.title, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final free = row - title.width.ceilToDouble() - 1;
    title.dispose();
    return math.max(widget.count == null ? free : 0, row * 0.65);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700);
    return Card(
      margin: const EdgeInsets.fromLTRB(10, 6, 10, 4),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              child: Row(
                children: [
                  Icon(
                    _open ? Icons.expand_more : Icons.chevron_right,
                    size: 20,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => Row(
                        children: [
                          // The title fills what the trailing part leaves, so that one ends at the
                          // right edge.
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Transform.translate(
                                    // The font sets its capitals a little under the middle of the line
                                    // (5% of the size): lifted to the arrow and the trailing part.
                                    offset: Offset(0, -0.05 * MediaQuery.textScalerOf(context).scale(titleStyle?.fontSize ?? 14)),
                                    child: Text(widget.title, style: titleStyle),
                                  ),
                                ),
                                if (widget.count != null) ...[
                                  const SizedBox(width: 8),
                                  Pill('${widget.count}', tone: statusClassTone(context, '')),
                                ],
                              ],
                            ),
                          ),
                          if (widget.trailing != null)
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: _trailingRoom(context, box.maxWidth, titleStyle)),
                              child: widget.trailing!,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: widget.child,
            ),
        ],
      ),
    );
  }
}

/// Name/value rows: headers, query parameters, cookies, form fields. Long values are folded
/// to a few lines; with [secrets], values that are credentials (by their name, or a JWT) are
/// hidden until shown, and with [allSecret] every value is (cookies). A long press on a row
/// copies it whole, hidden or not.
class KeyValueTable extends StatelessWidget {
  const KeyValueTable({
    super.key,
    required this.rows,
    this.emptyText = '—',
    this.code = false,
    this.secrets = false,
    this.allSecret = false,
  });
  final List<(String, String)> rows;
  final String emptyText;

  /// Values in the code colours (strings, numbers, true/false/null), as for headers, query
  /// parameters, cookies and form fields.
  final bool code;

  /// Hide values that are credentials: a name such as Authorization or one with "token", or a
  /// value that carries a JWT.
  final bool secrets;

  /// Hide every value (a table of cookies).
  final bool allSecret;

  bool _isSecret(String name, String value) =>
      value.isNotEmpty &&
      (allSecret || (secrets && (isSecretName(name) || looksLikeJwt(value))));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = CodeColors(theme.look);
    if (rows.isEmpty)
      return Text(
        emptyText,
        style: TextStyle(color: theme.colorScheme.outline),
      );
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          InkWell(
            onLongPress: () {
              Clipboard.setData(
                ClipboardData(text: '${rows[i].$1}: ${rows[i].$2}'),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(rows[i].$1),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : Border(
                        top: BorderSide(
                          color: theme.dividerColor.withValues(alpha: 0.35),
                          width: 0.5,
                        ),
                      ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: SelectableText(
                      rows[i].$1,
                      style: mono.copyWith(
                        color: c.key,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: KvValue(
                      key: ValueKey(i),
                      name: rows[i].$1,
                      value: rows[i].$2,
                      secret: _isSecret(rows[i].$1, rows[i].$2),
                      style: kvValueStyle(context, rows[i].$2, code: code),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Fields of an x-www-form-urlencoded body. Unlike a URL, '#' there is data, not a fragment.
List<(String, String)> formRows(String body) =>
    queryRows('?${body.replaceAll('#', '%23')}');

List<(String, String)> queryRows(String url) {
  final q = url.indexOf('?');
  if (q < 0) return const [];
  final query = url.substring(q + 1).split('#').first;
  return [
    for (final part in query.split('&'))
      if (part.isNotEmpty)
        () {
          final eq = part.indexOf('=');
          final k = eq < 0 ? part : part.substring(0, eq);
          final v = eq < 0 ? '' : part.substring(eq + 1);
          String dec(String s) {
            try {
              return Uri.decodeQueryComponent(s);
            } catch (_) {
              return s;
            }
          }

          return (dec(k), dec(v));
        }(),
  ];
}

List<(String, String)> cookieRows(Iterable<String> cookieHeaders) => [
  for (final h in cookieHeaders)
    for (final part in h.split(';'))
      if (part.trim().contains('='))
        (
          part.trim().substring(0, part.trim().indexOf('=')),
          part.trim().substring(part.trim().indexOf('=') + 1),
        ),
];

/// Set-Cookie: name and value first, attributes after.
List<(String, String)> setCookieRows(Iterable<String> headers) => [
  for (final h in headers)
    () {
      final first = h.split(';').first.trim();
      final eq = first.indexOf('=');
      final attrs = h
          .split(';')
          .skip(1)
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .join('; ');
      final value = eq < 0 ? '' : first.substring(eq + 1);
      return (
        eq < 0 ? first : first.substring(0, eq),
        attrs.isEmpty ? value : '$value\n$attrs',
      );
    }(),
];

/// Usual colours of HTTP status classes: 2xx green, 3xx blue, 4xx orange, 5xx and errors red.
/// A filter chip tinted with a status colour: outlined when off, filled when on.
class StatusFilterChip extends StatelessWidget {
  const StatusFilterChip({
    super.key,
    required this.cls,
    required this.label,
    required this.selected,
    required this.onSelected,
  });
  final String cls;
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final tone = statusClassTone(context, cls);
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(color: tone.fg, fontWeight: FontWeight.w700),
      ),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: true,
      checkmarkColor: tone.fg,
      selectedColor: tone.bg,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      side: BorderSide(
        color: selected
            ? tone.fg.withValues(alpha: 0.7)
            : Theme.of(context).colorScheme.outlineVariant,
      ),
    );
  }
}

/// The one look of an empty section: an icon in a circle, a title and a line under it, centred.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.hint,
    this.extra,
    this.inList = false,
  });

  /// Inside a scrolling list (the overview): no centring or scrolling of its own, which a list
  /// cuts off.
  final bool inList;
  final IconData icon;
  final String title;

  /// What the section will show.
  final String text;

  /// What to do next to get there (add apps, wait); null when the button on screen says it.
  final String? hint;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final body = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 46, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 12),
            Text(
              hint!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: accentOf(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (extra != null) ...[const SizedBox(height: 16), extra!],
        ],
      ),
    );
    if (inList)
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
        child: Center(child: body),
      );
    // The icon and the title stay at one height however long the text is, so they do not jump from
    // section to section: centred as if the text took two lines, the rest grows down.
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle? s) => scaler.scale(s?.fontSize ?? 14) * (s?.height ?? 1.4);
    final usual = 96 + 20 + line(theme.textTheme.titleLarge) + 8 + 2 * line(theme.textTheme.bodyMedium);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(32, math.max(24, (box.maxHeight - usual) / 2), 32, 24),
        child: Align(alignment: Alignment.topCenter, child: body),
      ),
    );
  }
}

/// A row of [QuickChip]s over a list, scrolled sideways.
class QuickChips extends StatelessWidget {
  const QuickChips({super.key, required this.children});
  final List<Widget> children;

  /// The room over the chips and under them. It is the row's own, so the cards that scroll away
  /// are cut below it rather than at the chips.
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _gap + math.max(30, MediaQuery.textScalerOf(context).scale(12) * 1.35 + 10) + _gap,
    child: EdgeFade(
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(10, _gap, 4, _gap),
        children: children,
      ),
    ),
  );
}

/// One filter of the row: outlined, and filled when on. Without a [tone] it takes the accent.
class QuickChip extends StatelessWidget {
  const QuickChip(this.label, {super.key, required this.on, required this.onTap, this.tone, this.icon, this.tooltip});
  final String label;
  final bool on;
  final VoidCallback onTap;
  final Tone? tone;
  final IconData? icon;

  /// What the icon means.
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tone = this.tone;
    // On, the whole chip takes its colour: a tint alone was too easy to miss.
    final fill = tone?.fg ?? scheme.primary;
    final fg = on ? (tone == null ? scheme.onPrimary : scheme.surface) : (tone?.fg ?? scheme.onSurfaceVariant);
    final bg = on ? fill : scheme.surfaceContainerLow;
    final border = on ? fill : scheme.outlineVariant;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.xs),
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          selected: on,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: 16, color: fg, semanticLabel: tooltip), const SizedBox(width: 4)],
                  Text(
                    label,
                    style: plain.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades a horizontal list out at an edge where its items are cut off: the left edge
/// once it is scrolled, the right edge until the end is reached.
class EdgeFade extends StatefulWidget {
  const EdgeFade({required this.child});
  final Widget child;

  @override
  State<EdgeFade> createState() => EdgeFadeState();
}

class EdgeFadeState extends State<EdgeFade> {
  bool _left = false;
  bool _right = false;

  bool _onMetrics(ScrollMetrics m) {
    final left = m.pixels > 1;
    final right = m.pixels < m.maxScrollExtent - 1;
    if (left != _left || right != _right) {
      setState(() {
        _left = left;
        _right = right;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _onMetrics(n.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _onMetrics(n.metrics),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => LinearGradient(
            colors: [_left ? Colors.transparent : Colors.black, Colors.black, Colors.black, _right ? Colors.transparent : Colors.black],
            stops: const [0, 0.08, 0.92, 1],
          ).createShader(rect),
          child: widget.child,
        ),
      ),
    );
  }
}
