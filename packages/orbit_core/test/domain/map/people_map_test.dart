import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import '../insights/fixtures.dart';
import 'map_fixtures.dart';

void main() {
  test('archived people and their relations are left out', () {
    final map = mapOf(
      [person('ani'), person('ben'), person('old', archived: true)],
      [link('ani', 'ben'), link('ani', 'old')],
    );
    expect(map.people.map((p) => p.id), ['ani', 'ben']);
    expect(map.links, hasLength(1));
    expect(map.linksOf('ani').single.toPersonId, 'ben');
  });

  test('size counts the last 90 days against the busiest person', () {
    final map = mapOf(
      [person('ani'), person('ben'), person('cat')],
      const [],
      [
        for (var d = 0; d < 4; d++) talk(daysAgo(d), {'ani'}),
        talk(daysAgo(1), {'ben', 'ani'}),
        talk(daysAgo(89), {'ben'}),
        // Outside the window: doesn't count.
        talk(daysAgo(90), {'ben'}),
      ],
    );
    final dots = {for (final p in map.people) p.id: p};
    expect(dots['ani']!.recentCount, 5);
    expect(dots['ani']!.size, 1);
    expect(dots['ben']!.recentCount, 2);
    expect(dots['ben']!.size, closeTo(0.4, 1e-9));
    expect(dots['cat']!.size, 0);
  });

  test('nobody met: every size is 0', () {
    final map = mapOf([person('ani'), person('ben')]);
    expect(map.people.map((p) => p.size), [0, 0]);
  });

  test('recency follows the last meeting', () {
    final map = mapOf(
      [person('ani'), person('ben'), person('cat'), person('dan')],
      const [],
      [
        talk(daysAgo(40), {'ani'}),
        talk(daysAgo(30), {'ani'}),
        talk(daysAgo(31), {'ben'}),
        talk(daysAgo(91), {'cat'}),
      ],
    );
    final dots = {for (final p in map.people) p.id: p};
    expect(dots['ani']!.lastSeen, daysAgo(30));
    expect(dots['ani']!.recency, MapRecency.recent);
    expect(dots['ben']!.recency, MapRecency.fading);
    expect(dots['cat']!.recency, MapRecency.faded);
    expect(dots['dan']!.lastSeen, isNull);
    expect(dots['dan']!.recency, MapRecency.faded);
  });

  test('lift uses the Insights rule', () {
    final points = [
      for (var d = 1; d <= 3; d++)
        moodTalk(daysAgo(d), {'ani'}, before: 5, after: 7),
    ];
    final map = mapOf(
      [person('ani'), person('ben')],
      const [],
      [
        for (final p in points) p.$1,
        talk(daysAgo(1), {'ben'}),
      ],
      [for (final p in points) ...p.$2],
    );
    final dots = {for (final p in map.people) p.id: p};
    expect(dots['ani']!.lift, Lift.lifts);
    // One meeting and no moods: not enough to tell.
    expect(dots['ben']!.lift, isNull);
  });

  test('initials', () {
    expect(MapPerson.initialsOf('Anna Hart'), 'AH');
    expect(MapPerson.initialsOf('anna'), 'A');
    expect(MapPerson.initialsOf('  anna de la  Cruz '), 'AC');
    expect(MapPerson.initialsOf('Ани Сар'), 'АС');
    expect(MapPerson.initialsOf('   '), '?');
  });
}
