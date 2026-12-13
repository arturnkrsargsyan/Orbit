import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/today/day_watcher/day_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  const offset = Duration(hours: 4);
  // 15:30 on Saturday 12 December 2026 at UTC+4.
  late FakeClock clock;
  late FakeMoodRepository moods;
  late DayWatcherCubit cubit;

  final today = LocalDate(2026, 12, 12);
  final yesterday = LocalDate(2026, 12, 11);

  LocalMoment at(LocalDate day, int hour) => LocalMoment.fromLocal(
    DateTime(day.year, day.month, day.day, hour),
    offset,
  );

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() async {
    clock = FakeClock(
      nowUtc: DateTime.utc(2026, 12, 12, 11, 30),
      utcOffset: offset,
    );
    moods = FakeMoodRepository();
    await moods.create(MoodInput(moment: at(today, 9), score: Score(6)));
    await moods.create(MoodInput(moment: at(yesterday, 20), score: Score(3)));
    cubit = DayWatcherCubit(
      moods,
      FakeInteractionRepository(),
      FakePersonRepository(),
      clock,
    );
  });

  tearDown(() => cubit.close());

  test('starts on today and loads its moods', () async {
    expect(cubit.state.day, today);
    expect(cubit.state.isToday, isTrue);

    cubit.start();
    await settle();

    expect(cubit.state.status, DayStatus.success);
    expect(cubit.state.moods.map((m) => m.score.value), [6]);
    expect(cubit.state.hasAnyMood, isTrue);
  });

  test('moves back a day and refuses the future', () async {
    cubit.start();
    await settle();

    cubit.previousDay();
    expect(cubit.state.day, yesterday);
    expect(cubit.state.status, DayStatus.inProgress);
    await settle();
    expect(cubit.state.moods.map((m) => m.score.value), [3]);

    cubit.showDay(today.addDays(5));
    await settle();
    expect(cubit.state.day, today);

    cubit.nextDay();
    expect(cubit.state.day, today);
  });

  test('follows new moods while watching', () async {
    cubit.start();
    await settle();

    await moods.create(MoodInput(moment: at(today, 14), score: Score(9)));
    await settle();

    expect(cubit.state.moods.map((m) => m.score.value), [6, 9]);
  });

  test('after midnight, today moves on only if it was on screen', () async {
    cubit.start();
    await settle();

    clock.advance(const Duration(hours: 10)); // 01:30 on the 13th
    cubit.refreshToday();
    await settle();
    expect(cubit.state.day, LocalDate(2026, 12, 13));
    expect(cubit.state.moods, isEmpty);

    // Looking at the 12th when the 14th begins: the screen stays put.
    cubit.previousDay();
    clock.advance(const Duration(days: 1));
    cubit.refreshToday();
    expect(cubit.state.day, today);
    expect(cubit.state.today, LocalDate(2026, 12, 14));
  });

  test('reports a failure and can retry', () async {
    moods.failWatch = const UnexpectedFailure('disk');
    cubit.start();
    await settle();
    expect(cubit.state.status, DayStatus.failure);

    moods.failWatch = null;
    cubit.retry();
    await settle();
    expect(cubit.state.status, DayStatus.success);
  });

  test('knows when no mood was ever logged', () async {
    final empty = DayWatcherCubit(
      FakeMoodRepository(),
      FakeInteractionRepository(),
      FakePersonRepository(),
      clock,
    )..start();
    addTearDown(empty.close);
    await settle();
    expect(empty.state.hasAnyMood, isFalse);
  });

  test('interactions join the day; a mood after sits inside its row', () async {
    final people = FakePersonRepository(
      people: [
        Person(
          id: 'ani',
          name: 'Ani',
          closeness: Score(5),
          createdAt: DateTime.utc(2026),
        ),
      ],
    );
    final interactions = FakeInteractionRepository(moods: moods);
    await interactions.create(
      InteractionInput(
        moment: at(today, 11),
        participantIds: {'ani'},
        moodAfter: MoodAfterInput(score: Score(8)),
      ),
    );
    await interactions.create(
      InteractionInput(moment: at(yesterday, 11), participantIds: {'ani'}),
    );
    final day = DayWatcherCubit(moods, interactions, people, clock)..start();
    addTearDown(day.close);
    await settle();

    expect(day.state.status, DayStatus.success);
    expect(day.state.interactions, hasLength(1));
    expect(day.state.moods, hasLength(2), reason: 'the strip counts it');
    final entries = day.state.entries;
    expect(entries.map((e) => e.runtimeType), [
      MoodDayEntry,
      InteractionDayEntry,
    ]);
    final row = entries.last as InteractionDayEntry;
    expect(row.people.single.name, 'Ani');
    expect(row.interaction.moodAfter!.score, Score(8));
  });

  test('a day with only an interaction is not empty', () async {
    final interactions = FakeInteractionRepository();
    await interactions.create(
      InteractionInput(moment: at(today, 8), participantIds: {'ani'}),
    );
    final day = DayWatcherCubit(
      FakeMoodRepository(),
      interactions,
      FakePersonRepository(),
      clock,
    )..start();
    addTearDown(day.close);
    await settle();
    expect(day.state.isEmpty, isFalse);
  });
}
