import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/backup/backup.dart';
import 'package:orbit_core/src/domain/backup/i_backup_repository.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/sync/device_identity.dart';
import 'package:orbit_core/src/domain/sync/hlc.dart';
import 'package:orbit_core/src/infrastructure/backup/backup_codec.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/database_watch.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/settings/settings_store.dart';

@LazySingleton(as: IBackupRepository)
class BackupRepositoryImpl implements IBackupRepository {
  BackupRepositoryImpl(
    this._db,
    this._store,
    this._clock,
    this._hlc,
    this._device, {
    @ignoreParam this._kdf = BackupKdf.standard,
  });

  final OrbitDatabase _db;
  final SettingsStore _store;
  final Clock _clock;
  final HlcClock _hlc;
  final DeviceIdentity _device;

  /// Tests stretch passwords lightly; the app uses [BackupKdf.standard].
  final BackupKdf _kdf;

  static const String _hlcColumn = 'hlc';
  static const String _deletedColumn = 'deleted_at';

  @override
  FutureResult<Uint8List> export({String? password}) =>
      guard('export a backup', () async {
        if (password != null && password.isEmpty) {
          invalid('A backup password can’t be empty');
        }
        final records = <String, List<Map<String, Object?>>>{};
        // One read transaction: every table as of the same moment.
        await _db.transaction(() async {
          for (final table in _db.syncedTables) {
            final rows = await _db
                .customSelect('SELECT * FROM "${table.actualTableName}"')
                .get();
            records[table.actualTableName] = [for (final row in rows) row.data];
          }
        });
        return BackupCodec.encode(
          BackupPayload(
            schemaVersion: _db.schemaVersion,
            exportedAt: _clock.nowUtc().millisecondsSinceEpoch,
            deviceId: _device.id,
            records: records,
          ),
          password: password,
          kdf: _kdf,
        );
      });

  @override
  FutureResult<BackupContents> open(Uint8List bytes, {String? password}) =>
      guard('open a backup', () async {
        final payload = await BackupCodec.decode(bytes, password: password);
        if (payload.schemaVersion > _db.schemaVersion) {
          throw const FailureException(
            InvalidBackupFailure('Made by a newer Orbit', fromNewerApp: true),
          );
        }
        int live(TableInfo<Table, Object?> table) =>
            (payload.records[table.actualTableName] ?? const [])
                .where((row) => row[_deletedColumn] == null)
                .length;
        return BackupContents(
          preview: BackupPreview(
            exportedAt: DateTime.fromMillisecondsSinceEpoch(
              payload.exportedAt,
              isUtc: true,
            ),
            fromThisDevice: payload.deviceId == _device.id,
            protected: password != null,
            counts: BackupCounts(
              moods: live(_db.moodEntries),
              people: live(_db.people),
              interactions: live(_db.interactions),
              relations: live(_db.relations),
              plans: live(_db.plans),
              tags: live(_db.tags),
            ),
          ),
          records: payload.records,
        );
      });

  @override
  FutureResult<MergeSummary> merge(BackupContents contents) =>
      guard('merge a backup', () async {
        var added = 0;
        var updated = 0;
        var alreadyHad = 0;
        Hlc? newest;
        try {
          // All or nothing; foreign keys are deferred, so a record may
          // arrive before what it points at.
          await _db.transaction(() async {
            for (final table in _db.syncedTables) {
              final rows = contents.records[table.actualTableName];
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
          });
        } on FailureException {
          rethrow;
        } on Object catch (error) {
          // A constraint broke: the records don't fit together.
          throw FailureException(
            InvalidBackupFailure('The backup doesn’t fit together: $error'),
          );
        }
        // Later changes here must order after everything merged in.
        if (newest case final hlc?) _hlc.receive(hlc);
        _db.markTablesUpdated(_db.syncedTables);
        return MergeSummary(
          added: added,
          updated: updated,
          alreadyHad: alreadyHad,
        );
      });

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
    final columns = [for (final column in table.$columns) column.name];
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
        throw const FailureException(
          InvalidBackupFailure('A record without its id or clock'),
        );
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

  @override
  Stream<Result<BackupStatus>> watchStatus() => _db.watchLoad(
    {_db.settingsEntries},
    'watch backups',
    () async => BackupStatus(
      lastExport: _moment(await _store.read(SettingKeys.lastBackupAt)),
      firstUsedAt: await _firstUsedAt(),
      snoozedAt: _moment(
        await _store.read(SettingKeys.backupReminderSnoozedAt),
      ),
    ),
  );

  /// When Orbit was first used here, noted now if it never was (installs
  /// from before this was kept count from their first look).
  Future<DateTime> _firstUsedAt() async {
    final saved = _moment(await _store.read(SettingKeys.firstUsedAt));
    if (saved != null) return saved;
    final now = _clock.nowUtc();
    await _store.write(SettingKeys.firstUsedAt, _millis(now));
    return now;
  }

  @override
  FutureResult<Unit> recordExport() => guard('note the backup', () async {
    await _store.write(SettingKeys.lastBackupAt, _millis(_clock.nowUtc()));
    return unit;
  });

  @override
  FutureResult<Unit> snoozeReminder() => guard('snooze the reminder', () async {
    await _store.write(
      SettingKeys.backupReminderSnoozedAt,
      _millis(_clock.nowUtc()),
    );
    return unit;
  });

  static String _millis(DateTime utc) => '${utc.millisecondsSinceEpoch}';

  static DateTime? _moment(String? millis) =>
      switch (int.tryParse(millis ?? '')) {
        final value? => DateTime.fromMillisecondsSinceEpoch(value, isUtc: true),
        null => null,
      };
}

final class _TableMerge {
  const _TableMerge(this.added, this.updated, this.alreadyHad, this.newest);

  final int added;
  final int updated;
  final int alreadyHad;

  /// The newest clock among the backup's rows for this table.
  final Hlc? newest;
}
