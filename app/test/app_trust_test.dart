import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/app_trust.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/root.dart';
import 'package:netsieve/widgets/app_trust.dart';

void main() {
  test('reads what the host says of an app', () {
    expect(parseForecast('')?.trust, isNull);
    expect(parseForecast('what')?.trust, isNull);
    expect(parseForecast('yes')!.trust, AppTrust.yes);
    expect(parseForecast('yes -pinned.test')!.trust, AppTrust.yes);
    expect(parseForecast('maybe')!.trust, AppTrust.maybe);
    expect(parseForecast('own')!.trust, AppTrust.yes);
    expect(parseForecast('no')!.trust, AppTrust.no);
    expect(parseForecast('no -a.test')!.trust, AppTrust.no);
    final part = parseForecast('no +*.a.test -b.a.test +c.test')!;
    expect(part.trust, AppTrust.part);
    expect(part.hosts, ['*.a.test', 'c.test']);
  });

  Future<void> show(WidgetTester tester) => tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: AppTrustMark(package: 'com.shop')),
      ));

  testWidgets('what the mark means is explained', (tester) async {
    addTearDown(capture.forecasts.clear);
    capture.forecasts['com.shop'] = parseForecast('no +api.shop.test');
    await show(tester);
    expect(find.byIcon(Icons.lock_open_rounded), findsOneWidget);
    expect(appTrustNote('com.shop'), t.trustPart);
    unawaited(showAppTrust(tester.element(find.byType(AppTrustMark)), appForecast('com.shop')!, 'Shop'));
    await tester.pumpAndSettle();
    expect(find.text(t.trustPart), findsOneWidget);
    expect(find.textContaining('api.shop.test'), findsOneWidget);
  });

  testWidgets('no mark where the forecast does not hold', (tester) async {
    final (trust, root) = (capture.trust, capture.root);
    addTearDown(() {
      capture.forecasts.clear();
      capture.trust = trust;
      capture.root = root;
    });
    await show(tester);
    expect(find.byType(Icon), findsNothing, reason: 'nothing is known yet');
    capture.forecasts['com.shop'] = parseForecast('no');
    await show(tester);
    await tester.pumpWidget(const SizedBox());
    await show(tester);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    capture.trust = (user: false, system: true);
    await tester.pumpWidget(const SizedBox());
    await show(tester);
    expect(find.byType(Icon), findsNothing);
    capture.trust = trust;
    capture.root = RootState.granted;
    await tester.pumpWidget(const SizedBox());
    await show(tester);
    expect(find.byType(Icon), findsNothing);
  });
}
