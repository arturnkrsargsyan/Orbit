import 'package:drift/drift.dart';

/// Keeps `change_seq` on every synced row (vault: D040).
///
/// SQLite triggers rather than Dart: every insert, update and merged-in row
/// takes the next number from `change_counter`, whichever code wrote it.
/// An insert or replace counts as an insert; an update counts when it
/// writes `hlc`, which every change does (RecordStamper).
abstract final class ChangeTracking {
  static const int counterRowId = 1;

  /// The column sync and backups leave out.
  static const String column = 'change_seq';

  /// Statements creating the counter's row and the triggers for [tables].
  static List<String> createStatements(
    Iterable<TableInfo<Table, Object?>> tables,
  ) => [
    'INSERT INTO change_counter (id, value) VALUES ($counterRowId, 0)',
    for (final table in tables) ...triggers(table.actualTableName),
  ];

  /// The triggers of one [table]; a migration that adds a synced table
  /// needs them too.
  static List<String> triggers(String table) {
    const stamp =
        'UPDATE change_counter SET value = value + 1 '
        'WHERE id = $counterRowId;';
    final mark =
        'UPDATE "$table" SET $column = '
        '(SELECT value FROM change_counter WHERE id = $counterRowId) '
        'WHERE rowid = NEW.rowid;';
    return [
      'CREATE TRIGGER "${table}_change_seq_insert" AFTER INSERT ON "$table" '
          'BEGIN $stamp $mark END',
      'CREATE TRIGGER "${table}_change_seq_update" '
          'AFTER UPDATE OF hlc ON "$table" '
          'BEGIN $stamp $mark END',
    ];
  }

  /// The columns of [table] that travel: all but [column].
  static List<String> syncedColumns(TableInfo<Table, Object?> table) => [
    for (final c in table.$columns)
      if (c.name != column) c.name,
  ];
}
