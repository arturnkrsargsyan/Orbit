import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/data/i_data_reset_repository.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';

@LazySingleton(as: IDataResetRepository)
class DataResetRepositoryImpl implements IDataResetRepository {
  DataResetRepositoryImpl(this._db);

  final OrbitDatabase _db;

  /// Hard deletes, unlike everything else: this is a fresh start, not a
  /// change to sync. Settings aren't a synced table, so they stay. Foreign
  /// keys are deferred, so the order inside the transaction doesn't matter.
  ///
  /// Paired devices stay paired, but as if never heard from: the next sync
  /// brings back what they have, rather than leaving the two apart for good
  /// (vault: D040).
  @override
  FutureResult<Unit> clearAll() => guard(
    'clear all data',
    () => _db.transaction(() async {
      for (final table in _db.syncedTables) {
        await _db.delete(table).go();
      }
      await _db
          .update(_db.syncPeers)
          .write(const SyncPeersCompanion(receivedUpTo: Value(0)));
      return unit;
    }),
  );
}
