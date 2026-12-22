import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'harness.dart';

void main() {
  late Harness h;
  late Person anna;
  late Person ben;
  late Person cleo;
  late Tag teacher;

  setUp(() async {
    h = Harness();
    anna = await h.person('Anna');
    ben = await h.person('Ben');
    cleo = await h.person('Cleo');
    teacher = await h.tag(TagKind.relation, 'teacher');
  });
  tearDown(() => h.close());

  RelationInput relation(Person from, Person to, {String? labelTagId}) =>
      RelationInput(
        fromPersonId: from.id,
        toPersonId: to.id,
        labelTagId: labelTagId ?? teacher.id,
      );

  test('"Anna is Ben’s teacher" shows on both profiles', () async {
    final saved = (await h.relations.create(relation(anna, ben))).orThrow();
    expect(saved.label.label, 'teacher');

    expect(await h.relations.watchForPerson(anna.id).firstValue(), [saved]);
    expect(await h.relations.watchForPerson(ben.id).firstValue(), [saved]);
    expect(await h.relations.watchForPerson(cleo.id).firstValue(), isEmpty);
  });

  test('rejects the same person twice and non-relation labels', () async {
    final friend = await h.tag(TagKind.role, 'friend');
    expect(
      (await h.relations.create(relation(anna, anna))).failure(),
      isA<ValidationFailure>(),
    );
    expect(
      (await h.relations.create(relation(anna, ben, labelTagId: friend.id)))
          .failure(),
      isA<ValidationFailure>(),
    );
  });

  test('update and delete', () async {
    final saved = (await h.relations.create(relation(anna, ben))).orThrow();
    final updated = (await h.relations.update(
      saved.id,
      relation(anna, cleo).copyWith(note: 'piano'),
    )).orThrow();
    expect(updated.toPersonId, cleo.id);
    expect(updated.note, 'piano');

    (await h.relations.delete(saved.id)).orThrow();
    expect(await h.relations.watchAll().firstValue(), isEmpty);
  });

  test('connections with an archived person can still be saved', () async {
    (await h.people.archive(cleo.id)).orThrow();
    final saved = (await h.relations.create(relation(cleo, anna))).orThrow();
    final edited = (await h.relations.update(
      saved.id,
      relation(anna, cleo),
    )).orThrow();
    expect(edited.fromPersonId, anna.id);
  });

  group('both ways (D050)', () {
    test('the same sentence twice is refused', () async {
      final sona = await h.person('Sona');
      final narek = await h.person('Narek');
      final boss = await h.tag(TagKind.relation, 'boss');
      final input = RelationInput(
        fromPersonId: sona.id,
        toPersonId: narek.id,
        labelTagId: boss.id,
      );
      (await h.relations.create(input)).orThrow();
      expect(
        (await h.relations.create(input)).failure(),
        isA<DuplicateRelationFailure>(),
      );
    });

    test('the reverse of a one-way label is a new sentence', () async {
      final sona = await h.person('Sona');
      final narek = await h.person('Narek');
      final teacher = await h.tag(TagKind.relation, 'teacher');
      (await h.relations.create(
        RelationInput(
          fromPersonId: sona.id,
          toPersonId: narek.id,
          labelTagId: teacher.id,
        ),
      )).orThrow();
      (await h.relations.create(
        RelationInput(
          fromPersonId: narek.id,
          toPersonId: sona.id,
          labelTagId: teacher.id,
        ),
      )).orThrow();
    });

    test(
      'the reverse of a both-ways label is refused; the label says so',
      () async {
        final sona = await h.person('Sona');
        final narek = await h.person('Narek');
        final friend = await h.tag(TagKind.relation, 'friend');
        (await h.tags.setMutual(friend.id, mutual: true)).orThrow();
        final made = (await h.relations.create(
          RelationInput(
            fromPersonId: sona.id,
            toPersonId: narek.id,
            labelTagId: friend.id,
          ),
        )).orThrow();
        expect(made.label.mutual, isTrue);
        expect(
          (await h.relations.create(
            RelationInput(
              fromPersonId: narek.id,
              toPersonId: sona.id,
              labelTagId: friend.id,
            ),
          )).failure(),
          isA<DuplicateRelationFailure>(),
        );
        // Saving it again unchanged isn't a double of itself.
        (await h.relations.update(
          made.id,
          RelationInput(
            fromPersonId: sona.id,
            toPersonId: narek.id,
            labelTagId: friend.id,
            note: 'since school',
          ),
        )).orThrow();
      },
    );

    test('only connection labels go both ways', () async {
      final role = await h.tag(TagKind.role, 'friend');
      expect(
        (await h.tags.setMutual(role.id, mutual: true)).failure(),
        isA<ValidationFailure>(),
      );
    });
  });
}
