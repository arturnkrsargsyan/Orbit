import 'package:drift/drift.dart';

/// Devices this one syncs with, and how far each has been heard from
/// (vault: D040). Local only.
@DataClassName('SyncPeerRow')
class SyncPeers extends Table {
  TextColumn get deviceId => text()();

  /// What the peer calls itself, from its last hello.
  TextColumn get name => text().nullable()();

  /// The peer's own `change_seq` up to which its changes are merged here.
  /// Kept by the receiver and saved with the merge, so it can't run ahead
  /// of the data.
  IntColumn get receivedUpTo => integer().withDefault(const Constant(0))();

  /// UTC milliseconds of the last sync that finished.
  IntColumn get lastSyncAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {deviceId};
}
