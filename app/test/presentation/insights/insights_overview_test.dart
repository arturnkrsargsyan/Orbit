import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

    final plan = find.byTooltip('Plan something with Ani');
    await scrollToInsight(tester, plan);
    expect(find.text('Reach out'), findsOneWidget);
    expect(find.text('Usually every 10 days, now 50'), findsOneWidget);
    expect(find.text('Worth a look'), findsNothing, reason: 'no mistakes');
    await tester.ensureVisible(plan);
    await tester.pumpAndSettle();
    await tester.tap(plan);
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

  testWidgets('reach out: each reason in words, on a narrow phone', (
    tester,
  ) async {
    final world = InsightsWorld(
      people: [
        testPerson('Ani', closeness: 5, desired: 9),
        testPerson('Ben', closeness: 8),
        testPerson('Cleo', closeness: 6),
      ],
    );
    // Ani: every three days once, then a single time in 60 days.
    for (var day = 63; day < 130; day += 3) {
      await world.talk(day, {'ani'});
    }
    await world.talk(1, {'ani'});
    await world.open(tester, size: const Size(320, 640));

    await scrollToInsight(
      tester,
      find.text('You’d like to be closer · met 1× in 60 days'),
    );
    await scrollToInsight(
      tester,
      find.text('Closeness 8 · nothing logged yet'),
    );
    expect(find.text('Cleo'), findsNothing);
  });

  testWidgets('worth a look: only mistakes noted again this week', (
    tester,
  ) async {
    final world = InsightsWorld(people: [testPerson('Ani')]);
    final interrupted = await world.tag(TagKind.mistake, 'interrupted');
    await world.talk(1, {'ani'}, tagIds: {interrupted});
    await world.talk(3, {'ani'}, tagIds: {interrupted});
    await world.open(tester);

    await scrollToInsight(tester, find.text('Worth a look'));
    expect(find.text('interrupted'), findsWidgets);
    expect(find.text('Reach out'), findsNothing, reason: 'nobody to name');
  });

  testWidgets('plans: one number, over all time when none are recent', (
    tester,
  ) async {
    final world = InsightsWorld(people: [testPerson('Ani')]);
    await world.plan(PlanStatus.done, {'ani'});
    await world.plan(PlanStatus.done, {'ani'});
    await world.plan(PlanStatus.didntHappen, {'ani'});
    await world.plan(PlanStatus.open, {'ani'});
    await world.open(tester);

    await scrollToInsight(tester, find.text('Based on 3 ended plans'));
    // The fake makes plans at the start of the year.
    expect(find.text('All time'), findsOneWidget);
    expect(find.text('67%'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets('plans stay locked until three have ended', (tester) async {
    final world = InsightsWorld(people: [testPerson('Ani')]);
    await world.talk(1, {'ani'});
    await world.plan(PlanStatus.done, {'ani'});
    await world.open(tester);

    await scrollToInsight(tester, find.text('Plans follow-through'));
    expect(find.text('Followed through'), findsNothing);
  });
}
