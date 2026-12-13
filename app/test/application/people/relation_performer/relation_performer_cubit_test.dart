import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/people/relation_form_holder/relation_form_holder_cubit.dart';
import 'package:orbit/application/people/relation_performer/relation_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  late FakeTagRepository tags;
  late FakeRelationRepository relations;
  const form = RelationFormHolderState(
    personId: 'ani',
    otherId: 'ben',
    label: 'Sister',
    note: '  twins ',
  );

  setUp(() {
    tags = FakeTagRepository();
    relations = FakeRelationRepository(tags: tags);
  });

  blocTest<RelationPerformerCubit, RelationPerformerState>(
    'save finds or creates the label and creates the connection',
    build: () => RelationPerformerCubit(relations, tags),
    act: (cubit) => cubit.save(form),
    skip: 1,
    expect: () => [isA<RelationPerformerState>()],
    verify: (_) {
      final saved = relations.relations.single;
      expect(saved.fromPersonId, 'ani');
      expect(saved.label.kind, TagKind.relation);
      expect(saved.note, 'twins');
      expect(tags.tags.single.kind, TagKind.relation);
    },
  );

  blocTest<RelationPerformerCubit, RelationPerformerState>(
    'save updates when editing, then delete removes it',
    setUp: () async {
      final tag = (await tags.findOrCreate(
        TagKind.relation,
        'friend',
      )).getOrElse((f) => throw StateError('$f'));
      await relations.create(
        RelationInput(
          fromPersonId: 'ani',
          toPersonId: 'ben',
          labelTagId: tag.id,
        ),
      );
    },
    build: () => RelationPerformerCubit(relations, tags),
    act: (cubit) async {
      await cubit.save(
        form.copyWith(editingId: 'relation-1', personIsSubject: false),
      );
      expect(relations.relations.single.fromPersonId, 'ben');
      await cubit.delete('relation-1');
    },
    skip: 3,
    expect: () => [const RelationPerformerState.deleted()],
    verify: (_) => expect(relations.relations, isEmpty),
  );

  blocTest<RelationPerformerCubit, RelationPerformerState>(
    'nothing happens without a label',
    build: () => RelationPerformerCubit(relations, tags),
    act: (cubit) => cubit.save(form.copyWith(label: '')),
    expect: () => <RelationPerformerState>[],
  );

  blocTest<RelationPerformerCubit, RelationPerformerState>(
    'a failed save explains itself',
    setUp: () => relations.failNextWrite = const UnexpectedFailure('disk'),
    build: () => RelationPerformerCubit(relations, tags),
    act: (cubit) => cubit.save(form),
    expect: () => [
      const RelationPerformerState.inProgress(),
      const RelationPerformerState.failure(
        message: 'Couldn’t save. Please try again.',
      ),
    ],
  );
}
