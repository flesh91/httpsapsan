import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/widgets/swipe_away.dart';

void main() {
  testWidgets('the row is cut to its shape only while the card moves; back or away, by the swipe', (tester) async {
    final gone = <DismissDirection>[];
    var allow = false;
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          child: SwipeAway(
            key: const ValueKey('row'),
            color: Colors.red,
            radius: BorderRadius.circular(16),
            label: const Text('Remove'),
            confirmDismiss: (_) async => allow,
            onDismissed: gone.add,
            child: Container(height: 60, color: Colors.blue),
          ),
        ),
      ),
    ));
    Clip clip() => tester.widget<ClipRRect>(find.byType(ClipRRect).first).clipBehavior;
    expect(clip(), Clip.none);
    expect(find.text('Remove'), findsNothing);
    final g = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('row'))));
    await g.moveBy(const Offset(40, 0));
    await g.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(clip(), Clip.antiAlias);
    // The word is on the side the card left, and follows a swipe turned the other way.
    expect(tester.getCenter(find.text('Remove')).dx, lessThan(400));
    // The colour stops short of the card and has round corners: nothing shows through the fading card.
    final colour = tester.widget<ClipRRect>(find.ancestor(of: find.text('Remove'), matching: find.byType(ClipRRect)).first);
    final row = tester.getRect(find.byKey(const ValueKey('row')));
    final shape = colour.clipper!.getClip(row.size);
    final card = tester.getRect(find.byWidgetPredicate((w) => w is Container && w.color == Colors.blue));
    expect(row.left + shape.right, inInclusiveRange(card.left - 6, card.left - 3));
    expect((shape.left, shape.trRadius), (0, const Radius.circular(16)));
    await g.moveBy(const Offset(-220, 0));
    await tester.pump();
    expect(tester.getCenter(find.text('Remove')).dx, greaterThan(400));
    await g.up();
    await tester.pumpAndSettle();
    expect(clip(), Clip.none);
    expect(gone, isEmpty);
    // Refused: back in its place.
    await tester.drag(find.byKey(const ValueKey('row')), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect((clip(), gone.length), (Clip.none, 0));
    allow = true;
    await tester.drag(find.byKey(const ValueKey('row')), const Offset(-300, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 400));
    expect(gone, [DismissDirection.endToStart]);
    await tester.pumpWidget(const SizedBox());
  });
}
