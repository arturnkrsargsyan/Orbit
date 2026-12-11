// Drift column checks refer to the column itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/interactions/interaction_type.dart';
import 'package:orbit_core/src/infrastructure/database/tables/sync_metadata.dart';

@DataClassName('InteractionRow')
@TableIndex(name: 'interactions_occurred_at', columns: {#occurredAt})
class Interactions extends Table with SyncMetadata {
  TextColumn get id => text()();

  /// UTC milliseconds.
  IntColumn get occurredAt => integer()();

  /// The device's UTC offset when logged; picks the local day (vault: D006).
  IntColumn get utcOffsetMinutes =>
      integer().check(utcOffsetMinutes.isBetweenValues(-1080, 1080))();

  TextColumn get type => textEnum<InteractionType>().check(
    type.isIn([for (final value in InteractionType.values) value.name]),
  )();

  /// How it went, 1–10. Optional: only "who" is required.
  IntColumn get rating =>
      integer().nullable().check(rating.isBetweenValues(1, 10))();

  TextColumn get wentWell => text().nullable()();

  /// "What I would do differently": the most important field in the app.
  TextColumn get doDifferently => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
