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

  PlanFollowThrough followThrough(List<Plan> plans) =>
      PlanFollowThrough.of(plans, today: today, offset: Duration.zero);

  test('follow-through needs 3 ended plans; open ones don’t count', () {
    final ended = [
      plan({'ani'}, PlanStatus.done),
      plan({'ben'}, PlanStatus.didntHappen),
      plan({'ani'}, PlanStatus.open),
    ];
    expect(followThrough(ended).result.isLocked, isTrue);
    final enough = followThrough([...ended, plan({}, PlanStatus.done)]);
    expect(enough.result.value.toString(), '2 of 3 done');
  });

  test('plans of the last 3 months; all of them when too few ended', () {
    // 90 days with today, 12 December: from 14 September.
    final recent = [
      for (final day in [14, 20, 30])
        plan({}, PlanStatus.done, createdAt: DateTime.utc(2026, 9, day)),
    ];
    final old = plan(
      {},
      PlanStatus.didntHappen,
      createdAt: DateTime.utc(2026, 9, 13),
    );
    final lately = followThrough([...recent, old]);
    expect(lately.range, TrendRange.threeMonths);
    expect(lately.result.value.toString(), '3 of 3 done');

    final all = followThrough([...recent.skip(1), old]);
    expect(all.range, TrendRange.all);
    expect(all.result.value.toString(), '2 of 3 done');
  });
}
