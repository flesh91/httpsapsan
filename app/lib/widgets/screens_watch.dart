import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// The navigator's observer of the app: see [ScreensWatch].
final screensWatch = ScreensWatch();

/// Knows which screen is on top, and lets go of a focused field when another screen covers it:
/// otherwise Back would focus it again, and the keyboard would cover what the user came back to.
class ScreensWatch extends NavigatorObserver {
  final _routes = <Route<dynamic>>[];

  /// Whether a screen opened over the sections is on top, with no dialog or sheet over it.
  final ValueNotifier<bool> inner = ValueNotifier(false);

  void _changed() {
    final value = _routes.length > 1 && _routes.last is PageRoute;
    // The first screen comes while the navigator is being built.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _changed());
    } else {
      inner.value = value;
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // A new navigator: the app's screens were built anew.
    if (previousRoute == null) _routes.clear();
    if (route is PageRoute && previousRoute != null) FocusManager.instance.primaryFocus?.unfocus();
    _routes.add(route);
    _changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => didRemove(route, previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _changed();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final at = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (newRoute != null) at < 0 ? _routes.add(newRoute) : _routes[at] = newRoute;
    _changed();
  }
}

/// A plate in the page's colour under the system's three buttons, so a list that scrolls there does
/// not mix with them. Only on the screens opened over the sections: those have the bar of the
/// sections there. Gesture navigation needs none.
class ButtonsPlate extends StatelessWidget {
  const ButtonsPlate({super.key, required this.child});
  final Widget child;

  /// The three buttons take 48; the line of the gestures 24 at most.
  static const _buttons = 40.0;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.viewPaddingOf(context).bottom;
    return Stack(
      children: [
        child,
        if (height >= _buttons)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: height,
            child: IgnorePointer(
              child: ValueListenableBuilder(
                valueListenable: screensWatch.inner,
                builder: (context, shown, _) => shown
                    ? ColoredBox(
                        key: const ValueKey('buttons-plate'),
                        color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.92),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
      ],
    );
  }
}
