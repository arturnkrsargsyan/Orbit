import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';

/// Keys in the local `settings` table.
abstract final class SettingKeys {
  static const deviceId = 'device_id';
  static const themePreference = 'theme_preference';
  static const peopleSort = 'people_sort';

  /// Set while the map's legend is closed (vault: D055).
  static const mapLegendClosed = 'map_legend_closed';

  /// Set once the welcome on first launch was shown.
  static const welcomeSeen = 'welcome_seen';

  /// Whether the phone syncs on open by itself or asks first.
  static const syncOnOpen = 'sync_on_open';

  /// The home-screen widget's prompts (vault: D043): answered suggestion,
  /// Autostart reminder quiet until (UTC milliseconds), "I've allowed it".
  static const widgetSuggested = 'widget_suggested';
  static const autostartQuietUntil = 'autostart_quiet_until';
  static const autostartConfirmed = 'autostart_confirmed';

  /// The mood reminders as JSON (vault: D047).
  static const reminders = 'reminders';

  /// UTC milliseconds when a backup last left the app (vault: D038).
  static const lastBackupAt = 'last_backup_at';

  /// UTC milliseconds when Orbit was first used on this device.
  static const firstUsedAt = 'first_used_at';

  /// UTC milliseconds of the last "Not now" on the backup reminder.
  static const backupReminderSnoozedAt = 'backup_reminder_snoozed_at';

  /// The PC's sync certificate and its private key, PEM (vault: D041).
  /// Made at first pairing; never exported, synced or backed up.
  static const syncCertificate = 'sync_certificate';
  static const syncPrivateKey = 'sync_private_key';
}

/// Plain key/value access to the local `settings` table.
@lazySingleton
class SettingsStore {
  SettingsStore(this._db);

  final OrbitDatabase _db;

  Future<String?> read(String key) async {
    final row = await (_db.select(
      _db.settingsEntries,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Stream<String?> watch(String key) =>
      (_db.select(_db.settingsEntries)..where((s) => s.key.equals(key)))
          .watchSingleOrNull()
          .map((row) => row?.value);

  Future<void> write(String key, String value) => _db
      .into(_db.settingsEntries)
      .insertOnConflictUpdate(
        SettingsEntriesCompanion.insert(key: key, value: value),
      );

  Future<void> delete(String key) =>
      (_db.delete(_db.settingsEntries)..where((s) => s.key.equals(key))).go();
}
