import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/id_generator.dart';
import 'package:orbit_core/src/domain/sync/device_identity.dart';
import 'package:orbit_core/src/domain/sync/hlc.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/settings/settings_store.dart';
import 'package:orbit_core/src/infrastructure/sync/sync_bootstrap.dart';

/// Resolved before the app starts. Needs an [OrbitDatabase] to be registered
/// first: the app registers it and then this package's module
/// (`externalPackageModulesAfter`).
@module
abstract class CoreBootstrapModule {
  @preResolve
  @singleton
  Future<DeviceIdentity> deviceIdentity(SettingsStore store, IdGenerator ids) =>
      SyncBootstrap.loadOrCreateDeviceIdentity(store, ids);

  @preResolve
  @singleton
  Future<HlcClock> hlcClock(
    OrbitDatabase db,
    Clock clock,
    DeviceIdentity device,
  ) => SyncBootstrap.createHlcClock(db, clock, device);
}
