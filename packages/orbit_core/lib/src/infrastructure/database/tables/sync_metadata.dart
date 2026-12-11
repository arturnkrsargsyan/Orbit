import 'package:drift/drift.dart';

/// Columns every synced table carries (vault: Data model).
///
/// Entity tables add a text `id` primary key (UUID v7); link tables use the
/// pair of IDs they connect as a composite primary key instead, so the same
/// link made on two devices is the same row (vault: D032).
mixin SyncMetadata on Table {
  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  /// UTC milliseconds of the last change.
  IntColumn get updatedAt => integer()();

  /// Hybrid logical clock of the last change; decides merges.
  TextColumn get hlc => text()();

  /// Device that made the last change.
  TextColumn get deviceId => text()();

  /// Set instead of deleting the row, so the delete can sync.
  IntColumn get deletedAt => integer().nullable()();
}
