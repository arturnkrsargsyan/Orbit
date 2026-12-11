import 'package:drift_dev/api/migrations_native.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:test/test.dart';

import 'generated/schema.dart';

/// Checks that every saved schema version migrates to the current one and
/// that the database the code creates matches the saved schema.
///
/// After changing a table: bump `schemaVersion`, write the migration, then
/// run `dart run drift_dev make-migrations` to save the new schema.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('a new database matches the saved schema', () async {
    final db = OrbitDatabase.inMemory();
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, GeneratedHelper.versions.last);
  });

  for (final from in GeneratedHelper.versions) {
    test('migrates from v$from to the current version', () async {
      final connection = await verifier.startAt(from);
      final db = OrbitDatabase(connection);
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, db.schemaVersion);
    });
  }
}
