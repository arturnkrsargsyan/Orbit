import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';

void main() {
  Future<void> pump(WidgetTester tester, double width) => tester.pumpWidget(
    MaterialApp(
      theme: OrbitTheme.dark(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: ScorePicker(onPicked: (_) {}),
          ),
        ),
      ),
    ),
  );

  testWidgets('one row in order, on any width', (tester) async {
    // A 320 phone's narrowest spot (the closeness dialog), and a wide page.
    for (final width in [264.0, 640.0]) {
      await pump(tester, width);
      final slots = [
        for (var value = 1; value <= 10; value++)
          tester.getRect(find.bySemanticsLabel('Mood $value of 10')),
      ];
      for (var i = 1; i < slots.length; i++) {
        expect(slots[i].top, slots.first.top);
        // Edge to edge: a tap between two numbers still picks one.
        expect(slots[i].left, moreOrLessEquals(slots[i - 1].right));
      }
      expect(slots.first.width, lessThanOrEqualTo(48));
      expect(slots.first.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('numbers fit their circles with a large system font', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, 264);
    final slot = tester.getRect(find.bySemanticsLabel('Mood 10 of 10'));
    final number = tester.getRect(find.text('10'));
    expect(number.left, greaterThanOrEqualTo(slot.left));
    expect(number.right, lessThanOrEqualTo(slot.right));
  });
}
