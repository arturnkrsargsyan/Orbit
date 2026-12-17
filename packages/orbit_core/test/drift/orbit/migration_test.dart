import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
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

  // The schemas real databases were made with never change (vault: D036):
  // rewriting one in place would skip the migration those databases need.
  // A saved schema's fingerprint, with line endings as LF.
  const frozenSchemas = {
    1: '1034b3456a302da137a2cafcd6fdef57de73e4a8a2b8a880dbfb90d5b9e1a433',
  };

  for (final MapEntry(key: version, value: fingerprint)
      in frozenSchemas.entries) {
    test('saved schema v$version is unchanged', () async {
      final file = File('drift_schemas/orbit/drift_schema_v$version.json');
      final text = file.readAsStringSync().replaceAll('\r\n', '\n');
      final hash = await Sha256().hash(utf8.encode(text));
      final hex = hash.bytes
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      expect(
        hex,
        fingerprint,
        reason:
            'v$version is in use on real devices: change tables through a '
            'new version and a migration instead.',
      );
    });
  }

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
