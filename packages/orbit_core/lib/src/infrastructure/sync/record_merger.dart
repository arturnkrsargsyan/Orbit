import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/backup/backup.dart';
import 'package:orbit_core/src/domain/sync/hlc.dart';
import 'package:orbit_core/src/infrastructure/database/change_tracking.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';

/// Records as they travel: table name to rows, each row column name to value,
/// without `change_seq`.
typedef RecordSet = Map<String, List<Map<String, Object?>>>;

/// Why records couldn't be merged; callers turn it into their own failure.
final class MergeRejected implements Exception {
  const MergeRejected(this.reason, {this.brokenLinks = false});

  final String reason;

  /// The records were well formed but don't fit together (a foreign key).
  final bool brokenLinks;

  @override
  String toString() => 'MergeRejected: $reason';
}

/// The one merge, for backup import and sync (vault: D009, D040): per
/// record, the incoming row wins only if its HLC is newer.
@lazySingleton
class RecordMerger {
  RecordMerger(this._db, this._hlc);

  final OrbitDatabase _db;
  final HlcClock _hlc;

  static const String _hlcColumn = 'hlc';

  /// Merges [records] all or nothing. [alongside] runs in the same
  /// transaction, so what it saves (sync's watermark) can't get ahead of
  /// the data. Throws [MergeRejected].
  Future<MergeSummary> merge(
    RecordSet records, {
    Future<void> Function()? alongside,
  }) async {
    var added = 0;
    var updated = 0;
    var alreadyHad = 0;
    Hlc? newest;
    try {
      // Foreign keys are deferred, so a record may arrive before what it
      // points at.
      await _db.transaction(() async {
        for (final table in _db.syncedTables) {
          final rows = records[table.actualTableName];
          if (rows == null || rows.isEmpty) continue;
          final result = await _mergeTable(table, rows);
          // Links are counted with what they belong to, not alone.
          if (_isRecord(table)) {
            added += result.added;
            updated += result.updated;
            alreadyHad += result.alreadyHad;
          }
          final tableNewest = result.newest;
          if (tableNewest != null &&
              (newest == null || tableNewest > newest!)) {
            newest = tableNewest;
          }
        }
        await alongside?.call();
      });
    } on MergeRejected {
      rethrow;
    } on Object catch (error) {
      // A constraint broke at commit: the records don't fit together.
      throw MergeRejected('$error', brokenLinks: true);
    }
    // Later changes here must order after everything merged in.
    if (newest case final hlc?) _hlc.receive(hlc);
    _db.markTablesUpdated(_db.syncedTables);
    return MergeSummary(added: added, updated: updated, alreadyHad: alreadyHad);
  }

  /// Entity tables (an `id` key) are records; link tables (a pair of ids)
  /// aren't.
  static bool _isRecord(TableInfo<Table, Object?> table) =>
      table.$primaryKey.length == 1 && table.$primaryKey.single.name == 'id';

  Future<_TableMerge> _mergeTable(
    TableInfo<Table, Object?> table,
    List<Map<String, Object?>> rows,
  ) async {
    final name = table.actualTableName;
    final keys = [for (final column in table.$primaryKey) column.name];
    // change_seq stays out: the trigger numbers each merged row here.
    final columns = ChangeTracking.syncedColumns(table);
    String keyOf(Map<String, Object?> row) =>
        [for (final key in keys) row[key]].join('\u0000');

    final local = <String, Hlc>{
      for (final row
          in await _db
              .customSelect(
                'SELECT ${keys.join(', ')}, $_hlcColumn FROM "$name"',
              )
              .get())
        keyOf(row.data): Hlc.parse(row.read<String>(_hlcColumn)),
    };

    final insert =
        'INSERT OR REPLACE INTO "$name" (${columns.join(', ')}) '
        'VALUES (${List.filled(columns.length, '?').join(', ')})';
    var added = 0;
    var updated = 0;
    var alreadyHad = 0;
    Hlc? newest;
    final writes = <List<Object?>>[];
    for (final row in rows) {
      final hlc = Hlc.tryParse(row[_hlcColumn] as String?);
      if (hlc == null || keys.any((key) => row[key] == null)) {
        throw const MergeRejected('A record without its id or clock');
      }
      if (newest == null || hlc > newest) newest = hlc;
      final mine = local[keyOf(row)];
      if (mine != null && !(hlc > mine)) {
        alreadyHad++;
        continue;
      }
      mine == null ? added++ : updated++;
      writes.add([for (final column in columns) row[column]]);
    }
    if (writes.isNotEmpty) {
      await _db.batch((batch) {
        for (final values in writes) {
          batch.customStatement(insert, values);
        }
      });
    }
    return _TableMerge(added, updated, alreadyHad, newest);
  }
}

final class _TableMerge {
  const _TableMerge(this.added, this.updated, this.alreadyHad, this.newest);

  final int added;
  final int updated;
  final int alreadyHad;

  /// The newest clock among the incoming rows for this table.
  final Hlc? newest;
}
