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

  // Pairing (vault: D041). A paired PC, on the phone, has [fingerprint],
  // [token] and [address]; a paired phone, on the PC, has [tokenHash].

  /// SHA-256 of the PC's certificate, hex: the only one accepted.
  TextColumn get fingerprint => text().nullable()();

  /// What the PC gave this phone at pairing, shown on every sync.
  TextColumn get token => text().nullable()();

  /// SHA-256 of the token given to the phone, hex; the token itself isn't
  /// kept here.
  TextColumn get tokenHash => text().nullable()();

  /// Where the PC answered last, `host:port`, tried first next time.
  TextColumn get address => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {deviceId};
}
