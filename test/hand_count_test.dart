import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shed/table_widgets.dart';

Widget host(int count) => MaterialApp(
  home: Scaffold(
    body: Center(child: HandCount(count: count)),
  ),
);

double scaleOf(WidgetTester tester) => tester
    .widget<Transform>(
      find.descendant(
        of: find.byType(HandCount),
        matching: find.byType(Transform),
      ),
    )
    .transform
    .getMaxScaleOnAxis();

void main() {
  test('Colour warns as the hand shrinks', () {
    expect(HandCount.colorFor(5), HandCount.normal);
    expect(HandCount.colorFor(3), HandCount.normal);
    expect(HandCount.colorFor(2), HandCount.amber);
    expect(HandCount.colorFor(1), HandCount.red);
    expect(HandCount.colorFor(0), HandCount.empty);
  });

  testWidgets('Shows the number and pops when the count changes', (
    tester,
  ) async {
    await tester.pumpWidget(host(4));
    expect(find.text('4'), findsOneWidget);
    expect(scaleOf(tester), 1, reason: 'no pop on first appearance');

    await tester.pumpWidget(host(2));
    await tester.pump(const Duration(milliseconds: 190));
    expect(find.text('2'), findsOneWidget);
    expect(scaleOf(tester), greaterThan(1.15));

    await tester.pumpAndSettle();
    expect(scaleOf(tester), closeTo(1, .001));
  });
}
