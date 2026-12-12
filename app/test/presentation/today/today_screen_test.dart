import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  const offset = Duration(hours: 4);
  // 15:30 on Saturday 12 December 2026 at UTC+4.
  FakeClock clock() =>
      FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 11, 30), utcOffset: offset);

  LocalMoment at(int day, int hour) =>
      LocalMoment.fromLocal(DateTime(2026, 12, day, hour), offset);

  Finder scale(int value) => find.bySemanticsLabel('Mood $value of 10');

  Future<(FakeTagRepository, FakeMoodRepository)> seeded() async {
    final tags = FakeTagRepository();
    final tired = (await tags.findOrCreate(
      TagKind.mood,
      'tired',
    )).getOrElse((f) => throw StateError('$f'));
    final moods = FakeMoodRepository(tags: tags);
    await moods.create(
      MoodInput(
        moment: at(12, 9),
        score: Score(4),
        note: 'Slow start',
        tagIds: {tired.id},
      ),
    );
    await moods.create(MoodInput(moment: at(12, 13), score: Score(8)));
    return (tags, moods);
  }

  testWidgets('a first-time user is welcomed', (tester) async {
    await pumpOrbitApp(tester, clock: clock());

    expect(find.text('Today'), findsWidgets);
    expect(find.text('How are you feeling?'), findsOneWidget);
    expect(find.text('Welcome to Orbit'), findsOneWidget);
  });

  testWidgets('shows the day’s moods in order, with the strip', (tester) async {
    final (tags, moods) = await seeded();
    await pumpOrbitApp(tester, clock: clock(), tags: tags, moods: moods);

    expect(find.text('Started at 4 · now 8'), findsOneWidget);
    final four = tester.getTopLeft(find.text('Mood 4'));
    final eight = tester.getTopLeft(find.text('Mood 8'));
    expect(four.dy, lessThan(eight.dy));
    expect(find.text('tired'), findsOneWidget);
    expect(find.text('Slow start'), findsOneWidget);
    expect(find.text('Welcome to Orbit'), findsNothing);
  });

  testWidgets('tapping a number opens the sheet and saves the mood', (
    tester,
  ) async {
    final moods = FakeMoodRepository();
    await pumpOrbitApp(tester, clock: clock(), moods: moods);

    await tester.tap(scale(7).first);
    await tester.pumpAndSettle();
    expect(find.text('New mood'), findsOneWidget);
    expect(
      tester.getSemantics(scale(7).last),
      matchesSemantics(
        label: 'Mood 7 of 10',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
      ),
    );

    await tester.enterText(find.byType(TextField), 'Good coffee');
    await tester.tap(find.text('Save mood'));
    await tester.pumpAndSettle();

    expect(find.text('New mood'), findsNothing);
    expect(moods.entries.single.score, Score(7));
    expect(moods.entries.single.note, 'Good coffee');
    expect(find.text('Mood 7'), findsOneWidget);
    expect(find.text('Good coffee'), findsOneWidget);
  });

  testWidgets('a new tag can be added from the sheet', (tester) async {
    final tags = FakeTagRepository();
    final moods = FakeMoodRepository(tags: tags);
    await pumpOrbitApp(tester, clock: clock(), tags: tags, moods: moods);

    await tester.tap(scale(5).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add tag'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'New tag'), 'calm');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilterChip, 'calm'), findsOneWidget);
    await tester.tap(find.text('Save mood'));
    await tester.pumpAndSettle();
    expect(moods.entries.single.tags.single.label, 'calm');
  });

  testWidgets('a mood is edited, and deleted after confirming', (tester) async {
    final (tags, moods) = await seeded();
    await pumpOrbitApp(tester, clock: clock(), tags: tags, moods: moods);

    await tester.tap(find.text('Mood 8'));
    await tester.pumpAndSettle();
    expect(find.text('Edit mood'), findsOneWidget);
    await tester.tap(scale(9).last);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Mood 9'), findsOneWidget);

    await tester.tap(find.text('Mood 9'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete mood'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this mood?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(moods.entries, hasLength(2));

    await tester.tap(find.byTooltip('Delete mood'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(moods.entries, hasLength(1));
    expect(find.text('Mood 9'), findsNothing);
    expect(find.text('Mood deleted'), findsOneWidget);
  });

  testWidgets('moves to earlier days and back to today', (tester) async {
    final (tags, moods) = await seeded();
    await pumpOrbitApp(tester, clock: clock(), tags: tags, moods: moods);

    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.chevron_right),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byTooltip('Previous day'));
    await tester.pumpAndSettle();
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Friday, 11 December'), findsOneWidget);
    expect(find.text('How did you feel that day?'), findsOneWidget);
    expect(find.text('Nothing logged on this day'), findsOneWidget);

    await tester.tap(find.text('Back to today'));
    await tester.pumpAndSettle();
    expect(find.text('Mood 8'), findsOneWidget);
    expect(find.text('Back to today'), findsNothing);
  });

  testWidgets('logging on a past day puts the mood on that day', (
    tester,
  ) async {
    final moods = FakeMoodRepository();
    await pumpOrbitApp(tester, clock: clock(), moods: moods);

    await tester.tap(find.byTooltip('Previous day'));
    await tester.pumpAndSettle();
    await tester.tap(scale(6).first);
    await tester.pumpAndSettle();
    expect(find.text('Yesterday'), findsWidgets);
    await tester.tap(find.text('Save mood'));
    await tester.pumpAndSettle();

    expect(moods.entries.single.moment.date, LocalDate(2026, 12, 11));
    expect(find.text('Mood 6'), findsOneWidget);
  });
}
