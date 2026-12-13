import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

import 'insights_helpers.dart';

void main() {
  testWidgets('a wide screen shows cards in two columns', (tester) async {
    final world = InsightsWorld(people: [testPerson('Ani')]);
    await world.talk(1, {'ani'});
    for (final days in [5, 6, 7]) {
      await world.mood(days, 6);
    }
    await world.open(tester, size: const Size(1280, 800));
    await openInsightsTab(tester, 'Mood');

    // Mood over time on the left, this week against last on the right.
    final left = tester.getTopLeft(find.text('Mood over time'));
    final right = tester.getTopLeft(find.text('This week against last'));
    expect(right.dx, greaterThan(left.dx));
    // Side by side at the top; the right one is a locked row, without a
    // card's padding above its title.
    expect(right.dy, closeTo(left.dy, OrbitSpacing.lg));
  });
}
