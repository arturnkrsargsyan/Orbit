import 'package:orbit_core/src/domain/core/i_data_refresher.dart';

/// Counts refreshes.
class FakeDataRefresher implements IDataRefresher {
  int refreshes = 0;

  @override
  void refreshAll() => refreshes++;
}
