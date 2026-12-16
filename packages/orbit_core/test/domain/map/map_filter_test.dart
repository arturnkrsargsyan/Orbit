import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import '../insights/fixtures.dart';
import 'map_fixtures.dart';

void main() {
  final friend = tag('friend', TagKind.role);
  final colleague = tag('colleague', TagKind.role);
  final kind = tag('kind', TagKind.trait);

  Person tagged(String id, List<Tag> tags, {int closeness = 5}) =>
      person(id, closeness: closeness).copyWith(tags: tags);

  final map = mapOf(
    [
      tagged('ani', [friend, kind], closeness: 9),
      tagged('ben', [colleague], closeness: 6),
      tagged('cat', [friend], closeness: 3),
      tagged('dan', const [], closeness: 2),
    ],
    const [],
    [
      talk(daysAgo(3), {'ani'}),
      talk(daysAgo(50), {'ben'}),
      talk(daysAgo(200), {'cat'}),
    ],
  );

  Set<String>? matching(MapFilter filter) => filter.matchingIn(map);

  test('no filter: everyone stands out', () {
    expect(const MapFilter().isEmpty, isTrue);
    expect(matching(const MapFilter()), isNull);
  });

  test('tags of one kind widen; of different kinds narrow', () {
    expect(matching(MapFilter(tags: {friend, colleague})), {
      'ani',
      'ben',
      'cat',
    });
    expect(matching(MapFilter(tags: {friend, kind})), {'ani'});
  });

  test('closeness range', () {
    expect(matching(const MapFilter(minCloseness: 3, maxCloseness: 6)), {
      'ben',
      'cat',
    });
  });

  test('recently seen follows the fading steps; never met is long ago', () {
    expect(matching(const MapFilter(seen: MapSeenFilter.lastMonth)), {'ani'});
    expect(matching(const MapFilter(seen: MapSeenFilter.notInAMonth)), {
      'ben',
      'cat',
      'dan',
    });
    expect(matching(const MapFilter(seen: MapSeenFilter.notInThreeMonths)), {
      'cat',
      'dan',
    });
  });

  test('filters combine, and count for the badge', () {
    final filter = MapFilter(
      tags: {friend},
      maxCloseness: 8,
      seen: MapSeenFilter.notInAMonth,
    );
    expect(filter.activeCount, 3);
    expect(matching(filter), {'cat'});
  });
}
