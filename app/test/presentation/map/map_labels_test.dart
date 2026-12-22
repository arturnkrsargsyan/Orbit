import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/presentation/map/widgets/map_labels.dart';
import 'package:orbit/presentation/people/utils/relation_labels.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  String label(String? name, int count) => MapLabels.group(
    MapGroup(
      id: 'a',
      name: name,
      personIds: [for (var i = 0; i < count; i++) 'p$i'],
    ),
  );

  test('group names are plural, capitalised, with the count', () {
    expect(label('colleague', 9), 'Colleagues · 9');
    expect(label('boss', 2), 'Bosses · 2');
    expect(label('family', 4), 'Families · 4');
    expect(label('Best friend', 3), 'Best friends · 3');
    expect(label('day', 2), 'Days · 2');
  });

  test('a group without a name counts its people', () {
    expect(label(null, 5), '5 people');
  });

  group('group tags (D048)', () {
    const lll = Tag(id: 'lll', kind: TagKind.group, label: 'LLL');
    const work = Tag(id: 'work', kind: TagKind.group, label: 'work');
    const island = MapGroup(
      id: 'lll',
      name: 'LLL',
      personIds: ['a', 'b'],
      tag: lll,
    );
    Person inGroups(List<Tag> groups) => Person(
      id: 'a',
      name: 'Ani',
      closeness: Score(5),
      createdAt: DateTime.utc(2026),
      tags: groups,
    );

    test('an island of a group keeps its name as written', () {
      expect(MapLabels.group(island), 'LLL · 2');
    });

    test('the card names the other groups', () {
      expect(
        MapLabels.alsoIn(inGroups(const [lll, work]), island),
        'Also in work',
      );
      expect(MapLabels.alsoIn(inGroups(const [lll]), island), isNull);
      expect(MapLabels.alsoIn(inGroups(const []), null), isNull);
    });
  });

  test('the card says closeness and when you last met', () {
    MapPerson met(LocalDate? lastSeen) => MapPerson(
      person: Person(
        id: 'ani',
        name: 'Ani',
        closeness: Score(7),
        createdAt: DateTime.utc(2026),
      ),
      recentCount: 0,
      size: 0,
      lift: null,
      lastSeen: lastSeen,
      recency: MapRecency.faded,
    );
    final today = LocalDate(2026, 12, 14);
    expect(MapLabels.closeness(met(null)), 'Closeness 7');
    expect(
      MapLabels.lastSeen(met(LocalDate(2026, 12, 11)), today),
      'Seen 3 days ago',
    );
    expect(MapLabels.lastSeen(met(today), today), 'Seen today');
    expect(MapLabels.lastSeen(met(null), today), 'Not met yet');
  });

  test('lift and connections in words', () {
    expect(MapLabels.lift(Lift.lifts), 'Usually lifts you');
    expect(MapLabels.lift(null), 'Not enough data yet');
    expect(MapLabels.connections(0), 'No connections');
    expect(MapLabels.connections(1), '1 connection');
    expect(MapLabels.connections(4), '4 connections');
  });

  test('filter words', () {
    expect(MapLabels.filterButton(null, 200), 'Show everyone');
    expect(MapLabels.filterButton(12, 200), 'Show 12 of 200');
    expect(MapLabels.filtered(12, 200), '12 of 200 stand out');
  });

  test('a connection reads both ways when its label does (D050)', () {
    expect(
      RelationLabels.sentence('Sona', 'Narek', 'friend', mutual: true),
      'Sona and Narek are friends',
    );
    expect(
      RelationLabels.sentence('Sona', 'Narek', 'teacher'),
      'Sona is Narek’s teacher',
    );
  });
}
