import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'harness.dart';

void main() {
  late Harness h;

  setUp(() => h = Harness());
  tearDown(() => h.close());

  test('creates a person with every field', () async {
    final friend = await h.tag(TagKind.role, 'friend');
    final love = await h.tag(TagKind.feeling, 'love');
    final created = (await h.people.create(
      PersonInput(
        name: '  Anna ',
        closeness: Score(4),
        desiredCloseness: Score(9),
        howWeMet: 'University',
        notes: '   ',
        contactGoalDays: 14,
        birthday: PartialDate(day: 14, month: 3),
        metDate: PartialDate(year: 2019),
        tagIds: {friend.id, love.id},
      ),
    )).orThrow();

    expect(created.name, 'Anna');
    expect(created.closeness, Score(4));
    expect(created.desiredCloseness, Score(9));
    expect(created.notes, isNull, reason: 'blank text is stored as null');
    expect(created.birthday, PartialDate(day: 14, month: 3));
    expect(created.metDate.year, 2019);
    expect(created.createdAt, h.clock.nowUtc());
    expect(created.tagsOf(TagKind.feeling).single.label, 'love');
    expect(created.tags, hasLength(2));
  });

  test('rejects a blank name, a month-only birthday and a mood tag', () async {
    final tired = await h.tag(TagKind.mood, 'tired');
    final cases = [
      PersonInput(name: ' ', closeness: Score(5)),
      PersonInput(
        name: 'Anna',
        closeness: Score(5),
        birthday: PartialDate(month: 3),
      ),
      PersonInput(name: 'Anna', closeness: Score(5), tagIds: {tired.id}),
      PersonInput(name: 'Anna', closeness: Score(5), contactGoalDays: 0),
    ];
    for (final input in cases) {
      expect(
        (await h.people.create(input)).failure(),
        isA<ValidationFailure>(),
      );
    }
    expect(await h.people.watchAll().firstValue(), isEmpty);
  });

  test('update replaces tags; a re-added tag reuses its link row', () async {
    final friend = await h.tag(TagKind.role, 'friend');
    final colleague = await h.tag(TagKind.role, 'colleague');
    final anna = await h.person('Anna', tagIds: {friend.id});
    PersonInput edit(Set<String> tagIds) =>
        PersonInput(name: 'Anna', closeness: Score(6), tagIds: tagIds);

    var updated = (await h.people.update(
      anna.id,
      edit({colleague.id}),
    )).orThrow();
    expect(updated.tags.map((t) => t.label), ['colleague']);
    expect(updated.closeness, Score(6));

    updated = (await h.people.update(anna.id, edit({friend.id}))).orThrow();
    expect(updated.tags.map((t) => t.label), ['friend']);
    final linkRows = await h.db.select(h.db.personTags).get();
    expect(linkRows, hasLength(2), reason: 'rows are revived, not duplicated');
  });

  test('archived people leave the list but stay loadable', () async {
    final anna = await h.person('Anna');
    await h.person('ben');

    (await h.people.archive(anna.id)).orThrow();

    expect((await h.people.watchAll().firstValue()).map((p) => p.name), [
      'ben',
    ]);
    final all = await h.people.watchAll(includeArchived: true).firstValue();
    expect(all.map((p) => p.name), [
      'Anna',
      'ben',
    ], reason: 'sorted ignoring case');
    expect((await h.people.watch(anna.id).firstValue()).isArchived, isTrue);

    (await h.people.restore(anna.id)).orThrow();
    expect(await h.people.watchAll().firstValue(), hasLength(2));
  });

  test('watch emits again after a change', () async {
    final anna = await h.person('Anna');
    final names = h.people
        .watch(anna.id)
        .map((r) => r.orThrow().name)
        .take(2)
        .toList();
    await Future<void>.delayed(Duration.zero);
    (await h.people.update(
      anna.id,
      PersonInput(name: 'Anna K.', closeness: Score(5)),
    )).orThrow();
    expect(await names, ['Anna', 'Anna K.']);
  });

  test('unknown IDs give NotFoundFailure', () async {
    expect((await h.people.archive('nope')).failure(), isA<NotFoundFailure>());
    expect(
      (await h.people.watch('nope').first).failure(),
      isA<NotFoundFailure>(),
    );
  });
}
