import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'map_fixtures.dart';

void main() {
  List<List<String>> groupsOf(List<String> ids, List<Relation> links) => [
    for (final group in MapGroup.findAll(ids, links)) group.personIds,
  ];

  test('related people form a group; others are in none', () {
    expect(groupsOf(['a', 'b', 'c', 'd'], [link('b', 'a'), link('c', 'b')]), [
      ['a', 'b', 'c'],
    ]);
  });

  test('a pair and a short chain stay one group', () {
    // a-b-c-d: the middle link joins two parts of two.
    expect(
      groupsOf(
        ['a', 'b', 'c', 'd'],
        [link('a', 'b'), link('b', 'c'), link('c', 'd')],
      ),
      [
        ['a', 'b', 'c', 'd'],
      ],
    );
  });

  test('a lone relation between two groups of three keeps them apart', () {
    final family = ['f1', 'f2', 'f3'];
    final work = ['w1', 'w2', 'w3', 'w4'];
    final groups = groupsOf(
      [...family, ...work],
      [
        ...everyPair(family, 'sister'),
        ...everyPair(work, 'colleague'),
        link('f3', 'w1', 'cousin'),
      ],
    );
    expect(groups, [family, work]);
  });

  test('two relations between them join the groups', () {
    final family = ['f1', 'f2', 'f3'];
    final work = ['w1', 'w2', 'w3'];
    final groups = groupsOf(
      [...family, ...work],
      [
        ...everyPair(family),
        ...everyPair(work),
        link('f3', 'w1'),
        link('f2', 'w2'),
      ],
    );
    expect(groups, [
      [...family, ...work],
    ]);
  });

  test('relations to people not on the map are ignored', () {
    expect(groupsOf(['a'], [link('a', 'gone'), link('a', 'a')]), isEmpty);
  });

  test('the same relations in any order give the same groups', () {
    final links = [
      ...everyPair(['a', 'b', 'c']),
      ...everyPair(['d', 'e', 'f']),
      link('c', 'd'),
    ];
    final ids = ['a', 'b', 'c', 'd', 'e', 'f'];
    expect(
      groupsOf(ids.reversed.toList(), links.reversed.toList()),
      groupsOf(ids, links),
    );
  });

  group('name', () {
    test('is the most common label inside the group', () {
      final group = MapGroup.findAll(
        ['a', 'b', 'c'],
        [
          link('a', 'b', 'colleague'),
          link('b', 'c', 'colleague'),
          link('a', 'c', 'Friend'),
        ],
      ).single;
      expect(group.id, 'a');
      expect(group.name, 'colleague');
    });

    test('ties go to the first alphabetically', () {
      final group = MapGroup.findAll(
        ['a', 'b', 'c'],
        [link('a', 'b', 'neighbour'), link('b', 'c', 'cousin')],
      ).single;
      expect(group.name, 'cousin');
    });

    test('a cut relation does not count', () {
      final groups = MapGroup.findAll(
        ['f1', 'f2', 'f3', 'w1', 'w2', 'w3'],
        [
          ...everyPair(['f1', 'f2', 'f3'], 'sister'),
          ...everyPair(['w1', 'w2', 'w3'], 'colleague'),
          link('f1', 'w1', 'boss'),
        ],
      );
      expect(groups.map((g) => g.name), ['sister', 'colleague']);
    });
  });
}
