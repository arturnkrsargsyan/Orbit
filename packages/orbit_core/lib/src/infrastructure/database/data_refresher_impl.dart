import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/i_data_refresher.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';

@LazySingleton(as: IDataRefresher)
class DataRefresherImpl implements IDataRefresher {
  DataRefresherImpl(this._db);

  final OrbitDatabase _db;

  @override
  void refreshAll() => _db.notifyUpdates({
    for (final table in _db.allTables) TableUpdate.onTable(table),
  });
}
