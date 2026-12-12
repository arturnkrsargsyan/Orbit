import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/core/value_objects/partial_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/people/person.dart';
import 'package:orbit_core/src/domain/people/person_input.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/infrastructure/core/text_cleaning.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';

/// Converts between [Person] and the `people` table. Pure: linked data
/// (tags) is loaded by the repository and passed in.
abstract final class PersonMapper {
  static Person toDomain(PersonRow row, {required List<Tag> tags}) => Person(
    id: row.id,
    name: row.name,
    closeness: Score(row.closeness),
    desiredCloseness: row.desiredCloseness == null
        ? null
        : Score(row.desiredCloseness!),
    howWeMet: row.howWeMet,
    notes: row.notes,
    contactGoalDays: row.contactGoalDays,
    birthday: PartialDate(
      day: row.birthDay,
      month: row.birthMonth,
      year: row.birthYear,
    ),
    metDate: PartialDate(
      day: row.metDay,
      month: row.metMonth,
      year: row.metYear,
    ),
    archivedAt: row.archivedAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(row.archivedAt!, isUtc: true),
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
    tags: tags,
  );

  /// [name] is the cleaned, validated name from the repository.
  static PeopleCompanion toInsert(
    PersonInput input, {
    required String name,
    required NewRecordStamp stamp,
  }) => _withInput(
    PeopleCompanion.insert(
      id: stamp.id,
      name: name,
      closeness: input.closeness.value,
      createdAt: stamp.createdAt,
      updatedAt: stamp.change.updatedAt,
      hlc: stamp.change.hlc,
      deviceId: stamp.change.deviceId,
    ),
    input,
  );

  /// [name] is the cleaned, validated name from the repository.
  static PeopleCompanion toUpdate(
    PersonInput input, {
    required String name,
    required ChangeStamp stamp,
  }) => _withInput(
    PeopleCompanion(
      name: Value(name),
      closeness: Value(input.closeness.value),
      updatedAt: Value(stamp.updatedAt),
      hlc: Value(stamp.hlc),
      deviceId: Value(stamp.deviceId),
    ),
    input,
  );

  /// Sets every optional column from [input] (blank text becomes null).
  static PeopleCompanion _withInput(
    PeopleCompanion companion,
    PersonInput input,
  ) => companion.copyWith(
    desiredCloseness: Value(input.desiredCloseness?.value),
    howWeMet: Value(cleanText(input.howWeMet)),
    notes: Value(cleanText(input.notes)),
    contactGoalDays: Value(input.contactGoalDays),
    birthDay: Value(input.birthday.day),
    birthMonth: Value(input.birthday.month),
    birthYear: Value(input.birthday.year),
    metDay: Value(input.metDate.day),
    metMonth: Value(input.metDate.month),
    metYear: Value(input.metDate.year),
  );
}
