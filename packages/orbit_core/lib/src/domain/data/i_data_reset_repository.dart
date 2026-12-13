import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';

/// Wipes the journal, for development (Settings → Developer).
abstract interface class IDataResetRepository {
  /// Removes every person, mood, interaction, tag, connection and plan for
  /// good. Appearance settings stay.
  FutureResult<Unit> clearAll();
}
