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
  Finder save() => find.widgetWithText(FilledButton, 'Save');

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

    expect(tester.widget<FilledButton>(save()).onPressed, isNull);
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

  /// Scrolls the form until [target] can be tapped.
  Future<void> reveal(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(target, 200, scrollable: page());
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
  }

  testWidgets('a mood after shows inside the row, and stays after delete', (
    tester,
  ) async {
    final data = seeded();
    await pump(tester, data);
    await openForm(tester);

    await tester.tap(chip('Ben'));
    await reveal(tester, moodAfter(6));
    expect(find.text('How do you feel now?'), findsOneWidget);
    await tester.tap(moodAfter(6));
    await reveal(
      tester,
      find.widgetWithText(
        TextField,
        'What would you do differently next time?',
      ),
    );
    await tester.enterText(
      find.widgetWithText(
        TextField,
        'What would you do differently next time?',
      ),
      'Ask about his trip',
    );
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

  testWidgets('a mood logged just before is used, not doubled', (tester) async {
    final data = seeded();
    await pump(tester, data, size: const Size(320, 640));
    await tester.tap(find.bySemanticsLabel('Mood 7 of 10'));
    await tester.pumpAndSettle();

    await openForm(tester);
    await tester.tap(chip('Ani'));
    final offer = find.textContaining('Use your 7 from ');
    // The form reads the day's moods once; the fake's stream closes on the
    // real event loop, outside the test's time.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    await reveal(tester, offer);
    await tester.tap(offer);
    await tester.pumpAndSettle();
    expect(find.textContaining('Using your 7 from '), findsOneWidget);
    await tester.tap(save());
    await tester.pumpAndSettle();

    final mood = data.moods.entries.single;
    expect(mood.score, Score(7));
    expect(mood.interactionId, data.interactions.interactions.single.id);
    expect(find.text('Mood after 7'), findsOneWidget);
  });

  testWidgets('an edit opens More when it holds something, and keeps the '
      'mood’s tags and note', (tester) async {
    final data = seeded();
    final calm = (await data.tags.findOrCreate(
      TagKind.mood,
      'calm',
    )).getOrElse((f) => throw StateError('$f'));
    await data.interactions.create(
      InteractionInput(
        moment: LocalMoment.fromLocal(DateTime(2026, 12, 12, 9), Duration.zero),
        participantIds: {'ani'},
        wentWell: 'Listened',
        moodAfter: MoodAfterInput(
          score: Score(5),
          note: 'Lighter',
          tagIds: {calm.id},
        ),
      ),
    );
    await pump(tester, data, size: const Size(320, 640));
    await tester.tap(find.text('Met Ani'));
    await tester.pumpAndSettle();

    await reveal(tester, moodAfter(8));
    expect(find.text('How did you feel afterwards?'), findsOneWidget);
    await tester.tap(moodAfter(8));
    await reveal(tester, find.text('Listened'));
    await tester.tap(save());
    await tester.pumpAndSettle();

    var mood = data.moods.entries.single;
    expect(mood.score, Score(8));
    expect(mood.note, 'Lighter');
    expect(mood.tags.single.label, 'calm');

    // The mood's own sheet is where its note is changed.
    await tester.tap(find.text('Met Ani'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Tags and note'));
    await tester.tap(find.text('Tags and note'));
    await tester.pumpAndSettle();
    expect(find.text('Edit mood'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Calmer');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    await tester.tap(save());
    await tester.pumpAndSettle();
    mood = data.moods.entries.single;
    expect(mood.note, 'Calmer');
    expect(mood.interactionId, isNotNull);
  });

  testWidgets('Save stays above the keyboard', (tester) async {
    await pump(tester, seeded());
    await openForm(tester);
    const keyboard = 300.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(save()).dy,
      lessThanOrEqualTo(tester.view.physicalSize.height - keyboard),
    );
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
    await reveal(tester, find.text('More'));
    expect(find.text('What went well, mistakes, tags'), findsOneWidget);
    expect(find.text('Mistakes'), findsNothing);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Add tag'));
    // Overflow anywhere above would have failed the test.
    expect(find.text('Mistakes'), findsOneWidget);
  });
}
