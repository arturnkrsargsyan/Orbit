import 'dart:math' as math;

import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import '../insights/fixtures.dart';
import 'map_fixtures.dart';

void main() {
  /// [count] people with closeness cycling 1–10, ids p000, p001…
  List<Person> crowd(int count, {String prefix = 'p'}) => [
    for (var i = 0; i < count; i++)
      person(
        '$prefix${i.toString().padLeft(3, '0')}',
        closeness: i % Score.max + 1,
      ),
  ];

  double fromYou(MapSpot spot) => math.sqrt(spot.x * spot.x + spot.y * spot.y);

  void expectNoOverlap(MapLayout layout) {
    final spots = layout.spots.values.toList();
    for (var i = 0; i < spots.length; i++) {
      expect(
        fromYou(spots[i]),
        greaterThanOrEqualTo(MapLayout.youRadius + spots[i].radius),
      );
      for (var j = i + 1; j < spots.length; j++) {
        expect(
          spots[i].distanceTo(spots[j]),
          greaterThanOrEqualTo(spots[i].radius + spots[j].radius),
          reason: '${spots[i]} and ${spots[j]} overlap',
        );
      }
    }
  }

  test('an empty map lays out empty', () {
    final layout = MapLayout.of(mapOf(const []));
    expect(layout.spots, isEmpty);
    expect(layout.groups, isEmpty);
  });

  test('the same map always lays out the same way', () {
    final people = crowd(40);
    final links = everyPair(['p000', 'p001', 'p002', 'p003']);
    final a = MapLayout.of(mapOf(people, links));
    final b = MapLayout.of(mapOf(people.reversed.toList(), links));
    for (final id in a.spots.keys) {
      expect(a.spots[id]!.x, b.spots[id]!.x);
      expect(a.spots[id]!.y, b.spots[id]!.y);
    }
  });

  test('200 people with groups: nobody overlaps anyone or you', () {
    final people = crowd(200);
    final links = [
      for (var g = 0; g < 20; g++)
        ...everyPair([
          for (var k = 0; k < 5; k++)
            'p${(g * 5 + k).toString().padLeft(3, '0')}',
        ]),
    ];
    expectNoOverlap(MapLayout.of(mapOf(people, links)));
  });

  test('everyone has room for a name under their dot', () {
    final people = crowd(60);
    final layout = MapLayout.of(
      mapOf(people, [
        for (var g = 0; g < 6; g++)
          ...everyPair([
            for (var k = 0; k < 5; k++)
              'p${(g * 5 + k).toString().padLeft(3, '0')}',
          ]),
      ]),
    );
    // Settling may leave a sliver short; a pixel or two doesn't show.
    const tolerance = 2;
    final spots = layout.spots.values.toList();
    for (var i = 0; i < spots.length; i++) {
      for (var j = i + 1; j < spots.length; j++) {
        final a = spots[i];
        final b = spots[j];
        expect(
          a.distanceTo(b),
          greaterThanOrEqualTo(
            a.radius + b.radius + MapLayout.dotGap - tolerance,
          ),
          reason: '$a and $b leave no room for a name',
        );
      }
    }
  });

  test('dot size follows how often you meet', () {
    final layout = MapLayout.of(
      mapOf(
        [person('ani'), person('ben')],
        const [],
        [
          talk(daysAgo(1), {'ani'}),
        ],
      ),
    );
    expect(layout.spots['ani']!.radius, MapLayout.maxDotRadius);
    expect(layout.spots['ben']!.radius, MapLayout.minDotRadius);
  });

  test('closer people sit nearer you', () {
    final layout = MapLayout.of(
      mapOf([
        person('far', closeness: 1),
        person('mid', closeness: 5),
        person('near', closeness: 10),
      ]),
    );
    final spots = layout.spots;
    expect(fromYou(spots['near']!), lessThan(fromYou(spots['mid']!)));
    expect(fromYou(spots['mid']!), lessThan(fromYou(spots['far']!)));
    // Alone, each sits on its own orbit.
    expect(fromYou(spots['far']!), closeTo(MapLayout.distanceFor(1), 1));
    expect(fromYou(spots['near']!), closeTo(MapLayout.distanceFor(10), 1));
  });

  test('a group sits together, near its average closeness', () {
    final family = ['f1', 'f2', 'f3', 'f4'];
    final layout = MapLayout.of(
      mapOf([
        for (final id in family) person(id, closeness: 8),
        ...crowd(30),
      ], everyPair(family, 'sister')),
    );
    final centre = layout.groups['f1']!;
    expect(fromYou(centre), closeTo(MapLayout.distanceFor(8), 30));
    for (final id in family) {
      expect(layout.spots[id]!.distanceTo(centre), lessThan(100));
    }
  });

  test('a group tilts: closer members sit on the side facing you', () {
    final family = ['f1', 'f2', 'f3', 'f4'];
    final layout = MapLayout.of(
      mapOf([
        person('f1', closeness: 10),
        person('f2', closeness: 7),
        person('f3', closeness: 4),
        person('f4', closeness: 1),
      ], everyPair(family, 'sister')),
    );
    final distances = [for (final id in family) fromYou(layout.spots[id]!)];
    expect(distances, orderedEquals([...distances]..sort()));
    // Still one island, not four loners on their own orbits.
    for (final id in family) {
      expect(layout.spots[id]!.distanceTo(layout.groups['f1']!), lessThan(150));
    }
  });

  test('someone without a group leans toward a related member, outside '
      'the island', () {
    final lll = [
      for (var i = 0; i < 5; i++) member('m$i', ['LLL']),
    ];
    final tom = person('tom');
    final alone = MapLayout.of(mapOf([...lll, tom]));
    final linked = MapLayout.of(
      mapOf([...lll, tom], [link('tom', 'm0', 'partner')]),
    );
    final anna = linked.spots['m0']!;
    expect(
      linked.spots['tom']!.distanceTo(anna),
      lessThan(alone.spots['tom']!.distanceTo(alone.spots['m0']!)),
    );
    // Clear of the island's area, as any loner.
    for (final m in lll) {
      final spot = linked.spots[m.id]!;
      expect(
        linked.spots['tom']!.distanceTo(spot),
        greaterThanOrEqualTo(
          spot.radius +
              linked.spots['tom']!.radius +
              MapLayout.areaPadding +
              MapLayout.groupGap -
              1,
        ),
      );
    }
  });

  test("groups' areas keep clear of each other and of loners", () {
    final people = crowd(120);
    final groups = [
      for (var g = 0; g < 12; g++)
        [
          for (var k = 0; k < 5; k++)
            'p${(g * 5 + k).toString().padLeft(3, '0')}',
        ],
    ];
    final layout = MapLayout.of(
      mapOf(people, [for (final group in groups) ...everyPair(group)]),
    );
    final groupOf = {
      for (var g = 0; g < groups.length; g++)
        for (final id in groups[g]) id: g,
    };
    // Settling may leave a sliver short; a pixel or two doesn't show.
    const tolerance = 2;
    final ids = layout.spots.keys.toList();
    for (var i = 0; i < ids.length; i++) {
      for (var j = i + 1; j < ids.length; j++) {
        final gi = groupOf[ids[i]];
        final gj = groupOf[ids[j]];
        if (gi == gj) continue;
        final a = layout.spots[ids[i]]!;
        final b = layout.spots[ids[j]]!;
        final areas = (gi == null ? 0 : 1) + (gj == null ? 0 : 1);
        expect(
          a.distanceTo(b),
          greaterThanOrEqualTo(
            a.radius +
                b.radius +
                areas * MapLayout.areaPadding +
                MapLayout.groupGap -
                tolerance,
          ),
          reason: '${ids[i]} and ${ids[j]} sit too close',
        );
      }
    }
  });

  test('adding someone barely moves anyone else', () {
    final people = crowd(60);
    final links = [
      ...everyPair(['p000', 'p001', 'p002']),
      ...everyPair(['p010', 'p011', 'p012', 'p013']),
    ];
    final before = MapLayout.of(mapOf(people, links));
    final after = MapLayout.of(
      mapOf([...people, person('new', closeness: 4)], links),
    );
    final moves = [
      for (final id in before.spots.keys)
        before.spots[id]!.distanceTo(after.spots[id]!),
    ]..sort();
    // Most stay put; a few neighbours make room.
    expect(moves[moves.length ~/ 2], lessThan(1));
    expect(
      moves.where((m) => m > MapLayout.minDotRadius),
      hasLength(lessThan(6)),
    );
  });

  test('angles are stable and spread over the circle', () {
    expect(MapLayout.angleOf('ani'), MapLayout.angleOf('ani'));
    final angles = [for (var i = 0; i < 100; i++) MapLayout.angleOf('p$i')];
    expect(angles.every((a) => a >= 0 && a < 2 * math.pi), isTrue);
    // Some in every quarter.
    for (var q = 0; q < 4; q++) {
      expect(angles.where((a) => a ~/ (math.pi / 2) == q), isNotEmpty);
    }
  });
}
