import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

void main() {
  late FakeTagRepository tags;
  late FakePersonRepository people;
  late PersonFormHolderCubit cubit;

  final anna = Person(
    id: 'anna',
    name: 'Anna',
    closeness: Score(7),
    createdAt: DateTime.utc(2026),
    birthday: PartialDate(day: 14, month: 3),
  );

  setUp(() {
    tags = FakeTagRepository();
    people = FakePersonRepository(tags: tags, people: [anna]);
    cubit = PersonFormHolderCubit(people, tags);
  });

  tearDown(() => cubit.close());

  test('a new person starts at closeness 5 and needs only a name', () async {
    await cubit.startNew();
    expect(cubit.state.closeness, Score(5));
    expect(cubit.state.canSave, isFalse);
    cubit.setName('  Ben ');
    expect(cubit.state.canSave, isTrue);
    final input = cubit.state.toInput()!;
    expect(input.name, 'Ben');
    expect(input.notes, isNull);
    expect(input.birthday.isEmpty, isTrue);
  });

  test(
    'editing fills the form, and only real edits count as changes',
    () async {
      await cubit.startEdit(anna);
      expect(cubit.state.isEditing, isTrue);
      expect(cubit.state.birthday, const DateDraft(day: 14, month: 3));
      expect(cubit.hasChanges, isFalse);

      cubit.setNotes('Loves hiking');
      expect(cubit.hasChanges, isTrue);
      cubit.setNotes('');
      expect(cubit.hasChanges, isFalse);
    },
  );

  test('a same name is pointed out, but not your own', () async {
    await cubit.startNew();
    cubit.setName('anna');
    expect(cubit.state.hasSameNameAsSomeone, isTrue);
    expect(cubit.state.canSave, isTrue);

    final editing = PersonFormHolderCubit(people, tags);
    addTearDown(editing.close);
    await editing.startEdit(anna);
    expect(editing.state.hasSameNameAsSomeone, isFalse);
  });

  test('dates explain what is missing or wrong', () async {
    await cubit.startNew();
    cubit
      ..setName('Ben')
      ..setBirthday(const DateDraft(day: 14));
    expect(cubit.state.birthdayError, 'Pick a month too');
    expect(cubit.state.canSave, isFalse);
    cubit.setBirthday(const DateDraft(day: 14, yearText: '1990'));
    expect(cubit.state.birthdayError, 'Pick a month too');

    cubit.setBirthday(const DateDraft(day: 31, month: 4));
    expect(cubit.state.birthdayError, 'That day doesn’t exist in this month');

    cubit.setBirthday(const DateDraft(day: 29, month: 2));
    expect(cubit.state.birthdayError, isNull);

    cubit.setMetDate(const DateDraft(yearText: '19'));
    expect(cubit.state.metDateError, 'Use a 4-digit year');
    cubit.setMetDate(const DateDraft(day: 3, yearText: '2019'));
    expect(cubit.state.metDateError, 'Pick a month too');
    cubit.setMetDate(const DateDraft(yearText: '2019'));
    expect(cubit.state.metDateError, isNull);
    expect(cubit.state.toInput()!.metDate, PartialDate(year: 2019));
  });

  test('a birthday can be saved with only the parts you know', () async {
    await cubit.startNew();
    cubit.setName('Ben');
    final known = {
      const DateDraft(month: 3): PartialDate(month: 3),
      const DateDraft(yearText: '1990'): PartialDate(year: 1990),
      const DateDraft(month: 3, yearText: '1990'): PartialDate(
        month: 3,
        year: 1990,
      ),
      const DateDraft(day: 14, month: 3): PartialDate(day: 14, month: 3),
    };
    for (final MapEntry(key: draft, value: date) in known.entries) {
      cubit.setBirthday(draft);
      expect(cubit.state.birthdayError, isNull);
      expect(cubit.state.toInput()!.birthday, date);
    }
  });

  test('desired closeness is optional and can be cleared', () async {
    await cubit.startNew();
    cubit.setDesiredCloseness(Score(9));
    expect(cubit.state.desiredCloseness, Score(9));
    cubit.setDesiredCloseness(null);
    expect(cubit.state.desiredCloseness, isNull);
  });

  test('long text is cut at its limit', () async {
    await cubit.startNew();
    cubit
      ..setName('x' * 200)
      ..setNotes('y' * 3000);
    expect(cubit.state.name.length, PersonFormHolderCubit.nameMaxLength);
    expect(cubit.state.notes.length, PersonFormHolderCubit.notesMaxLength);
  });

  test('a new tag is created with its kind and selected', () async {
    await cubit.startNew();
    expect(await cubit.addTag(TagKind.trait, ' Curious '), isTrue);
    final tag = tags.tags.single;
    expect(tag.kind, TagKind.trait);
    expect(cubit.state.tagIds, {tag.id});
    cubit.toggleTag(tag.id);
    expect(cubit.state.tagIds, isEmpty);
  });

  test('a photo is an edit; taking back an unsaved one is none', () async {
    await cubit.startEdit(anna);
    cubit.setPhoto(Uint8List.fromList([1]));
    expect(cubit.hasChanges, isTrue);
    expect(cubit.state.toInput()!.photo, isA<PhotoSet>());

    cubit.removePhoto(isSaved: false);
    expect(cubit.hasChanges, isFalse);
    expect(cubit.state.toInput()!.photo, isA<PhotoUnchanged>());

    cubit.removePhoto(isSaved: true);
    expect(cubit.hasChanges, isTrue);
    expect(cubit.state.toInput()!.photo, isA<PhotoRemoved>());
  });
}
