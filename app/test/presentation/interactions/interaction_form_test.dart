import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  // Midday on Saturday 12 December 2026, UTC.
  FakeClock clock() => FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));
  final created = DateTime.utc(2026);

  Finder rating(int value) => find.bySemanticsLabel('How it went $value of 10');
  Finder moodAfter(int value) =>
      find.bySemanticsLabel('Mood after $value of 10');
  Finder chip(String name) => find.widgetWithText(FilterChip, name);
  Finder save() => find.widgetWithText(TextButton, 'Save');

  /// The page's list; its text fields scroll too, so "the" scrollable
  /// must be named.
  Finder page() => find.byType(Scrollable).first;

  ({
    FakeTagRepository tags,
    FakeMoodRepository moods,
    FakePersonRepository people,
    FakeInteractionRepository interactions,
  })
  seeded() {
    final tags = FakeTagRepository();
    final moods = FakeMoodRepository(tags: tags);
    return (
      tags: tags,
      moods: moods,
      people: FakePersonRepository(
        tags: tags,
        people: [
          Person(
            id: 'ani',
            name: 'Ani',
            closeness: Score(8),
            createdAt: created,
          ),
          Person(
            id: 'ben',
            name: 'Ben',
            closeness: Score(4),
            createdAt: created,
          ),
          Person(
            id: 'olga',
            name: 'Olga',
            closeness: Score(6),
            createdAt: created,
            archivedAt: created,
          ),
        ],
      ),
      interactions: FakeInteractionRepository(tags: tags, moods: moods),
    );
  }

  Future<void> pump(
    WidgetTester tester,
    ({
      FakeTagRepository tags,
      FakeMoodRepository moods,
      FakePersonRepository people,
      FakeInteractionRepository interactions,
    })
    data, {
    Size size = const Size(400, 800),
  }) => pumpOrbitApp(
    tester,
    clock: clock(),
    tags: data.tags,
    moods: data.moods,
    people: data.people,
    interactions: data.interactions,
    size: size,
  );

  Future<void> openForm(WidgetTester tester) async {
    await tester.tap(
      find.widgetWithText(FloatingActionButton, 'Log interaction'),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a quick log from Today: who, how it went, save', (tester) async {
    final data = seeded();
    await pump(tester, data);
    await openForm(tester);

    expect(tester.widget<TextButton>(save()).onPressed, isNull);
    // Archived people aren't offered as chips.
    expect(chip('Olga'), findsNothing);
    await tester.tap(chip('Ani'));
    await tester.pump();
    await tester.tap(rating(7).first);
    await tester.pump();
    await tester.tap(save());
    await tester.pumpAndSettle();

    final saved = data.interactions.interactions.single;
    expect(saved.participantIds, {'ani'});
    expect(saved.type, InteractionType.inPerson);
    expect(saved.rating, Score(7));
    expect(find.text('Met Ani'), findsOneWidget);
    expect(find.text('Went 7 of 10'), findsOneWidget);
  });

  testWidgets('someone new can be added from search, and archived found', (
    tester,
  ) async {
    final data = seeded();
    await pump(tester, data);
    await openForm(tester);

    await tester.tap(find.text('Search…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'olg');
    await tester.pump();
    expect(find.text('Archived'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Maya');
    await tester.pump();
    await tester.tap(find.text('Add “Maya”'));
    await tester.pumpAndSettle();
    expect(find.text('Done · 1 picked'), findsOneWidget);
    await tester.tap(find.text('Done · 1 picked'));
    await tester.pumpAndSettle();

    expect(chip('Maya'), findsOneWidget);
    await tester.tap(find.text('Call'));
    await tester.tap(save());
    await tester.pumpAndSettle();

    final maya = data.people.people.firstWhere((p) => p.name == 'Maya');
    expect(maya.closeness, Score(5));
    expect(data.interactions.interactions.single.participantIds, {maya.id});
    expect(find.text('Call with Maya'), findsOneWidget);
  });

  testWidgets('a mood after shows inside the row, and stays after delete', (
    tester,
  ) async {
    final data = seeded();
    await pump(tester, data);
    await openForm(tester);

    await tester.tap(chip('Ben'));
    await tester.enterText(
      find.widgetWithText(
        TextField,
        'What would you do differently next time?',
      ),
      'Ask about his trip',
    );
    await tester.scrollUntilVisible(
      find.text('Add mood after'),
      200,
      scrollable: page(),
    );
    await tester.ensureVisible(find.text('Add mood after'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add mood after'));
    await tester.pumpAndSettle();
    // The scale opens just below the visible part of the form.
    await tester.scrollUntilVisible(
      find.text('How did you feel afterwards?'),
      200,
      scrollable: page(),
    );
    await tester.tap(moodAfter(6).first);
    await tester.tap(save());
    await tester.pumpAndSettle();

    expect(find.text('Mood after 6'), findsOneWidget);
    expect(find.text('Next time: Ask about his trip'), findsOneWidget);
    // One row, not two: the mood after has no row of its own...
    expect(find.text('Mood 6'), findsNothing);
    // ...but it is a real mood, so the day strip shows.
    expect(find.text('Your day'), findsOneWidget);

    await tester.tap(find.text('Met Ben'));
    await tester.pumpAndSettle();
    expect(find.text('Edit interaction'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Delete interaction'),
      200,
      scrollable: page(),
    );
    await tester.ensureVisible(find.text('Delete interaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete interaction'));
    await tester.pumpAndSettle();
    expect(
      find.text('The mood you logged with it stays on your day.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Interaction deleted'), findsOneWidget);
    expect(find.text('Met Ben'), findsNothing);
    expect(find.text('Mood 6'), findsOneWidget);
    expect(data.moods.entries.single.interactionId, isNull);
  });

  testWidgets('logging from a person page picks them; it shows there', (
    tester,
  ) async {
    final data = seeded();
    await pump(tester, data);
    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ani'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing logged with Ani yet.'), findsOneWidget);

    await openForm(tester);
    final picked = tester.widget<FilterChip>(chip('Ani'));
    expect(picked.selected, isTrue);
    await tester.tap(find.text('Message'));
    await tester.tap(rating(9).first);
    await tester.tap(save());
    await tester.pumpAndSettle();

    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Went 9 of 10'), findsOneWidget);
  });

  testWidgets('People rows show how things went lately', (tester) async {
    final data = seeded();
    for (final (day, value) in [(9, 6), (10, 8)]) {
      await data.interactions.create(
        InteractionInput(
          moment: LocalMoment.fromLocal(
            DateTime(2026, 12, day, 18),
            Duration.zero,
          ),
          participantIds: {'ani', 'ben'},
          rating: Score(value),
        ),
      );
    }
    await data.interactions.create(
      InteractionInput(
        moment: LocalMoment.fromLocal(DateTime(2026, 12, 11, 9), Duration.zero),
        participantIds: {'ben'},
      ),
    );
    await pump(tester, data);
    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Lately: 7 of 10'), findsNWidgets(2));
    expect(find.text('Yesterday'), findsOneWidget, reason: 'Ben, unrated');
    expect(find.text('2 days ago'), findsOneWidget, reason: 'Ani');
  });

  testWidgets('leaving with something picked asks first', (tester) async {
    final data = seeded();
    await pump(tester, data);
    await openForm(tester);
    await tester.tap(chip('Ani'));
    await tester.pump();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Log interaction'), findsOneWidget, reason: 'the button');
    expect(data.interactions.interactions, isEmpty);
  });

  testWidgets('fits a narrow phone', (tester) async {
    final data = seeded();
    await data.interactions.create(
      InteractionInput(
        moment: LocalMoment.fromLocal(DateTime(2026, 12, 12, 9), Duration.zero),
        participantIds: {'ani', 'ben'},
        type: InteractionType.message,
        rating: Score(4),
        wentWell: 'We sorted out the plan for the weekend trip together',
        moodAfter: MoodAfterInput(score: Score(5)),
      ),
    );
    await pump(tester, data, size: const Size(320, 640));
    expect(find.text('Messages with Ani and Ben'), findsOneWidget);

    await openForm(tester);
    await tester.scrollUntilVisible(
      find.text('Add mood after'),
      200,
      scrollable: page(),
    );
    await tester.ensureVisible(find.text('Add mood after'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add mood after'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.widgetWithText(TextField, 'Mood note'),
      200,
      scrollable: page(),
    );
    // Overflow anywhere above would have failed the test.
    expect(find.text('Mood tags'), findsOneWidget);
  });
}
