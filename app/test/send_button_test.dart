import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/send_button.dart';

void main() {
  for (final busy in [false, true]) {
    testWidgets('the disc repeats the round end of the button (busy: $busy)', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: appTheme(Brightness.dark),
        home: Scaffold(appBar: AppBar(actions: [SendButton(label: 'Send', busy: busy, onPressed: () {})])),
      ));
      final pill = tester.getRect(find.descendant(of: find.byType(FilledButton), matching: find.byType(Material)));
      final disc = tester.getRect(find.byKey(const ValueKey('send-disc')));
      expect(disc.left - pill.left, 4);
      expect(disc.top - pill.top, 4);
      expect(pill.bottom - disc.bottom, 4);
    });
  }
}
