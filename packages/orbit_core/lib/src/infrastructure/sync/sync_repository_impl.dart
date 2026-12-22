import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/backup/backup.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/sync/device_identity.dart';
import 'package:orbit_core/src/domain/sync/i_sync_repository.dart';
import 'package:orbit_core/src/domain/sync/paired_device.dart';
import 'package:orbit_core/src/domain/sync/sync_message.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/change_tracking.dart';
import 'package:orbit_core/src/infrastructure/database/database_watch.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/sync/record_merger.dart';

@LazySingleton(as: ISyncRepository)
class SyncRepositoryImpl implements ISyncRepository {
  SyncRepositoryImpl(this._db, this._merger, this._clock, this._device);

  final OrbitDatabase _db;
  final RecordMerger _merger;
  final Clock _clock;
  final DeviceIdentity _device;

  /// Rows per [SyncChanges]: a first sync of years of data shouldn't be one
  /// huge message (vault: D040).
  static const int batchSize = 500;

  /// Text per [SyncChanges], in characters, when that comes first: 500
  /// photos in one message could outlast the other side's patience on slow
  /// Wi-Fi (vault: D059).
  static const int batchLength = 1024 * 1024;

  /// Clocks further apart than this can't order edits safely: a device
  /// years ahead would win every conflict (vault: D040). Phones and PCs set
  /// their clocks themselves, so an hour only catches a clock set by hand.
  static const Duration maxClockGap = Duration(hours: 1);

  @override
  FutureResult<SyncHello> hello({
    required String peerId,
    required String deviceName,
  }) => guard('start a sync', () async {
    final peer = await _peer(peerId);
    return SyncHello(
      deviceId: _device.id,
      deviceName: deviceName,
      schemaVersion: _db.schemaVersion,
      sentAt: _now,
      since: peer?.receivedUpTo ?? 0,
    );
  });

  @override
  FutureResult<List<SyncMessage>> changesFor(SyncHello peer) =>
      guard('gather changes', () async {
        _check(peer);
        final rows = <(String, Map<String, Object?>)>[];
        late final int upTo;
        // One read transaction: the rows and the number they reach to agree.
        await _db.transaction(() async {
          upTo = await _counter();
          for (final table in _db.syncedTables) {
            final name = table.actualTableName;
            final columns = ChangeTracking.syncedColumns(table).join(', ');
            final changed = await _db
                .customSelect(
                  'SELECT $columns FROM "$name" '
                  'WHERE ${ChangeTracking.column} > ? '
                  'ORDER BY ${ChangeTracking.column}',
                  variables: [Variable(peer.since)],
                )
                .get();
            rows.addAll([for (final row in changed) (name, row.data)]);
          }
        });
        return [
          for (final batch in _batches(rows)) SyncChanges(_group(batch)),
          SyncDone(upTo: upTo),
        ];
      });

  @override
  FutureResult<({MergeSummary summary, SyncAck ack})> receive(
    SyncHello peer,
    List<SyncMessage> messages,
  ) => guard('save the changes', () async {
    _check(peer);
    if (messages.isEmpty || messages.last is! SyncDone) {
      _broken('The sync with ${peer.deviceName} was cut short');
    }
    final done = messages.last as SyncDone;
    final records = <String, List<Map<String, Object?>>>{};
    for (final message in messages.take(messages.length - 1)) {
      if (message is! SyncChanges) {
        _broken('${peer.deviceName} sent something out of place');
      }
      for (final MapEntry(key: table, value: rows) in message.records.entries) {
        records.putIfAbsent(table, () => []).addAll(rows);
      }
    }
    try {
      final summary = await _merger.merge(
        records,
        alongside: () => _heardFrom(peer, upTo: done.upTo),
      );
      return (summary: summary, ack: SyncAck(upTo: done.upTo));
    } on MergeRejected catch (rejected) {
      _broken(
        'The changes from ${peer.deviceName} don’t fit together: '
        '${rejected.reason}',
      );
    }
  });

  @override
  FutureResult<void> acknowledged(SyncHello peer, SyncAck ack) =>
      guard('finish the sync', () => _heardFrom(peer));

  @override
  Stream<Result<List<PairedDevice>>> watchPaired() => _db.watchLoad(
    {_db.syncPeers},
    'watch paired devices',
    () async => [
      for (final row
          in await (_db.select(_db.syncPeers)
                ..where(
                  (p) => p.fingerprint.isNotNull() | p.tokenHash.isNotNull(),
                )
                ..orderBy([(p) => OrderingTerm.asc(p.name)]))
              .get())
        PairedDevice(
          deviceId: row.deviceId,
          name: row.name ?? row.deviceId,
          lastSyncAt: switch (row.lastSyncAt) {
            final millis? => DateTime.fromMillisecondsSinceEpoch(
              millis,
              isUtc: true,
            ),
            null => null,
          },
        ),
    ],
  );

  @override
  FutureResult<void> forget(String deviceId) => guard(
    'forget the device',
    () => (_db.delete(
      _db.syncPeers,
    )..where((p) => p.deviceId.equals(deviceId))).go(),
  );

  /// Notes the sync with [peer], and with [upTo] how far its changes are
  /// here. Never moves back: an old message can't undo a newer sync.
  Future<void> _heardFrom(SyncHello peer, {int? upTo}) async {
    final saved = await _peer(peer.deviceId);
    final received = [
      saved?.receivedUpTo ?? 0,
      ?upTo,
    ].reduce((a, b) => a > b ? a : b);
    await _db
        .into(_db.syncPeers)
        .insertOnConflictUpdate(
          SyncPeersCompanion.insert(
            deviceId: peer.deviceId,
            name: Value(peer.deviceName),
            receivedUpTo: Value(received),
            lastSyncAt: Value(_now),
          ),
        );
  }

  /// Refuses a sync that would do harm (vault: D040).
  void _check(SyncHello peer) {
    if (peer.deviceId == _device.id) _broken('That’s this device');
    final mine = _db.schemaVersion;
    if (peer.schemaVersion != mine) {
      throw FailureException(
        SyncRefusedFailure(
          peer.schemaVersion > mine
              ? SyncRefusal.updateThisDevice
              : SyncRefusal.updatePeer,
          peerName: peer.deviceName,
        ),
      );
    }
    if ((peer.sentAt - _now).abs() > maxClockGap.inMilliseconds) {
      throw FailureException(
        SyncRefusedFailure(SyncRefusal.clocksApart, peerName: peer.deviceName),
      );
    }
  }

  /// [rows] in order, cut wherever the next one would pass a limit. A row
  /// longer than [batchLength] goes alone.
  static Iterable<List<(String, Map<String, Object?>)>> _batches(
    List<(String, Map<String, Object?>)> rows,
  ) sync* {
    var batch = <(String, Map<String, Object?>)>[];
    var length = 0;
    for (final row in rows) {
      final rowLength = _lengthOf(row.$2);
      if (batch.isNotEmpty &&
          (batch.length == batchSize || length + rowLength > batchLength)) {
        yield batch;
        batch = [];
        length = 0;
      }
      batch.add(row);
      length += rowLength;
    }
    if (batch.isNotEmpty) yield batch;
  }

  /// Its text; numbers and column names are too little to count.
  static int _lengthOf(Map<String, Object?> row) => row.values.fold(
    0,
    (sum, value) => value is String ? sum + value.length : sum,
  );

  static RecordSet _group(Iterable<(String, Map<String, Object?>)> rows) {
    final grouped = <String, List<Map<String, Object?>>>{};
    for (final (table, row) in rows) {
      grouped.putIfAbsent(table, () => []).add(row);
    }
    return grouped;
  }

  static Never _broken(String message) =>
      throw FailureException(SyncDataFailure(message));

  int get _now => _clock.nowUtc().millisecondsSinceEpoch;

  Future<SyncPeerRow?> _peer(String deviceId) => (_db.select(
    _db.syncPeers,
  )..where((p) => p.deviceId.equals(deviceId))).getSingleOrNull();

  Future<int> _counter() async =>
      (await _db
              .customSelect(
                'SELECT value FROM change_counter WHERE id = '
                '${ChangeTracking.counterRowId}',
              )
              .getSingle())
          .read<int>('value');
}
