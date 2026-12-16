import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/backup/backup.dart';
import 'package:orbit_core/src/domain/backup/i_backup_repository.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/sync/device_identity.dart';
import 'package:orbit_core/src/infrastructure/backup/backup_codec.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/change_tracking.dart';
import 'package:orbit_core/src/infrastructure/database/database_watch.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/settings/settings_store.dart';
import 'package:orbit_core/src/infrastructure/sync/record_merger.dart';

@LazySingleton(as: IBackupRepository)
class BackupRepositoryImpl implements IBackupRepository {
  BackupRepositoryImpl(
    this._db,
    this._store,
    this._clock,
    this._merger,
    this._device, {
    @ignoreParam this._kdf = BackupKdf.standard,
  });

  final OrbitDatabase _db;
  final SettingsStore _store;
  final Clock _clock;
  final RecordMerger _merger;
  final DeviceIdentity _device;

  /// Tests stretch passwords lightly; the app uses [BackupKdf.standard].
  final BackupKdf _kdf;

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
            // Without change_seq: it means something only on this device.
            final columns = ChangeTracking.syncedColumns(table).join(', ');
            final rows = await _db
                .customSelect(
                  'SELECT $columns FROM "${table.actualTableName}"',
                )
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
        try {
          return await _merger.merge(contents.records);
        } on MergeRejected catch (rejected) {
          throw FailureException(
            InvalidBackupFailure(
              rejected.brokenLinks
                  ? 'The backup doesn’t fit together: ${rejected.reason}'
                  : rejected.reason,
            ),
          );
        }
      });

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
