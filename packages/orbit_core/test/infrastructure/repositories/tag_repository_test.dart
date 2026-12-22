import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'harness.dart';

void main() {
  late Harness h;

  setUp(() => h = Harness());
  tearDown(() => h.close());

  test('same label ignoring case and spaces is the same tag', () async {
    final first = await h.tag(TagKind.mood, '  Tired ');
    final again = await h.tag(TagKind.mood, 'tired');
    expect(again.id, first.id);
    expect(again.label, 'Tired');
  });

  test('inner spaces are collapsed', () async {
    final tag = await h.tag(TagKind.habit, 'early    riser');
    expect(tag.label, 'early riser');
  });

  test('the same label in another kind is another tag', () async {
    final mood = await h.tag(TagKind.mood, 'calm');
    final trait = await h.tag(TagKind.trait, 'calm');
    expect(trait.id, isNot(mood.id));
  });

  test('blank labels are rejected', () async {
    final result = await h.tags.findOrCreate(TagKind.mood, '   ');
    expect(result.failure(), isA<ValidationFailure>());
  });

  test('rename fails when the label exists, allows a case change', () async {
    final tired = await h.tag(TagKind.mood, 'tired');
    await h.tag(TagKind.mood, 'sleepy');
    expect(
      (await h.tags.rename(tired.id, 'Sleepy')).failure(),
      isA<ValidationFailure>(),
    );
    expect((await h.tags.rename(tired.id, 'Tired')).orThrow().label, 'Tired');
  });

  test('most used tags come first', () async {
    final rare = await h.tag(TagKind.role, 'colleague');
    final common = await h.tag(TagKind.role, 'friend');
    await h.person('Anna', tagIds: {common.id});
    await h.person('Ben', tagIds: {common.id, rare.id});
    await h.person('Cleo', tagIds: {common.id});

    final roles = await h.tags.watchByKind(TagKind.role).firstValue();
    expect(roles.map((t) => t.label), ['friend', 'colleague']);
  });

  test('delete removes the tag and its links', () async {
    final friend = await h.tag(TagKind.role, 'friend');
    final anna = await h.person('Anna', tagIds: {friend.id});

    (await h.tags.delete(friend.id)).orThrow();

    expect(await h.tags.watchByKind(TagKind.role).firstValue(), isEmpty);
    expect((await h.people.watch(anna.id).firstValue()).tags, isEmpty);
  });

  test('a relation label in use cannot be deleted', () async {
    final teacher = await h.tag(TagKind.relation, 'teacher');
    final anna = await h.person('Anna');
    final ben = await h.person('Ben');
    (await h.relations.create(
      RelationInput(
        fromPersonId: anna.id,
        toPersonId: ben.id,
        labelTagId: teacher.id,
      ),
    )).orThrow();

    expect(
      (await h.tags.delete(teacher.id)).failure(),
      isA<ValidationFailure>(),
    );
  });

  group('your order (D049)', () {
    Future<List<String>> labels(TagKind kind) async => [
      for (final tag in await h.tags.watchByKind(kind).firstValue()) tag.label,
    ];

    test('reorder sets the order; a new tag comes after', () async {
      final a = await h.tag(TagKind.role, 'friend');
      final b = await h.tag(TagKind.role, 'colleague');
      final c = await h.tag(TagKind.role, 'mentor');
      (await h.tags.reorder(TagKind.role, [c.id, a.id, b.id])).orThrow();
      await h.tag(TagKind.role, 'aunt');
      expect(await labels(TagKind.role), [
        'mentor',
        'friend',
        'colleague',
        'aunt',
      ]);
    });

    test("a person's tags follow the order", () async {
      final a = await h.tag(TagKind.trait, 'calm');
      final b = await h.tag(TagKind.trait, 'witty');
      final person = await h.person('Ani', tagIds: {a.id, b.id});
      (await h.tags.reorder(TagKind.trait, [b.id, a.id])).orThrow();
      final loaded = await h.people.watch(person.id).firstValue();
      expect(loaded.tags.map((t) => t.label), ['witty', 'calm']);
    });

    test('the order must list every tag of the kind once', () async {
      final a = await h.tag(TagKind.habit, 'runs');
      await h.tag(TagKind.habit, 'reads');
      expect(
        (await h.tags.reorder(TagKind.habit, [a.id])).failure(),
        isA<ValidationFailure>(),
      );
      expect(
        (await h.tags.reorder(TagKind.habit, [a.id, a.id])).failure(),
        isA<ValidationFailure>(),
      );
    });

    test('only moved tags get a new clock, so sync sends just those', () async {
      final a = await h.tag(TagKind.feeling, 'trust');
      final b = await h.tag(TagKind.feeling, 'admire');
      (await h.tags.reorder(TagKind.feeling, [a.id, b.id])).orThrow();
      Future<Map<String, String>> clocks() async => {
        for (final row in await h.db.select(h.db.tags).get()) row.id: row.hlc,
      };
      final before = await clocks();
      final c = await h.tag(TagKind.feeling, 'love');
      (await h.tags.reorder(TagKind.feeling, [a.id, b.id, c.id])).orThrow();
      final after = await clocks();
      expect(after[a.id], before[a.id]);
      expect(after[b.id], before[b.id]);
      expect(after[c.id], isNot(isNull));
    });
  });
}
