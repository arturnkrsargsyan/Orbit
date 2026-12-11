/// Orbit's domain and data layers, shared by every platform.
///
/// The app imports only this file (and `testing.dart` in tests).
library;

export 'src/di/orbit_core_di.module.dart';
export 'src/domain/core/clock.dart';
export 'src/domain/core/failure.dart';
export 'src/domain/core/id_generator.dart';
export 'src/domain/core/result.dart';
export 'src/domain/interactions/interaction_type.dart';
export 'src/domain/settings/appearance.dart';
export 'src/domain/settings/i_settings_repository.dart';
export 'src/domain/sync/device_identity.dart';
export 'src/domain/sync/hlc.dart';
export 'src/domain/tags/tag_kind.dart';
export 'src/infrastructure/database/orbit_database.dart' show OrbitDatabase;
