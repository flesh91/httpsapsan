import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/widgets/capture_button.dart';

void main() {
  Widget button({bool running = true, bool busy = false, bool still = false, bool covered = false}) => MaterialApp(
    theme: ThemeData.dark(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: TickerMode(
        enabled: !covered,
        child: Center(
          child: CaptureButton(running: running, busy: busy, onPressed: () {}, startLabel: 'Start', stopLabel: 'Stop'),
        ),
      ),
    ),
  );

  /// How many frames are drawn in five seconds.
  Future<int> frames(WidgetTester tester) async {
    var n = 0;
    var counting = false;
    SchedulerBinding.instance.addPersistentFrameCallback((_) {
      if (counting) n++;
    });
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    counting = true;
    for (var ms = 0; ms < 5000; ms += 20) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    counting = false;
    return n;
  }

  testWidgets('while the capture runs, the button has the screen drawn once a second, not at every frame', (tester) async {
    await tester.pumpWidget(button());
    expect(await frames(tester), inInclusiveRange(4, 6));
  });

  testWidgets('nothing is drawn anew when idle, with animations off, or under another screen', (tester) async {
    for (final w in [button(running: false), button(still: true), button(covered: true)]) {
      await tester.pumpWidget(w);
      expect(await frames(tester), 0);
    }
  });
}
