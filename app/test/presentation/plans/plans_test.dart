import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  // Midday on Saturday 12 December 2026.
  FakeClock clock() => FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));
  final created = DateTime.utc(2026);

  Person person(String id, String name, {PartialDate? birthday}) => Person(
    id: id,
    name: name,
    closeness: Score(5),
    createdAt: created,
    birthday: birthday ?? PartialDate.empty,
  );

  Plan plan(String id, String title, PlanWhen when, Set<String> people) => Plan(
    id: id,
    title: title,
    when: when,
    status: PlanStatus.open,
    personIds: people,
    createdAt: created,
  );

  /// Ani has a birthday on Monday; Ben has a dinner this month and a call
  /// from last week that's still open.
  ({
    FakeTagRepository tags,
    FakePersonRepository people,
    FakePlanRepository plans,
  })
  seeded({List<Plan> extra = const []}) {
    final tags = FakeTagRepository();
    final c = clock();
    return (
      tags: tags,
      people: FakePersonRepository(
        tags: tags,
        clock: c,
        people: [
          person('ani', 'Ani', birthday: PartialDate(day: 14, month: 12)),
          person('ben', 'Ben'),
        ],
      ),
      plans: FakePlanRepository(
        clock: c,
        plans: [
          plan('dinner', 'Dinner', PlanWhen.inMonth(2026, 12), {'ben'}),
          plan(
            'call',
            'Call about the trip',
            PlanWhen.onDay(LocalDate(2026, 12, 5)),
            {'ben'},
          ),
          ...extra,
        ],
      ),
    );
  }

  Future<void> pumpSeeded(
    WidgetTester tester, {
    List<Plan> extra = const [],
    Size size = const Size(400, 800),
    FakeInteractionRepository? interactions,
  }) async {
    final data = seeded(extra: extra);
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
      plans: data.plans,
      interactions: interactions,
      size: size,
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('Today: still open first, then plans and birthdays', (
    tester,
  ) async {
    await pumpSeeded(tester);

    expect(find.text('Coming up'), findsOneWidget);
    expect(find.text('Still open · Sat, 5 Dec · with Ben'), findsOneWidget);
    expect(find.text('Ani’s birthday'), findsOneWidget);
    expect(find.text('Mon, 14 Dec · in 2 days'), findsOneWidget);
    expect(find.text('December · with Ben'), findsOneWidget);
  });

  testWidgets('"Plan something" on a birthday plans it on the day, with a '
      'cake', (tester) async {
    await pumpSeeded(tester);

    await tapText(tester, 'Plan something');
    expect(find.text('New plan'), findsOneWidget);
    // Picked for you: Ani, on her birthday.
    expect(find.text('Monday, 14 December'), findsOneWidget);
    final birthdayChip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'On Ani’s birthday'),
    );
    expect(birthdayChip.selected, isTrue);

    await tester.enterText(
      find.widgetWithText(TextField, 'What'),
      'Surprise party',
    );
    await tapText(tester, 'Save plan');

    expect(find.text('New plan'), findsNothing);
    expect(find.text('Surprise party'), findsOneWidget);
    // Planned for, so the birthday line itself goes.
    expect(find.text('Ani’s birthday'), findsNothing);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Surprise party'),
        matching: find.byIcon(Icons.cake_outlined),
      ),
      findsOneWidget,
    );
  });

  testWidgets('still open: didn’t happen, or move the date', (tester) async {
    await pumpSeeded(tester);

    await tapText(tester, 'Call about the trip');
    expect(find.text('Move date'), findsOneWidget);
    await tapText(tester, 'Didn’t happen');
    expect(find.text('Call about the trip'), findsNothing);

    await tapText(tester, 'Dinner');
    await tapText(tester, 'Move date');
    expect(find.text('December 2026'), findsOneWidget);
    await tester.tap(find.byTooltip('Later'));
    await tester.pumpAndSettle();
    expect(find.text('January 2027'), findsOneWidget);
    await tapText(tester, 'Move');

    // January is later: Today points to it instead of listing it.
    expect(find.text('Dinner'), findsNothing);
    await tapText(tester, 'See all (2)');
    expect(find.text('Plans'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    expect(find.text('January 2027 · with Ben'), findsOneWidget);
  });

  testWidgets('more than four: "See all" opens every plan by section', (
    tester,
  ) async {
    await pumpSeeded(
      tester,
      extra: [
        for (var day = 15; day <= 17; day++)
          plan('d$day', 'Plan $day', PlanWhen.onDay(LocalDate(2026, 12, day)), {
            'ani',
          }),
        plan('someday', 'Trip', PlanWhen.someday, {'ani', 'ben'}),
      ],
    );

    expect(find.text('Plan 17'), findsNothing);
    // Still open, birthday, Plan 15–17, Dinner, and the trip.
    await tapText(tester, 'See all (7)');

    for (final heading in ['Still open', 'Coming up', 'Later']) {
      expect(find.text(heading), findsOneWidget);
    }
    expect(find.text('Plan 17'), findsOneWidget);
    expect(find.text('Someday · with Ani and Ben'), findsOneWidget);
  });

  testWidgets('a person’s plans: add one, mark it done and log how it went', (
    tester,
  ) async {
    final tags = FakeTagRepository();
    final interactions = FakeInteractionRepository(tags: tags);
    await pumpSeeded(tester, interactions: interactions);
    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ani'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Add plan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No plans yet'), findsOneWidget);
    await tapText(tester, 'Add plan');
    await tester.enterText(find.widgetWithText(TextField, 'What'), 'Picnic');
    await tapText(tester, 'Month');
    await tapText(tester, 'Save plan');
    // On her own page, "with Ani" goes without saying.
    expect(find.text('December'), findsOneWidget);

    await tapText(tester, 'Picnic');
    await tapText(tester, 'Done');
    expect(find.text('Log it?'), findsOneWidget);
    await tapText(tester, 'Log it');

    expect(find.text('Log interaction'), findsOneWidget);
    expect(find.text('From plan: Picnic'), findsOneWidget);
    final rating = find.bySemanticsLabel('How it went 8 of 10');
    await tester.ensureVisible(rating);
    await tester.tap(rating);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(interactions.interactions.single.participantIds, {'ani'});
    await tester.scrollUntilVisible(
      find.text('Earlier'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('December · Logged · went 8 of 10'), findsOneWidget);

    // The interaction remembers its plan.
    await tapText(tester, 'Picnic');
    await tapText(tester, 'Open what you logged');
    expect(find.text('Edit interaction'), findsOneWidget);
    expect(find.text('From plan: Picnic'), findsOneWidget);
  });

  testWidgets('delete asks first and points to "Didn’t happen"', (
    tester,
  ) async {
    await pumpSeeded(tester);

    await tapText(tester, 'Dinner');
    await tapText(tester, 'Delete');
    expect(find.text('Delete this plan?'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(find.text('Dinner'), findsOneWidget);

    await tapText(tester, 'Dinner');
    await tapText(tester, 'Delete');
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Dinner'), findsNothing);
    expect(find.text('Plan deleted'), findsOneWidget);
  });

  testWidgets('narrow phone: Today, the plan sheet and moving fit', (
    tester,
  ) async {
    await pumpSeeded(tester, size: const Size(320, 640));

    expect(find.text('Ani’s birthday'), findsOneWidget);
    await tapText(tester, 'Plan something');
    for (final kind in ['Year', 'Month', 'Day']) {
      await tapText(tester, kind);
    }
    // No date is someday.
    await tester.tap(find.byTooltip('No date'));
    await tester.pumpAndSettle();
    expect(find.text('Someday · no date yet'), findsOneWidget);
    // The sheet fills a short screen; close it as the back button would.
    Navigator.of(tester.element(find.text('New plan'))).pop();
    await tester.pumpAndSettle();

    await tapText(tester, 'Call about the trip');
    await tapText(tester, 'Move date');
    expect(find.text('Move “Call about the trip”'), findsOneWidget);
    // Overflow anywhere above would have failed the test.
  });
}
