/// Orbit's domain and data layers, shared by every platform.
///
/// The app imports only this file (and `testing.dart` in tests).
library;

export 'src/di/orbit_core_di.module.dart';
export 'src/domain/core/clock.dart';
export 'src/domain/core/failure.dart';
export 'src/domain/core/result.dart';
export 'src/domain/settings/appearance.dart';
