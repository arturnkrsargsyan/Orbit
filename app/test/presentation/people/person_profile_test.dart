import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  const sister = Tag(id: 'sister', kind: TagKind.relation, label: 'sister');
  const teacher = Tag(id: 'teacher', kind: TagKind.relation, label: 'teacher');
  // Midday on 12 December 2026.
  FakeClock clock() => FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));
  final created = DateTime.utc(2026);
  LocalMoment daysAgo(int days, int hour) =>
      LocalMoment.fromLocal(DateTime(2026, 12, 12 - days, hour), Duration.zero);

  Person person(String id, String name, {bool archived = false}) => Person(
    id: id,
    name: name,
    closeness: Score(5),
    createdAt: created,
    archivedAt: archived ? created : null,
  );

  /// Ani with six interactions: three rated well this week, one poorly the
  /// week before, one in November and one unrated. The three this week had
  /// a mood of 5 before and 7 after.
  Future<
    ({
      FakeTagRepository tags,
      FakePersonRepository people,
      FakeMoodRepository moods,
      FakeInteractionRepository interactions,
      FakeRelationRepository relations,
    })
  >
  seeded() async {
    final tags = FakeTagRepository(tags: [sister, teacher]);
    final people = FakePersonRepository(
      tags: tags,
      people: [
        person('ani', 'Ani'),
        person('ben', 'Ben'),
        person('cleo', 'Cleo', archived: true),
      ],
    );
    final moods = FakeMoodRepository(tags: tags);
    final interactions = FakeInteractionRepository(tags: tags, moods: moods);
    for (final (days, rating) in [(1, 8), (3, 7), (5, 9)]) {
      await moods.create(MoodInput(moment: daysAgo(days, 8), score: Score(5)));
      await interactions.create(
        InteractionInput(
          moment: daysAgo(days, 10),
          participantIds: {'ani'},
          rating: Score(rating),
          moodAfter: MoodAfterInput(score: Score(7)),
        ),
      );
    }
    for (final (days, rating) in [(2, null), (8, 4), (40, 5)]) {
      await interactions.create(
        InteractionInput(
          moment: daysAgo(days, 10),
          participantIds: {'ani'},
          rating: rating == null ? null : Score(rating),
        ),
      );
    }
    final relations = FakeRelationRepository(tags: tags);
    await relations.create(
      const RelationInput(
        fromPersonId: 'cleo',
        toPersonId: 'ani',
        labelTagId: 'teacher',
      ),
    );
    return (
      tags: tags,
      people: people,
      moods: moods,
      interactions: interactions,
      relations: relations,
    );
  }

  Future<void> openAni(WidgetTester tester) async {
    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ani'));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('how it’s going: trend by range and the effect on you', (
    tester,
  ) async {
    final data = await seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
      moods: data.moods,
      interactions: data.interactions,
      relations: data.relations,
    );
    await openAni(tester);

    expect(find.text('How it’s going'), findsOneWidget);
    // Three ratings this week, so the week shows first.
    expect(find.text('Last week: 8.0 on average, up from 4.0'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();
    expect(find.text('All time: 6.6 on average · 5 ratings'), findsOneWidget);

    await scrollTo(tester, find.text('Effect on you'));
    expect(
      find.text(
        'Early sign: Your mood is 2.0 higher after time with Ani (5.0 → 7.0)',
      ),
      findsOneWidget,
    );
    expect(find.text('All time · based on 3 interactions'), findsOneWidget);

    // Met on 6 different days: gaps of 1, 1, 2, 3 and 32 days.
    await scrollTo(tester, find.text('Rhythm'));
    expect(
      find.text('You usually meet every ~2 days · last time yesterday'),
      findsOneWidget,
    );
  });

  testWidgets('the name moves to the app bar once scrolled away', (
    tester,
  ) async {
    final data = await seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
      moods: data.moods,
      interactions: data.interactions,
      relations: data.relations,
    );
    await openAni(tester);
    final inAppBar = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('Ani'),
    );
    expect(inAppBar, findsNothing);

    await scrollTo(tester, find.text('Add connection'));
    expect(inAppBar, findsOneWidget);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(inAppBar, findsNothing);
  });

  testWidgets('see all lists every interaction by month', (tester) async {
    final data = await seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
      moods: data.moods,
      interactions: data.interactions,
      relations: data.relations,
    );
    await openAni(tester);

    await scrollTo(tester, find.text('See all (6)'));
    await tester.tap(find.text('See all (6)'));
    await tester.pumpAndSettle();

    expect(find.text('With Ani'), findsOneWidget);
    expect(find.text('December 2026 · 5'), findsOneWidget);
    expect(find.text('November 2026 · 1'), findsOneWidget);
  });

  testWidgets('a connection is written as a sentence and shows on both '
      'pages', (tester) async {
    final data = await seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
      moods: data.moods,
      interactions: data.interactions,
      relations: data.relations,
    );
    await openAni(tester);

    // The connection to archived Cleo stays.
    final cleo = find.text('Cleo is Ani’s teacher', findRichText: true);
    await scrollTo(tester, cleo);
    expect(cleo, findsOneWidget);

    await scrollTo(tester, find.text('Add connection'));
    await tester.tap(find.text('Add connection'));
    await tester.pumpAndSettle();
    expect(find.text('New connection'), findsOneWidget);

    await tester.tap(find.text('Pick someone'));
    await tester.pumpAndSettle();
    // Not Ani herself.
    expect(find.widgetWithText(ListTile, 'Ani'), findsNothing);
    await tester.tap(find.widgetWithText(ListTile, 'Ben'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'What they are'),
      'sis',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(ActionChip, 'sister'));
    await tester.pump();
    expect(find.text('Ani is Ben’s sister'), findsOneWidget);
    await tester.tap(find.byTooltip('Swap'));
    await tester.pump();
    expect(find.text('Ben is Ani’s sister'), findsOneWidget);

    await tester.tap(find.text('Save connection'));
    await tester.pumpAndSettle();
    final saved = data.relations.relations.last;
    expect((saved.fromPersonId, saved.toPersonId), ('ben', 'ani'));
    expect(saved.label, sister);

    final sentence = find.text('Ben is Ani’s sister', findRichText: true);
    await scrollTo(tester, sentence);
    await tester.tap(sentence);
    await tester.pumpAndSettle();
    // Ben's page has the same sentence.
    await scrollTo(tester, sentence);
    expect(sentence, findsOneWidget);

    await tester.tap(find.byTooltip('Connection options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this connection?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Connection deleted'), findsOneWidget);
    expect(sentence, findsNothing);
    expect(find.text('No connections yet'), findsOneWidget);
    expect(data.relations.relations, hasLength(1));
  });

  testWidgets('fits a narrow phone', (tester) async {
    final data = await seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
      moods: data.moods,
      interactions: data.interactions,
      relations: data.relations,
      size: const Size(320, 640),
    );
    await openAni(tester);
    await scrollTo(tester, find.text('Add connection'));
    await tester.tap(find.text('Add connection'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick someone'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Ben'));
    await tester.pumpAndSettle();
    // Overflow anywhere above would have failed the test.
    expect(find.text('Save connection'), findsOneWidget);
  });
}
