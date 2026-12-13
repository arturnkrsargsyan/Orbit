import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/data/i_data_reset_repository.dart';

/// Counts clears; [onClear] lets a test empty its other fakes too.
class FakeDataResetRepository implements IDataResetRepository {
  FakeDataResetRepository({this.onClear});

  final void Function()? onClear;
  int clears = 0;

  /// When set, the next clear fails with it (and clears it).
  Failure? failNext;

  @override
  FutureResult<Unit> clearAll() async {
    final failure = failNext;
    failNext = null;
    if (failure != null) return Left(failure);
    clears++;
    onClear?.call();
    return const Right(unit);
  }
}
