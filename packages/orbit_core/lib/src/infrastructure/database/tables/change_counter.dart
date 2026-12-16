import 'package:drift/drift.dart';

/// One row: the last number handed out as a `change_seq` (vault: D040).
/// Local only; only ever goes up, even when data is cleared.
@DataClassName('ChangeCounterRow')
class ChangeCounter extends Table {
  @override
  String get tableName => 'change_counter';

  /// Always `ChangeTracking.counterRowId`: a single row.
  IntColumn get id => integer()();

  IntColumn get value => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
