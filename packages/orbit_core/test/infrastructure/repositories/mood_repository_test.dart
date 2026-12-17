import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/database/data_refresher_impl.dart';
import 'package:test/test.dart';

import 'harness.dart';

void main() {
  late Harness h;

  setUp(() => h = Harness());
  tearDown(() => h.close());

  MoodInput mood(
    int score,
    LocalMoment moment, {
    Set<String> tagIds = const {},
  }) => MoodInput(moment: moment, score: Score(score), tagIds: tagIds);

  LocalMoment at(int day, int hour, {int offsetHours = 4}) =>
      LocalMoment.fromLocal(
        DateTime(2026, 12, day, hour),
        Duration(hours: offsetHours),
      );

  test('creates and reads a mood with tags', () async {
    final tired = await h.tag(TagKind.mood, 'tired');
    final created = (await h.moods.create(
      mood(4, at(11, 9), tagIds: {tired.id}),
    )).orThrow();
    expect(created.score, Score(4));
    expect(created.tags.single.label, 'tired');
    expect(created.moment, at(11, 9));
  });

  test('cancelling a watch completes (no leaked listener)', () async {
    final subscription = h.moods
        .watchDays(LocalDate(2026, 12, 11), LocalDate(2026, 12, 11))
        .listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await subscription.cancel().timeout(const Duration(seconds: 2));
  });

  test(
    'a burst of changes during a load still ends on the latest data',
    () async {
      final day = LocalDate(2026, 12, 11);
      final seen = <int>[];
      final subscription = h.moods
          .watchDays(day, day)
          .listen((result) => seen.add(result.orThrow().length));
      addTearDown(subscription.cancel);
      for (var hour = 8; hour < 13; hour++) {
        await h.moods.create(mood(5, at(11, hour)));
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(seen.first, 0);
      expect(seen.last, 5);
    },
  );

  test('watchHasAny follows creating and deleting', () async {
    expect(await h.moods.watchHasAny().firstValue(), isFalse);
    final created = (await h.moods.create(mood(6, at(11, 9)))).orThrow();
    expect(await h.moods.watchHasAny().firstValue(), isTrue);
    (await h.moods.delete(created.id)).orThrow();
    expect(await h.moods.watchHasAny().firstValue(), isFalse);
  });

  test('watchLatest is the newest by when it happened', () async {
    expect(await h.moods.watchLatest().firstValue(), isNull);
    final later = (await h.moods.create(mood(7, at(12, 9)))).orThrow();
    // Logged afterwards, but for an earlier time: not the latest.
    await h.moods.create(mood(3, at(11, 9)));
    expect((await h.moods.watchLatest().firstValue())?.id, later.id);
    (await h.moods.delete(later.id)).orThrow();
    expect((await h.moods.watchLatest().firstValue())?.score, Score(3));
  });

  test('a refresh makes open lists read again', () async {
    final emitted = <Object?>[];
    final subscription = h.moods.watchLatest().listen(emitted.add);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(emitted, hasLength(1));
    DataRefresherImpl(h.db).refreshAll();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(emitted, hasLength(2));
    await subscription.cancel();
  });

  test('days are chosen by each entry’s own offset', () async {
    // 01:00 on 12 Dec in Manila is 17:00 UTC on 11 Dec.
    await h.moods.create(mood(3, at(12, 1, offsetHours: 8)));
    // 23:30 on 11 Dec in Yerevan.
    await h.moods.create(
      mood(
        8,
        LocalMoment.fromLocal(
          DateTime(2026, 12, 11, 23, 30),
          const Duration(hours: 4),
        ),
      ),
    );

    final day11 = await h.moods
        .watchDays(LocalDate(2026, 12, 11), LocalDate(2026, 12, 11))
        .firstValue();
    final day12 = await h.moods
        .watchDays(LocalDate(2026, 12, 12), LocalDate(2026, 12, 12))
        .firstValue();
    expect(day11.map((m) => m.score.value), [8]);
    expect(day12.map((m) => m.score.value), [3]);
  });

  test('a range is ordered oldest first', () async {
    await h.moods.create(mood(7, at(11, 20)));
    await h.moods.create(mood(3, at(11, 8)));
    final moods = await h.moods
        .watchDays(LocalDate(2026, 12, 10), LocalDate(2026, 12, 12))
        .firstValue();
    expect(moods.map((m) => m.score.value), [3, 7]);
  });

  test('update and delete', () async {
    final created = (await h.moods.create(mood(5, at(11, 9)))).orThrow();
    final updated = (await h.moods.update(
      created.id,
      MoodInput(moment: at(11, 10), score: Score(6), note: 'better'),
    )).orThrow();
    expect(updated.score, Score(6));
    expect(updated.note, 'better');

    (await h.moods.delete(created.id)).orThrow();
    expect(
      (await h.moods.watch(created.id).first).failure(),
      isA<NotFoundFailure>(),
    );
    final rows = await h.db.select(h.db.moodEntries).get();
    expect(rows.single.deletedAt, isNotNull, reason: 'kept as a tombstone');
  });

  test('only mood tags are allowed', () async {
    final friend = await h.tag(TagKind.role, 'friend');
    final result = await h.moods.create(
      mood(5, at(11, 9), tagIds: {friend.id}),
    );
    expect(result.failure(), isA<ValidationFailure>());
  });
}
