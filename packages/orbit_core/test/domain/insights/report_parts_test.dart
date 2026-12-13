import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  test('tags with 5 uses or more, highest first, against the overall', () {
    final tired = tag('tired', TagKind.mood);
    final calm = tag('calm', TagKind.mood);
    final averages = TagAverages.ofMoods([
      for (var d = 0; d < 5; d++) mood(daysAgo(d), 4, tags: [tired]),
      for (var d = 0; d < 5; d++) mood(daysAgo(d), 8, tags: [calm]),
      mood(today, 6, tags: [tag('rare', TagKind.mood)]),
    ]);
    expect(averages.map((a) => a.tag.label), ['calm', 'tired']);
    expect(averages.last.average, 4);
    expect(averages.last.difference, closeTo(4 - 66 / 11, 0.001));

    final deep = tag('deep talk', TagKind.interaction);
    final ratings = TagAverages.ofInteractions([
      for (var d = 0; d < 5; d++)
        talk(daysAgo(d), {'ben'}, rating: 9, tags: [deep]),
      talk(today, {'ben'}, tags: [deep]),
    ]);
    expect(ratings.single.count, 5, reason: 'unrated ones are left out');
  });

  test('follow-through needs 3 ended plans, overall and per person', () {
    final result = PlanFollowThrough.of([
      plan({'ani'}, PlanStatus.done),
      plan({'ani', 'ben'}, PlanStatus.done),
      plan({'ben'}, PlanStatus.didntHappen),
      plan({'ben'}, PlanStatus.didntHappen),
      plan({'ani'}, PlanStatus.open),
    ]);
    expect(result.overall.value.toString(), '2 of 4 done');
    expect(result.perPerson['ben']!.value!.rate, closeTo(1 / 3, 0.001));
    expect(result.perPerson['ani']!.isLocked, isTrue);
  });
}
