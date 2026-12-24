import 'package:flutter/widgets.dart';

/// A [ListenableBuilder] that stays still while its part of the screen is hidden (tickers off,
/// as in a section of the bottom navigation that is not shown), so the sections nobody looks at
/// do not rebuild on every batch of flows. Shown again, it rebuilds once with the latest state.
class ShownListenableBuilder extends StatefulWidget {
  const ShownListenableBuilder({super.key, required this.listenable, required this.builder});
  final Listenable listenable;
  final WidgetBuilder builder;

  @override
  State<ShownListenableBuilder> createState() => _ShownListenableBuilderState();
}

class _ShownListenableBuilderState extends State<ShownListenableBuilder> {
  bool _shown = true;

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_changed);
  }

  @override
  void didUpdateWidget(ShownListenableBuilder old) {
    super.didUpdateWidget(old);
    if (old.listenable != widget.listenable) {
      old.listenable.removeListener(_changed);
      widget.listenable.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_changed);
    super.dispose();
  }

  // Coming back into view changes TickerMode, which rebuilds this widget by itself.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown = TickerMode.valuesOf(context).enabled;
  }

  void _changed() {
    if (_shown && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
