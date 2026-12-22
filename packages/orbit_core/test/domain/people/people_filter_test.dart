import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import '../insights/fixtures.dart';

void main() {
  final friend = tag('friend', TagKind.role);
  final colleague = tag('colleague', TagKind.role);
  final kind = tag('kind', TagKind.trait);

  final people = [
    person(
      'ani',
      closeness: 9,
    ).copyWith(tags: [friend, kind], desiredCloseness: Score(9)),
    person(
      'ben',
      closeness: 6,
    ).copyWith(tags: [colleague], desiredCloseness: Score(8)),
    person(
      'cat',
      closeness: 3,
    ).copyWith(tags: [friend], desiredCloseness: Score(1)),
    person('dan', closeness: 2),
    person('eva', closeness: 5).copyWith(archivedAt: DateTime.utc(2026)),
  ];
  // Dan was never met.
  final lastSeen = {
    'ani': today.addDays(-3),
    'ben': today.addDays(-50),
    'cat': today.addDays(-200),
    'eva': today,
  };

  Set<String> matching(PeopleFilter filter) => {
    for (final person in people)
      if (filter.matches(person, lastSeen: lastSeen[person.id], today: today))
        person.id,
  };

  test('no filter: everyone not archived', () {
    expect(const PeopleFilter().isEmpty, isTrue);
    expect(matching(const PeopleFilter()), {'ani', 'ben', 'cat', 'dan'});
  });

  test('tags of one kind widen; of different kinds narrow', () {
    expect(matching(PeopleFilter(tags: {friend, colleague})), {
      'ani',
      'ben',
      'cat',
    });
    expect(matching(PeopleFilter(tags: {friend, kind})), {'ani'});
  });

  test('closeness range', () {
    expect(matching(const PeopleFilter(minCloseness: 3, maxCloseness: 6)), {
      'ben',
      'cat',
    });
  });

  test('desired closeness; without one nobody matches', () {
    Set<String> gap(DesiredGapFilter gap) =>
        matching(PeopleFilter(desiredGap: gap));
    expect(gap(DesiredGapFilter.closer), {'ben'});
    expect(gap(DesiredGapFilter.distance), {'cat'});
    expect(gap(DesiredGapFilter.content), {'ani'});
  });

  test('last seen follows the fading steps; never met is long ago', () {
    Set<String> seen(LastSeenFilter seen) =>
        matching(PeopleFilter(lastSeen: seen));
    expect(seen(LastSeenFilter.lastMonth), {'ani'});
    expect(seen(LastSeenFilter.notInAMonth), {'ben', 'cat', 'dan'});
    expect(seen(LastSeenFilter.notInThreeMonths), {'cat', 'dan'});
    expect(seen(LastSeenFilter.never), {'dan'});
  });

  test('archived people come alone, and the map leaves that part out', () {
    const archived = PeopleFilter(minCloseness: 2, showArchived: true);
    expect(matching(archived), {'eva'});
    expect(archived.activeCount, 2);
    expect(archived.onMap, const PeopleFilter(minCloseness: 2));
  });

  test('filters combine, and count for the badge', () {
    final filter = PeopleFilter(
      tags: {friend},
      maxCloseness: 8,
      lastSeen: LastSeenFilter.notInAMonth,
    );
    expect(filter.activeCount, 3);
    expect(matching(filter), {'cat'});
  });
}
