import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/theme.dart';

void main() {
  for (final b in Brightness.values) {
    for (final bar in [true, false]) {
      testWidgets('${b.name}, ${bar ? 'an app bar' : 'no app bar'}: the navigation bar is clear, its buttons readable', (tester) async {
        await tester.pumpWidget(MaterialApp(
          theme: appTheme(b),
          builder: (context, child) =>
              AnnotatedRegion<SystemUiOverlayStyle>(value: systemBars(Theme.of(context).brightness), child: child!),
          home: Scaffold(appBar: bar ? AppBar() : null),
        ));
        await tester.pumpAndSettle();
        final style = SystemChrome.latestStyle!;
        final buttons = b == Brightness.dark ? Brightness.light : Brightness.dark;
        expect(style.systemNavigationBarColor, Colors.transparent);
        expect(style.systemNavigationBarContrastEnforced, false);
        expect(style.systemNavigationBarIconBrightness, buttons);
        expect(style.statusBarIconBrightness, buttons);
      }, variant: TargetPlatformVariant.only(TargetPlatform.android));
    }
  }
}
