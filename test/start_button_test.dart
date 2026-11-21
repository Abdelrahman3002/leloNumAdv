import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:num_adventure/features/home/presentation/home_screen.dart';

void main() {
  testWidgets('start button invokes onStartPressed when tapped',
      (tester) async {
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(onStartPressed: () => taps++)),
    );
    await tester.pump();

    expect(find.text('ابدأ اللعب'), findsOneWidget);

    await tester.tap(find.text('ابدأ اللعب'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(taps, 1);
  });

  testWidgets('start button has no layout overflow', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(onStartPressed: () {})),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}