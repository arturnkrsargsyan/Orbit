// Drift column checks refer to the column itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:orbit_core/src/infrastructure/database/tables/interactions.dart';
import 'package:orbit_core/src/infrastructure/database/tables/sync_metadata.dart';

@DataClassName('MoodEntryRow')
@TableIndex(name: 'mood_entries_occurred_at', columns: {#occurredAt})
@TableIndex(name: 'mood_entries_interaction', columns: {#interactionId})
class MoodEntries extends Table with SyncMetadata {
  TextColumn get id => text()();

  /// UTC milliseconds.
  IntColumn get occurredAt => integer()();

  IntColumn get utcOffsetMinutes =>
      integer().check(utcOffsetMinutes.isBetweenValues(-1080, 1080))();

  IntColumn get score => integer().check(score.isBetweenValues(1, 10))();

  TextColumn get note => text().nullable()();

  /// Set when logged as "mood after" an interaction.
  TextColumn get interactionId => text().nullable().references(
    Interactions,
    #id,
    initiallyDeferred: true,
  )();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
