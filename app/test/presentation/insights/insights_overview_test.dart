import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/visuals/funnel_chart.dart';
import 'package:orbit/presentation/people/person_screen.dart';
import 'package:orbit_core/orbit_core.dart';

import 'insights_helpers.dart';

/// The day dots' Tooltip skips semantics, which find.byTooltip reads.
Finder dayTip(String message) =>
    find.byWidgetPredicate((w) => w is Tooltip && w.message == message);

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
    expect(find.text('Interactions'), findsOneWidget);
    expect(find.text('People seen'), findsOneWidget);
    // Each day's dot carries its number, and its exact average on a tap.
    expect(dayTip('Friday · 8.0 · 1 mood'), findsOneWidget);
    expect(dayTip('Thursday · 4.0 · 1 mood'), findsOneWidget);
    expect(find.text('Fri'), findsOneWidget);
    expect(find.text('Thu'), findsOneWidget);
    expect(find.text('Saw most'), findsOneWidget);

    // Last week (30 Nov – 6 Dec) had nothing logged.
    await tester.tap(find.text('Last week'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly summary'), findsOneWidget);

    await scrollToInsight(tester, find.text('Plan something'));
    expect(find.text('Worth a look'), findsOneWidget);
    expect(find.text('drifting'), findsOneWidget);
    // The caption names the bar's parts.
    expect(find.text('usually ~10 days'), findsOneWidget);
    expect(find.text('7 weeks since you met'), findsOneWidget);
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
    expect(find.text('Interactions'), findsOneWidget);
  });

  testWidgets('saw most: tied names, or a count opening a list', (
    tester,
  ) async {
    final world = InsightsWorld(
      people: [testPerson('Ani'), testPerson('Ben'), testPerson('Cleo')],
    );
    await world.talk(1, {'ani', 'ben', 'cleo'});
    await world.talk(2, {'ani', 'ben', 'cleo'});
    await world.open(tester);

    await tester.tap(find.text('3 people'));
    await tester.pumpAndSettle();
    expect(find.text('Saw most'), findsNWidgets(2));
    await tester.tap(find.text('Ben').last);
    await tester.pumpAndSettle();
    expect(find.byType(PersonScreen), findsOneWidget);
  });

  testWidgets('a name in the week opens their page', (tester) async {
    final world = InsightsWorld(people: [testPerson('Ani')]);
    await world.talk(1, {'ani'});
    await world.open(tester);

    await tester.tap(find.text('Ani'));
    await tester.pumpAndSettle();
    expect(find.byType(PersonScreen), findsOneWidget);
  });

  testWidgets('plans as a funnel', (tester) async {
    final world = InsightsWorld(people: [testPerson('Ani')]);
    // 3 ended: follow-through shows.
    await world.plan(PlanStatus.done, {'ani'});
    await world.plan(PlanStatus.done, {'ani'});
    await world.plan(PlanStatus.didntHappen, {'ani'});
    await world.plan(PlanStatus.open, {'ani'});
    await world.open(tester);

    Finder inFunnel(String text) => find.descendant(
      of: find.byType(FunnelChart),
      matching: find.text(text),
    );

    await scrollToInsight(tester, find.text('Logged'));
    // Made at the start of the year: none in 3 months, so all time first.
    expect(find.text('All time'), findsOneWidget);
    expect(inFunnel('4'), findsOneWidget);
    expect(inFunnel('3'), findsOneWidget);
    expect(inFunnel('2'), findsOneWidget);
    // Done of ended; and the share followed through overall.
    expect(find.text('67%'), findsNWidgets(2));
    expect(find.text('2/3'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Month'));
    await tester.pumpAndSettle();
    expect(find.text('Last month'), findsOneWidget);
    expect(find.text('No plans made in this time.'), findsOneWidget);
    expect(find.byType(FunnelChart), findsNothing);
  });
}
