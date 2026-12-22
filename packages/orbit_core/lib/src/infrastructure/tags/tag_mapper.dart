import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';

/// Converts between [Tag] and the `tags` table. Labels arrive already
/// normalised by the repository.
abstract final class TagMapper {
  static Tag toDomain(TagRow row) => Tag(
    id: row.id,
    kind: row.kind,
    label: row.label,
    mutual: row.mutual ?? false,
  );

  static TagsCompanion toInsert(
    TagKind kind,
    String label,
    NewRecordStamp stamp,
  ) => TagsCompanion.insert(
    id: stamp.id,
    label: label,
    kind: kind,
    createdAt: stamp.createdAt,
    updatedAt: stamp.change.updatedAt,
    hlc: stamp.change.hlc,
    deviceId: stamp.change.deviceId,
  );

  static TagsCompanion toRename(String label, ChangeStamp stamp) =>
      TagsCompanion(
        label: Value(label),
        updatedAt: Value(stamp.updatedAt),
        hlc: Value(stamp.hlc),
        deviceId: Value(stamp.deviceId),
      );
}
