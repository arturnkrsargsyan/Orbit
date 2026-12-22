import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/home_tabs.dart';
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

  /// "Saved 7 at …": the test device writes times its own way.
  Finder savedLine(int value) => find.textContaining('Saved $value at ');

  testWidgets('a tap on a number saves the mood; details can follow', (
    tester,
  ) async {
    final moods = FakeMoodRepository();
    await pumpOrbitApp(tester, clock: clock(), moods: moods);
    expect(find.text('Low'), findsOneWidget);

    await tester.tap(scale(7));
    await tester.pumpAndSettle();
    expect(find.text('New mood'), findsNothing);
    expect(moods.entries.single.score, Score(7));
    expect(
      moods.entries.single.moment,
      LocalMoment.fromLocal(DateTime(2026, 12, 12, 15, 30), offset),
    );
    expect(savedLine(7), findsOneWidget);
    expect(find.text('Low'), findsNothing, reason: 'the line replaces it');
    expect(find.text('Mood 7'), findsOneWidget);
    expect(
      tester.getSemantics(scale(7)),
      matchesSemantics(
        label: 'Mood 7 of 10',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
      ),
    );

    await tester.tap(find.text('Add details'));
    await tester.pumpAndSettle();
    expect(find.text('Edit mood'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Good coffee');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(moods.entries.single.note, 'Good coffee');
    expect(find.text('Good coffee'), findsOneWidget);
  });

  testWidgets('a slip is fixed by tapping again, or undone; at 320 wide', (
    tester,
  ) async {
    final moods = FakeMoodRepository();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      moods: moods,
      size: const Size(320, 640),
    );
    await tester.tap(scale(7));
    await tester.pumpAndSettle();
    await tester.tap(scale(8));
    await tester.pumpAndSettle();
    expect(moods.entries.single.score, Score(8));
    expect(savedLine(8), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(moods.entries, isEmpty);
    expect(savedLine(8), findsNothing);
    expect(find.text('Low'), findsOneWidget);
  });

  testWidgets('after a minute, or after leaving Today, a tap is a new mood', (
    tester,
  ) async {
    final moods = FakeMoodRepository();
    await pumpOrbitApp(tester, clock: clock(), moods: moods);
    await tester.tap(scale(7));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(savedLine(7), findsNothing);

    // Another tab, another page, another day.
    final waysOut = <Future<void> Function()>[
      () async {
        await openTab(tester, HomeTab.people);
        await openTab(tester, HomeTab.today);
      },
      () async {
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        await tester.pageBack();
      },
      () async {
        await tester.tap(find.byTooltip('Previous day'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Back to today'));
      },
    ];
    for (final (index, leaveAndReturn) in waysOut.indexed) {
      await tester.tap(scale(6));
      await tester.pumpAndSettle();
      expect(savedLine(6), findsOneWidget, reason: 'before way $index');
      await leaveAndReturn();
      await tester.pumpAndSettle();
      expect(savedLine(6), findsNothing, reason: 'after way $index');
    }
    expect(moods.entries.map((m) => m.score.value), [7, 6, 6, 6]);
  });

  testWidgets('a tap that couldn’t be saved says so', (tester) async {
    final moods = FakeMoodRepository()
      ..failNextWrite = const ValidationFailure('no');
    await pumpOrbitApp(tester, clock: clock(), moods: moods);
    await tester.tap(scale(7));
    await tester.pumpAndSettle();
    expect(
      find.text('Couldn’t save this mood. Please try again.'),
      findsOneWidget,
    );
    expect(savedLine(7), findsNothing);
  });

  testWidgets('a new tag can be added from the sheet', (tester) async {
    final tags = FakeTagRepository();
    final moods = FakeMoodRepository(tags: tags);
    await pumpOrbitApp(tester, clock: clock(), tags: tags, moods: moods);

    await tester.tap(scale(5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add tag'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'New tag'), 'calm');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilterChip, 'calm'), findsOneWidget);
    await tester.tap(find.text('Save changes'));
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
