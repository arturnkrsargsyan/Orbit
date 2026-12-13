import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  PersonEffect effectOf(List<(Interaction, List<MoodEntry>)> points) =>
      PersonEffect.of(
        'ben',
        [for (final p in points) p.$1],
        [for (final p in points) ...p.$2],
      );

  test('group interactions count fully, and say so', () {
    final effect = effectOf([
      moodTalk(daysAgo(1), {'ben'}, before: 5, after: 6, rating: 6),
      moodTalk(daysAgo(2), {'ben', 'ani'}, before: 5, after: 8, rating: 9),
      moodTalk(daysAgo(3), {'ben', 'ani'}, before: 5, after: 7, rating: 8),
    ]);
    final mood = effect.mood.value!;
    expect(mood.count, 3);
    expect(mood.groupCount, 2);
    // Changes of 1, 3 and 2.
    expect(mood.change, 2);
    expect(effect.mood.strength, InsightStrength.earlySign);
    expect(effect.lift, Lift.lifts);
    expect(effect.rating.value!.groupCount, 2);
    // Not enough of each kind for a split.
    expect(effect.moodSplit, isNull);
    expect(effect.ratingSplit, isNull);
  });

  test('3 one-on-one and 3 in a group: also split', () {
    final effect = effectOf([
      for (var d = 1; d <= 3; d++)
        moodTalk(daysAgo(d), {'ben'}, before: 5, after: 6, rating: 6),
      for (var d = 4; d <= 6; d++)
        moodTalk(daysAgo(d), {'ben', 'ani'}, before: 5, after: 8, rating: 9),
    ]);
    expect(effect.mood.strength, InsightStrength.finding);
    expect(effect.moodSplit!.oneOnOne.change, 1);
    expect(effect.moodSplit!.group.change, 3);
    expect(effect.ratingSplit!.oneOnOne.average, 6);
    expect(effect.ratingSplit!.group.average, 9);
  });

  test('drains, steady, and locked', () {
    List<(Interaction, List<MoodEntry>)> points(int before, int after) => [
      for (var d = 1; d <= 3; d++)
        moodTalk(daysAgo(d), {'ben'}, before: before, after: after),
    ];
    expect(effectOf(points(7, 6)).lift, Lift.drains);
    expect(effectOf(points(6, 6)).lift, Lift.steady);
    expect(effectOf(points(6, 8).take(2).toList()).lift, isNull);
  });
}
