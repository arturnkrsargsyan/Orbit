// Drift column checks refer to the column itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:orbit_core/src/infrastructure/database/tables/sync_metadata.dart';

@DataClassName('PersonRow')
@TableIndex(name: 'people_name', columns: {#name})
class People extends Table with SyncMetadata {
  TextColumn get id => text()();

  TextColumn get name =>
      text().check(name.trim().length.isBiggerThanValue(0))();

  /// The story of how you met.
  TextColumn get howWeMet => text().nullable()();

  /// How close you are now, 1–10.
  IntColumn get closeness =>
      integer().check(closeness.isBetweenValues(1, 10))();

  /// How close you'd like to be, 1–10 (vault: D028).
  IntColumn get desiredCloseness =>
      integer().nullable().check(desiredCloseness.isBetweenValues(1, 10))();

  TextColumn get notes => text().nullable()();

  /// Talk at least every this many days (feeds Reconnect).
  IntColumn get contactGoalDays =>
      integer().nullable().check(contactGoalDays.isBiggerThanValue(0))();

  // Birthday: day + month together, year optional (vault: D027).
  IntColumn get birthDay =>
      integer().nullable().check(birthDay.isBetweenValues(1, 31))();
  IntColumn get birthMonth =>
      integer().nullable().check(birthMonth.isBetweenValues(1, 12))();
  IntColumn get birthYear =>
      integer().nullable().check(birthYear.isBetweenValues(1000, 9999))();

  // Date met: each part optional, a day needs a month (vault: D030).
  IntColumn get metDay =>
      integer().nullable().check(metDay.isBetweenValues(1, 31))();
  IntColumn get metMonth =>
      integer().nullable().check(metMonth.isBetweenValues(1, 12))();
  IntColumn get metYear =>
      integer().nullable().check(metYear.isBetweenValues(1000, 9999))();

  /// UTC milliseconds when archived; archived people leave lists (D030).
  IntColumn get archivedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'CHECK ((birth_day IS NULL) = (birth_month IS NULL))',
    'CHECK (birth_year IS NULL OR birth_day IS NOT NULL)',
    'CHECK (met_day IS NULL OR met_month IS NOT NULL)',
  ];
}
