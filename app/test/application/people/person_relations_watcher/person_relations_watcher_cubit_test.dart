import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/people/person_relations_watcher/person_relations_watcher_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  test('both sides count; sorted by the other name; unknown people left '
      'out', () async {
    final tags = FakeTagRepository();
    Person person(String id) => Person(
      id: id,
      name: id,
      closeness: Score(5),
      createdAt: DateTime.utc(2026),
    );
    final people = FakePersonRepository(
      tags: tags,
      people: [person('Ani'), person('Ben'), person('Cleo')],
    );
    final relations = FakeRelationRepository(tags: tags);
    final sister = (await tags.findOrCreate(
      TagKind.relation,
      'sister',
    )).getOrElse((f) => throw StateError('$f'));
    for (final (from, to) in [
      ('Cleo', 'Ani'),
      ('Ani', 'Ben'),
      ('Ani', 'Gone'),
    ]) {
      await relations.create(
        RelationInput(
          fromPersonId: from,
          toPersonId: to,
          labelTagId: sister.id,
        ),
      );
    }
    final cubit = PersonRelationsWatcherCubit(relations, people)..start('Ani');
    addTearDown(cubit.close);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.status, PersonRelationsStatus.success);
    expect(cubit.state.relations, hasLength(3));
    expect(
      [
        for (final r in cubit.state.visibleFor('Ani'))
          (r.fromPersonId, r.toPersonId),
      ],
      [('Ani', 'Ben'), ('Cleo', 'Ani')],
    );
  });
}
