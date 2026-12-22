import 'package:drift/drift.dart';
import 'package:orbit_core/src/infrastructure/database/tables/people.dart';
import 'package:orbit_core/src/infrastructure/database/tables/sync_metadata.dart';

/// Each person's one photo (vault: D059), apart from `people` so that
/// reading people doesn't load pictures. Added in schema v5.
@DataClassName('PersonPhotoRow')
class PersonPhotos extends Table with SyncMetadata {
  TextColumn get personId =>
      text().references(People, #id, initiallyDeferred: true)();

  /// A small JPEG as base64: text, so backup and sync carry it like any
  /// other field. Null once removed: the picture itself is wiped, and only
  /// the removal stays to sync.
  TextColumn get photo => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {personId};
}
