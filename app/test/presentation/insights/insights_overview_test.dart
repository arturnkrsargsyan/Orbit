import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'insights_helpers.dart';

void main() {
  testWidgets('a new user sees what is closest to showing', (tester) async {
    final world = InsightsWorld();
    await world.mood(0, 6);
    await world.open(tester);

    expect(
      find.text('Insights appear as you log. These are closest.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(3));
    // One mood of the three the weekly summary needs: furthest along.
    expect(find.text('Weekly summary'), findsOneWidget);
  });

  testWidgets('your week, a drifting person and Plan something', (
    tester,
  ) async {
    final world = InsightsWorld(people: [testPerson('Ani'), testPerson('Ben')]);
    // Ani every 10 days, last 50 days ago: drifting.
    for (final days in [80, 70, 60, 50]) {
      await world.talk(days, {'ani'});
    }
    await world.talk(2, {'ben'}, rating: 8);
    await world.mood(1, 8);
    await world.mood(2, 4);
    await world.open(tester);

    expect(find.text('Your week'), findsOneWidget);
    expect(find.text('You logged 1 interaction with Ben.'), findsOneWidget);
    expect(
      find.text('Friday was your best day; Thursday the hardest.'),
      findsOneWidget,
    );

    // Last week (30 Nov – 6 Dec) had nothing logged.
    await tester.tap(find.text('Last week'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly summary'), findsOneWidget);

    await scrollToInsight(tester, find.text('Plan something'));
    expect(find.text('Worth a look'), findsOneWidget);
    expect(
      find.text('You usually meet every ~10 days. It’s been 7 weeks.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Plan something'));
    await tester.pumpAndSettle();
    expect(find.text('New plan'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Ani'), findsOneWidget);
  });

  testWidgets('the tabs fit a narrow phone', (tester) async {
    final world = InsightsWorld(people: [testPerson('Ani')]);
    await world.talk(1, {'ani'});
    await world.open(tester, size: const Size(320, 640));

    for (final label in ['Overview', 'Mood', 'People', 'Habits']) {
      expect(segmentFits(tester, label), isTrue, reason: label);
    }
    expect(segmentFits(tester, 'Last 7 days'), isTrue);
    expect(find.text('You logged 1 interaction with Ani.'), findsOneWidget);
  });
}
