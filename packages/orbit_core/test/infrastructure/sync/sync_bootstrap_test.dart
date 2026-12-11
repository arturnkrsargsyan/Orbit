import 'package:orbit_core/src/domain/sync/hlc.dart';
import 'package:orbit_core/src/infrastructure/core/uuid_id_generator.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/settings/settings_store.dart';
import 'package:orbit_core/src/infrastructure/sync/sync_bootstrap.dart';
import 'package:orbit_core/testing.dart';
import 'package:test/test.dart';

void main() {
  late OrbitDatabase db;
  late SettingsStore store;

  setUp(() {
    db = OrbitDatabase.inMemory();
    store = SettingsStore(db);
  });
  tearDown(() => db.close());

  test('device ID is created once and then reused', () async {
    final ids = UuidIdGenerator();
    final first = await SyncBootstrap.loadOrCreateDeviceIdentity(store, ids);
    final again = await SyncBootstrap.loadOrCreateDeviceIdentity(store, ids);
    expect(again.id, first.id);
    expect(await store.read(SettingKeys.deviceId), first.id);
  });

  test('the HLC clock continues after the newest stored change', () async {
    final clock = FakeClock(nowUtc: DateTime.utc(2026));
    const stored = '009999999999999-00005-old-device';
    await db.customStatement(
      'INSERT INTO tags (id, label, kind, created_at, updated_at, hlc, device_id) '
      "VALUES ('t1', 'calm', 'mood', 1, 1, '$stored', 'old-device')",
    );
    final hlc = await SyncBootstrap.createHlcClock(
      db,
      clock,
      await SyncBootstrap.loadOrCreateDeviceIdentity(store, UuidIdGenerator()),
    );
    expect(hlc.tick() > Hlc.parse(stored), isTrue);
  });
}
