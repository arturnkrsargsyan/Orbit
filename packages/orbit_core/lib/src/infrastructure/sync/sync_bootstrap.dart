import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/id_generator.dart';
import 'package:orbit_core/src/domain/sync/device_identity.dart';
import 'package:orbit_core/src/domain/sync/hlc.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/settings/settings_store.dart';

/// Start-up steps that need the database before anything can be saved.
abstract final class SyncBootstrap {
  /// Reads this device's ID, creating and saving one on first launch.
  static Future<DeviceIdentity> loadOrCreateDeviceIdentity(
    SettingsStore store,
    IdGenerator ids,
  ) async {
    final saved = await store.read(SettingKeys.deviceId);
    if (saved != null) return DeviceIdentity(saved);
    final created = ids.newId();
    await store.write(SettingKeys.deviceId, created);
    return DeviceIdentity(created);
  }

  /// An [HlcClock] that continues after the newest change already stored,
  /// even if the device clock is now behind it.
  static Future<HlcClock> createHlcClock(
    OrbitDatabase db,
    Clock clock,
    DeviceIdentity device,
  ) async => HlcClock(
    clock: clock,
    node: device.id,
    last: Hlc.tryParse(await db.latestHlc()),
  );
}
