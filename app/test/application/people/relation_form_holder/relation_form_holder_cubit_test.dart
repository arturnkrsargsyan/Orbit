import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/people/relation_form_holder/relation_form_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  late FakePersonRepository people;
  late RelationFormHolderCubit cubit;

  setUp(() {
    people = FakePersonRepository();
    cubit = RelationFormHolderCubit(people);
  });

  tearDown(() => cubit.close());

  test('the profile’s person starts as the subject; swap turns it round', () {
    cubit
      ..startNew('ani')
      ..pickOther('ben')
      ..setLabel(' boss ');
    expect(cubit.state.fromPersonId, 'ani');
    expect(cubit.state.toPersonId, 'ben');
    expect(cubit.state.canSave, isTrue);

    cubit.swap();
    expect(cubit.state.fromPersonId, 'ben');
    expect(cubit.state.toPersonId, 'ani');
  });

  test('needs someone else and a label', () {
    cubit.startNew('ani');
    expect(cubit.state.canSave, isFalse);
    cubit.pickOther('ani');
    cubit.setLabel('friend');
    expect(cubit.state.canSave, isFalse, reason: 'not with themselves');
    cubit
      ..pickOther('ben')
      ..setLabel('   ');
    expect(cubit.state.canSave, isFalse);
  });

  test('editing from the other side keeps the sentence the same', () {
    cubit.startEdit(
      const Relation(
        id: 'r1',
        fromPersonId: 'cleo',
        toPersonId: 'ani',
        label: Tag(id: 't', kind: TagKind.relation, label: 'teacher'),
        note: 'Piano',
      ),
      personId: 'ani',
    );
    expect(cubit.state.isEditing, isTrue);
    expect(cubit.state.personIsSubject, isFalse);
    expect(cubit.state.fromPersonId, 'cleo');
    expect(cubit.state.toPersonId, 'ani');
    expect(cubit.state.label, 'teacher');
    expect(cubit.state.note, 'Piano');
  });

  test('someone new is added and becomes the other side', () async {
    cubit.startNew('ani');
    expect(await cubit.addPerson('Maya'), isTrue);
    expect(cubit.state.otherId, people.people.single.id);
    expect(people.people.single.closeness, Score(5));
  });
}
