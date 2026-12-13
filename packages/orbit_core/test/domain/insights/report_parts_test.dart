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
    final funnel = result.funnel;
    expect(
      (funnel.made, funnel.ended, funnel.done, funnel.logged),
      (5, 4, 2, 0),
    );
  });

  test('plans in a range are those made in it', () {
    final plans = [
      plan({'ani'}, PlanStatus.done, createdAt: DateTime.utc(2026, 12, 1)),
      plan({'ani'}, PlanStatus.done, createdAt: DateTime.utc(2026, 10, 1)),
      plan({'ani'}, PlanStatus.open, createdAt: DateTime.utc(2025, 6, 1)),
    ];
    int made(TrendRange range) => PlanFollowThrough.within(
      plans,
      range,
      today: today,
      offset: Duration.zero,
    ).funnel.made;
    expect(PlanFollowThrough.ranges.map(made), [1, 2, 2, 3]);
  });

  test('the circle narrows to who you saw lately; groups count for all', () {
    final circle = CircleFunnel.of(
      [person('ani'), person('ben'), person('cleo'), person('dan')],
      [
        talk(daysAgo(2), {'ani', 'ben'}),
        talk(daysAgo(20), {'cleo'}),
        talk(daysAgo(60), {'dan', 'gone'}),
      ],
      today: today,
    );
    expect(
      (circle.people, circle.seen90, circle.seen30, circle.seen7),
      (4, 4, 3, 2),
    );
  });
}
