import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/moods/day_moods_watcher/day_moods_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  const offset = Duration(hours: 4);
  // 15:30 on Saturday 12 December 2026 at UTC+4.
  late FakeClock clock;
  late FakeMoodRepository moods;
  late DayMoodsWatcherCubit cubit;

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
    cubit = DayMoodsWatcherCubit(moods, clock);
  });

  tearDown(() => cubit.close());

  test('starts on today and loads its moods', () async {
    expect(cubit.state.day, today);
    expect(cubit.state.isToday, isTrue);

    cubit.start();
    await settle();

    expect(cubit.state.status, DayMoodsStatus.success);
    expect(cubit.state.moods.map((m) => m.score.value), [6]);
    expect(cubit.state.hasAnyMood, isTrue);
  });

  test('moves back a day and refuses the future', () async {
    cubit.start();
    await settle();

    cubit.previousDay();
    expect(cubit.state.day, yesterday);
    expect(cubit.state.status, DayMoodsStatus.inProgress);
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
    expect(cubit.state.status, DayMoodsStatus.failure);

    moods.failWatch = null;
    cubit.retry();
    await settle();
    expect(cubit.state.status, DayMoodsStatus.success);
  });

  test('knows when no mood was ever logged', () async {
    final empty = DayMoodsWatcherCubit(FakeMoodRepository(), clock)..start();
    addTearDown(empty.close);
    await settle();
    expect(empty.state.hasAnyMood, isFalse);
  });
}
