// Drift column checks refer to the column itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/plans/plan_status.dart';
import 'package:orbit_core/src/infrastructure/database/tables/interactions.dart';
import 'package:orbit_core/src/infrastructure/database/tables/sync_metadata.dart';

/// Things you mean to do with people (vault: Plans, D035). Who is in
/// `plan_people`.
@DataClassName('PlanRow')
class Plans extends Table with SyncMetadata {
  TextColumn get id => text()();

  TextColumn get title =>
      text().check(title.trim().length.isBiggerThanValue(0))();

  TextColumn get note => text().nullable()();

  // When: nothing (someday), a year, a month or a day. A month needs a
  // year and a day needs a month.
  IntColumn get whenYear =>
      integer().nullable().check(whenYear.isBetweenValues(1000, 9999))();
  IntColumn get whenMonth =>
      integer().nullable().check(whenMonth.isBetweenValues(1, 12))();
  IntColumn get whenDay =>
      integer().nullable().check(whenDay.isBetweenValues(1, 31))();

  TextColumn get status => textEnum<PlanStatus>().check(
    status.isIn([for (final value in PlanStatus.values) value.name]),
  )();

  /// UTC milliseconds when it was marked done or as didn't happen.
  IntColumn get endedAt => integer().nullable()();

  /// The interaction logged for it when done.
  TextColumn get interactionId => text().nullable().references(
    Interactions,
    #id,
    initiallyDeferred: true,
  )();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'CHECK (when_month IS NULL OR when_year IS NOT NULL)',
    'CHECK (when_day IS NULL OR when_month IS NOT NULL)',
    "CHECK ((status = 'open') = (ended_at IS NULL))",
  ];
}
