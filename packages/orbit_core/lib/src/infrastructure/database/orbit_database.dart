import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:orbit_core/src/domain/interactions/interaction_type.dart';
import 'package:orbit_core/src/domain/plans/plan_status.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/infrastructure/database/change_tracking.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.steps.dart';
import 'package:orbit_core/src/infrastructure/database/tables/change_counter.dart';
import 'package:orbit_core/src/infrastructure/database/tables/interactions.dart';
import 'package:orbit_core/src/infrastructure/database/tables/links.dart';
import 'package:orbit_core/src/infrastructure/database/tables/mood_entries.dart';
import 'package:orbit_core/src/infrastructure/database/tables/people.dart';
import 'package:orbit_core/src/infrastructure/database/tables/person_photos.dart';
import 'package:orbit_core/src/infrastructure/database/tables/plans.dart';
import 'package:orbit_core/src/infrastructure/database/tables/relations.dart';
import 'package:orbit_core/src/infrastructure/database/tables/settings_entries.dart';
import 'package:orbit_core/src/infrastructure/database/tables/sync_metadata.dart';
import 'package:orbit_core/src/infrastructure/database/tables/sync_peers.dart';
import 'package:orbit_core/src/infrastructure/database/tables/tags.dart';

part 'orbit_database.g.dart';

/// Orbit's local SQLite database (plain, not encrypted; vault: D003).
@DriftDatabase(
  tables: [
    People,
    PersonPhotos,
    Tags,
    PersonTags,
    Interactions,
    InteractionParticipants,
    InteractionTags,
    MoodEntries,
    MoodTags,
    Relations,
    Plans,
    PlanPeople,
    SettingsEntries,
    ChangeCounter,
    SyncPeers,
  ],
)
class OrbitDatabase extends _$OrbitDatabase {
  OrbitDatabase(super.executor);

  /// Opens (or creates) the database file, running queries on a background
  /// isolate.
  factory OrbitDatabase.open(File file) =>
      OrbitDatabase(NativeDatabase.createInBackground(file));

  /// A fresh database in memory, for tests.
  factory OrbitDatabase.inMemory() => OrbitDatabase(NativeDatabase.memory());

  /// How long a write waits for another connection's: a mood save takes
  /// milliseconds, so this only matters if something is badly stuck.
  static const int busyWaitMillis = 5000;

  /// v2 (vault: D048 People groups): tags may be of kind `group`.
  /// v3 (vault: D049 Managing tags): tags have your order, `position`.
  /// v4 (vault: D050 Both-ways connections): tags have `mutual`.
  /// v5 (vault: D058, D059): tags may be of kind `appearance`, and people
  /// have a photo.
  /// v6 (vault: D061): a birthday may be just a month or just a year.
  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      for (final statement in ChangeTracking.createStatements(syncedTables)) {
        await customStatement(statement);
      }
    },
    // Each step works on the tables as they were at its version (saved by
    // `make-migrations`), so later changes can't break an older step.
    onUpgrade: stepByStep(
      // SQLite can't change a column's check in place: rebuild `tags` with
      // the new list of kinds. Drift copies every row and puts the index
      // and the change_seq triggers back.
      from1To2: (m, schema) => m.alterTable(TableMigration(schema.tags)),
      // A new nullable column: existing tags simply have no place yet.
      from2To3: (m, schema) => m.addColumn(schema.tags, schema.tags.position),
      // Null is one way: every existing label stays as it reads now.
      from3To4: (m, schema) => m.addColumn(schema.tags, schema.tags.mutual),
      from4To5: (m, schema) async {
        // The new kind needs the check rebuilt, as in v2.
        await m.alterTable(TableMigration(schema.tags));
        await m.createTable(schema.personPhotos);
        for (final statement in ChangeTracking.triggers(
          schema.personPhotos.actualTableName,
        )) {
          await customStatement(statement);
        }
      },
      // A looser check on the birthday, so `people` is rebuilt like `tags`
      // in v2. The old rule was stricter: every saved birthday still fits.
      from5To6: (m, schema) => m.alterTable(TableMigration(schema.people)),
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Temporary tables in memory: mobile temp folders are not reliable.
      await customStatement('PRAGMA temp_store = MEMORY');
      // The app and the widget's background process can both have the file
      // open (vault: D043): wait for the other's write instead of failing.
      await customStatement('PRAGMA busy_timeout = $busyWaitMillis');
    },
  );

  /// Every table that syncs (has the [SyncMetadata] columns).
  Iterable<TableInfo<Table, Object?>> get syncedTables => [
    for (final table in allTables)
      if (table is SyncMetadata) table,
  ];

  /// The newest HLC stored in any synced table, as text; `null` when empty.
  /// Seeds this device's [HlcClock] at start-up.
  Future<String?> latestHlc() async {
    final perTable = syncedTables
        .map((t) => 'SELECT MAX(hlc) AS hlc FROM "${t.actualTableName}"')
        .join(' UNION ALL ');
    final row = await customSelect('SELECT MAX(hlc) AS hlc FROM ($perTable)')
        .getSingle();
    return row.readNullable<String>('hlc');
  }
}
