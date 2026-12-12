import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/relations/relation.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/infrastructure/core/text_cleaning.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';

/// Converts between [Relation] and the `relations` table. Pure: the label
/// tag is loaded by the repository and passed in.
abstract final class RelationMapper {
  static Relation toDomain(RelationRow row, {required Tag label}) => Relation(
    id: row.id,
    fromPersonId: row.fromPersonId,
    toPersonId: row.toPersonId,
    label: label,
    note: row.note,
  );

  static RelationsCompanion toInsert(
    RelationInput input,
    NewRecordStamp stamp,
  ) => RelationsCompanion.insert(
    id: stamp.id,
    fromPersonId: input.fromPersonId,
    toPersonId: input.toPersonId,
    labelTagId: input.labelTagId,
    note: Value(cleanText(input.note)),
    createdAt: stamp.createdAt,
    updatedAt: stamp.change.updatedAt,
    hlc: stamp.change.hlc,
    deviceId: stamp.change.deviceId,
  );

  static RelationsCompanion toUpdate(RelationInput input, ChangeStamp stamp) =>
      RelationsCompanion(
        fromPersonId: Value(input.fromPersonId),
        toPersonId: Value(input.toPersonId),
        labelTagId: Value(input.labelTagId),
        note: Value(cleanText(input.note)),
        updatedAt: Value(stamp.updatedAt),
        hlc: Value(stamp.hlc),
        deviceId: Value(stamp.deviceId),
      );
}
