// Drift column checks refer to the column itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/infrastructure/database/tables/sync_metadata.dart';

@DataClassName('TagRow')
@TableIndex(name: 'tags_kind_label', columns: {#kind, #label})
class Tags extends Table with SyncMetadata {
  TextColumn get id => text()();

  TextColumn get label =>
      text().check(label.trim().length.isBiggerThanValue(0))();

  TextColumn get kind => textEnum<TagKind>().check(
    kind.isIn([for (final value in TagKind.values) value.name]),
  )();

  /// Where you put it among its kind in Settings → Tags (vault: D049),
  /// from 0. Null until you order the kind: those come after, most used
  /// first. Synced, so every device shows your order. Added in schema v3.
  IntColumn get position => integer().nullable()();

  /// For a connection label: whether it goes both ways, as "friend" does
  /// and "teacher" doesn't (vault: D050). Null means one way: nullable, so
  /// rows from older backups and devices import without it. Schema v4.
  BoolColumn get mutual => boolean().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
