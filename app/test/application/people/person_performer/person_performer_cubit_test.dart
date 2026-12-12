import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit/application/people/person_performer/person_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  late FakePersonRepository people;
  final form = PersonFormHolderState(name: 'Anna', closeness: Score(7));

  setUp(() => people = FakePersonRepository());

  blocTest<PersonPerformerCubit, PersonPerformerState>(
    'save creates a person',
    build: () => PersonPerformerCubit(people),
    act: (cubit) => cubit.save(form),
    expect: () => [
      const PersonPerformerState.inProgress(),
      isA<PersonPerformerState>().having(
        (s) => s.whenOrNull(saved: (p) => p.name),
        'saved name',
        'Anna',
      ),
    ],
  );

  blocTest<PersonPerformerCubit, PersonPerformerState>(
    'save updates when editing',
    setUp: () => people.create(PersonInput(name: 'Ann', closeness: Score(3))),
    build: () => PersonPerformerCubit(people),
    act: (cubit) => cubit.save(form.copyWith(editingId: 'person-1')),
    skip: 1,
    expect: () => [isA<PersonPerformerState>()],
    verify: (_) => expect(people.people.single.name, 'Anna'),
  );

  blocTest<PersonPerformerCubit, PersonPerformerState>(
    'nothing happens without a name',
    build: () => PersonPerformerCubit(people),
    act: (cubit) => cubit.save(form.copyWith(name: '  ')),
    expect: () => <PersonPerformerState>[],
  );

  blocTest<PersonPerformerCubit, PersonPerformerState>(
    'a failed save explains itself',
    setUp: () => people.failNextWrite = const UnexpectedFailure('disk'),
    build: () => PersonPerformerCubit(people),
    act: (cubit) => cubit.save(form),
    expect: () => [
      const PersonPerformerState.inProgress(),
      const PersonPerformerState.failure(
        message: 'Couldn’t save. Please try again.',
      ),
    ],
  );

  blocTest<PersonPerformerCubit, PersonPerformerState>(
    'archive and restore',
    setUp: () => people.create(PersonInput(name: 'Ann', closeness: Score(3))),
    build: () => PersonPerformerCubit(people),
    act: (cubit) async {
      await cubit.archive('person-1');
      expect(people.people.single.isArchived, isTrue);
      await cubit.restore('person-1');
    },
    expect: () => [
      const PersonPerformerState.inProgress(),
      const PersonPerformerState.archived(),
      const PersonPerformerState.inProgress(),
      const PersonPerformerState.restored(),
    ],
    verify: (_) => expect(people.people.single.isArchived, isFalse),
  );
}
