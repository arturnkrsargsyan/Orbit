import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';

import 'insights_helpers.dart';

void main() {
  /// 20 days of a good morning and a low evening; "tired" on the evenings.
  Future<InsightsWorld> moodyWorld() async {
    final world = InsightsWorld();
    final tired = await world.tag(TagKind.mood, 'tired');
    for (var day = 0; day < 20; day++) {
      await world.mood(day, 8, hour: 8);
      await world.mood(day, 4, hour: 19, tagIds: {tired});
    }
    return world;
  }

  testWidgets('mood over time, patterns and tags', (tester) async {
    final world = await moodyWorld();
    await world.open(tester);
    await openInsightsTab(tester, 'Mood');

    expect(find.text('Mood over time'), findsOneWidget);
    expect(
      find.text('Last 3 months: 6.0 on average'),
      findsOneWidget,
      reason: 'no moods in the 3 months before: nothing to compare',
    );
    expect(find.byType(LineChart), findsOneWidget);

    // Switching range redraws from days instead of weeks.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Month'));
    await tester.pumpAndSettle();
    expect(find.text('Last month: 6.0 on average'), findsOneWidget);

    expect(find.text('This week vs last'), findsOneWidget);
    expect(find.text('last 6.0'), findsOneWidget);
    expect(find.text('this 6.0'), findsOneWidget);

    await scrollToInsight(tester, find.text('By time of day'));
    expect(
      find.text(
        'You tend to feel best in the morning (8.0) and lowest in the '
        'evening (4.0).',
      ),
      findsOneWidget,
    );
    await scrollToInsight(tester, find.text('tired'));
    expect(find.text('usual 6.0'), findsOneWidget);
    expect(find.text('20 moods'), findsOneWidget);
    expect(find.text('−2.0'), findsOneWidget);

    await tester.tap(find.byTooltip('What’s this?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('your average mood when you'), findsOneWidget);
  });

  testWidgets('with little logged, each insight says what it needs', (
    tester,
  ) async {
    final world = InsightsWorld();
    await world.mood(0, 6);
    await world.open(tester);
    await openInsightsTab(tester, 'Mood');

    expect(find.text('Mood over time'), findsOneWidget);
    expect(find.text('Needs moods on 2 different days'), findsOneWidget);
    expect(find.text('Your mood by time of day and weekday'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(4));
  });

  testWidgets('charts fit a narrow phone and answer a tap', (tester) async {
    final world = await moodyWorld();
    await world.open(tester, size: const Size(320, 640));
    await openInsightsTab(tester, 'Mood');

    await tester.tap(find.byType(LineChart));
    await tester.pumpAndSettle();
    // The list builds lazily: scroll by a title, then tap its chart.
    await scrollToInsight(tester, find.text('By time of day'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BarChart).first);
    await tester.pumpAndSettle();
    await scrollToInsight(tester, find.text('By weekday'));
    // Overflow anywhere above would have failed the test.
  });
}
