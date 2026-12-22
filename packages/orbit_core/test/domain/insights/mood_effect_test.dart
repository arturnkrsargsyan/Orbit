import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

void main() {
  const offset = Duration(hours: 4);
  LocalMoment at(int day, int hour, [int minute = 0]) =>
      LocalMoment.fromLocal(DateTime(2026, 12, day, hour, minute), offset);

  var moodId = 0;
  MoodEntry mood(LocalMoment moment, int score, {String? interactionId}) =>
      MoodEntry(
        id: 'm${moodId++}',
        moment: moment,
        score: Score(score),
        interactionId: interactionId,
      );

  Interaction interaction(String id, LocalMoment moment, {MoodEntry? after}) =>
      Interaction(
        id: id,
        moment: moment,
        type: InteractionType.inPerson,
        participantIds: const {'ani'},
        moodAfter: after,
      );

  test('pairs the latest mood before with the earliest after', () {
    final effect = MoodEffect.of(
      [interaction('i1', at(10, 12))],
      [
        mood(at(10, 7), 2),
        mood(at(10, 11), 4),
        mood(at(10, 13), 7),
        mood(at(10, 17), 9),
      ],
    );
    expect(effect.count, 1);
    expect(effect.averageBefore, 4);
    expect(effect.averageAfter, 7);
    expect(effect.change, 3);
  });

  test('a mood after wins over a later mood; moods further than 6 h away '
      'and at the same minute are ignored', () {
    final linked = mood(at(10, 12), 8, interactionId: 'i1');
    final effect = MoodEffect.of(
      [
        interaction('i1', at(10, 12), after: linked),
        // Before is 6 h 1 min away: no data point.
        interaction('i2', at(11, 12)),
      ],
      [
        mood(at(10, 9), 3),
        linked,
        mood(at(10, 13), 2),
        mood(at(11, 5, 59), 5),
        mood(at(11, 12), 6),
        mood(at(11, 14), 6),
      ],
    );
    expect(effect.count, 1);
    expect(effect.averageAfter, 8);
  });

  test('another interaction’s mood after is not this one’s "after"', () {
    final theirs = mood(at(10, 14), 9, interactionId: 'other');
    final effect = MoodEffect.of(
      [interaction('i1', at(10, 12))],
      [mood(at(10, 10), 4), theirs, mood(at(10, 15), 5)],
    );
    expect(effect.averageAfter, 5);
  });

  test('a mood exactly 6 h before still counts, among many far off', () {
    final effect = MoodEffect.of(
      [interaction('i1', at(20, 12))],
      [
        // Many days of moods before and after: the search jumps to the
        // window instead of walking them.
        for (var day = 1; day < 20; day++) mood(at(day, 12), 1),
        mood(at(20, 6), 3),
        mood(at(20, 18), 7),
        for (var day = 21; day < 30; day++) mood(at(day, 12), 10),
      ],
    );
    expect(effect.count, 1);
    expect(effect.averageBefore, 3);
    expect(effect.averageAfter, 7);
  });

  group('without a mood just before, your usual mood stands in', () {
    // Midday moods on [days] of December: more than 6 h from an evening.
    List<MoodEntry> middays(Iterable<int> days, int score) => [
      for (final day in days) mood(at(day, 12), score),
    ];
    Iterable<int> days(int from, int to) => [
      for (var day = from; day <= to; day++) day,
    ];

    test('the average of the 30 days before, and it says so', () {
      final after = mood(at(12, 20), 8, interactionId: 'i1');
      final effect = MoodEffect.of(
        [interaction('i1', at(12, 20), after: after)],
        [
          ...middays(days(1, 5), 4),
          ...middays(days(6, 10), 7),
          after,
          // Later moods say nothing about what was usual then.
          ...middays(days(13, 20), 1),
        ],
      );
      expect(effect.count, 1);
      expect(effect.usualCount, 1);
      expect(effect.averageBefore, 5.5);
      expect(effect.averageAfter, 8);
    });

    test('a real mood before always wins', () {
      final after = mood(at(12, 20), 8, interactionId: 'i1');
      final effect = MoodEffect.of(
        [interaction('i1', at(12, 20), after: after)],
        [...middays(days(1, 11), 4), mood(at(12, 18), 6), after],
      );
      expect(effect.averageBefore, 6);
      expect(effect.usualCount, 0);
    });

    test('needs 10 moods, all within the 30 days', () {
      final after = mood(at(12, 20), 8, interactionId: 'i1');
      MoodEffect with9And(MoodEntry extra) => MoodEffect.of(
        [interaction('i1', at(12, 20), after: after)],
        [extra, ...middays(days(1, 9), 5), after],
      );
      LocalMoment november(int day) =>
          LocalMoment.fromLocal(DateTime(2026, 11, day, 20), offset);
      expect(with9And(mood(november(11), 5)).count, 0, reason: '31 days ago');
      expect(with9And(mood(november(12), 5)).count, 1, reason: '30 days ago');
    });

    test('no mood after is still no data point', () {
      final effect = MoodEffect.of([
        interaction('i1', at(12, 20)),
      ], middays(days(1, 11), 5));
      expect(effect.count, 0);
    });
  });

  test('needs 3 interactions; 5 make it more than an early sign', () {
    List<Interaction> some(int n) => [
      for (var d = 1; d <= n; d++) interaction('i$d', at(d, 12)),
    ];
    final moods = [
      for (var d = 1; d <= 5; d++) ...[mood(at(d, 10), 5), mood(at(d, 14), 6)],
    ];
    expect(MoodEffect.of(some(2), moods).isEnough, isFalse);
    expect(MoodEffect.of(some(3), moods).isEnough, isTrue);
    expect(MoodEffect.of(some(3), moods).isConfident, isFalse);
    expect(MoodEffect.of(some(5), moods).isConfident, isTrue);
    expect(MoodEffect.of(const [], moods).count, 0);
  });
}
