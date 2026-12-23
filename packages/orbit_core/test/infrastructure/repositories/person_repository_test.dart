import 'dart:typed_data';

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

  test('rejects a blank name and a mood tag', () async {
    final tired = await h.tag(TagKind.mood, 'tired');
    final cases = [
      PersonInput(name: ' ', closeness: Score(5)),
      PersonInput(name: 'Anna', closeness: Score(5), tagIds: {tired.id}),
    ];
    for (final input in cases) {
      expect(
        (await h.people.create(input)).failure(),
        isA<ValidationFailure>(),
      );
    }
    expect(await h.people.watchAll().firstValue(), isEmpty);
  });

  test('keeps whatever is known of a birthday', () async {
    final known = [
      PartialDate(month: 3),
      PartialDate(year: 1990),
      PartialDate(month: 3, year: 1990),
    ];
    for (final birthday in known) {
      final person = (await h.people.create(
        PersonInput(name: 'Anna', closeness: Score(5), birthday: birthday),
      )).orThrow();
      expect(person.birthday, birthday);
    }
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

  group('photo', () {
    final first = Uint8List.fromList([1, 2, 3]);
    final second = Uint8List.fromList([4, 5, 6]);
    PersonInput anna(PhotoEdit photo) =>
        PersonInput(name: 'Anna', closeness: Score(5), photo: photo);
    Future<Map<String, String>> versions() =>
        h.people.watchPhotoVersions().firstValue();

    test('set, kept by other edits, replaced, removed, set again', () async {
      final id = (await h.people.create(anna(PhotoSet(first)))).orThrow().id;
      final version = (await versions())[id];
      expect(version, isNotNull);
      expect((await h.people.loadPhoto(id)).orThrow(), first);

      (await h.people.update(id, anna(const PhotoUnchanged()))).orThrow();
      expect((await versions())[id], version, reason: 'nothing to reload');

      (await h.people.update(id, anna(PhotoSet(second)))).orThrow();
      expect((await versions())[id], isNot(version));
      expect((await h.people.loadPhoto(id)).orThrow(), second);

      (await h.people.update(id, anna(const PhotoRemoved()))).orThrow();
      expect(await versions(), isEmpty);
      expect((await h.people.loadPhoto(id)).failure(), isA<NotFoundFailure>());
      final row = await h.db.select(h.db.personPhotos).getSingle();
      expect(row.photo, isNull, reason: 'wiped, not only marked');
      expect(row.deletedAt, isNotNull);

      (await h.people.update(id, anna(PhotoSet(first)))).orThrow();
      expect((await h.people.loadPhoto(id)).orThrow(), first);
      expect(await h.db.select(h.db.personPhotos).get(), hasLength(1));
    });

    test('removing none leaves nothing behind', () async {
      (await h.people.create(anna(const PhotoRemoved()))).orThrow();
      expect(await h.db.select(h.db.personPhotos).get(), isEmpty);
    });

    test('one too big or empty saves neither it nor the person', () async {
      for (final length in [0, PersonPhoto.maxBytes + 1]) {
        expect(
          (await h.people.create(anna(PhotoSet(Uint8List(length))))).failure(),
          isA<ValidationFailure>(),
        );
      }
      expect(await h.people.watchAll().firstValue(), isEmpty);
    });
  });
}
