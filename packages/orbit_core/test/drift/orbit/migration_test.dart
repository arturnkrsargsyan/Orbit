import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/infrastructure/database/change_tracking.dart';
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
    2: '9e10299b9afb04a8274b384e37b3f58160c59e89518d29acc0bb52e4ec69f4fc',
    3: '7f24dff053a74e7fd2e044e73cd98d28559891bdd8110f7176af10d1b8a828c1',
    4: '6289703a70621ec90a26b5ef7a3e89b7132947c4e819c7d7b2f1a67f455ee904',
    5: 'c7b9b3937c290d3ac728d9610feadbe2053b12c3d5507fcd63fbec72dc7bacd3',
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

  test('v1 to v2 keeps tags, their links and their change tracking, and '
      'takes group tags', () async {
    final schema = await verifier.schemaAt(1);
    final raw = schema.rawDatabase;
    // Opens lazily: nothing runs on it until the first query below.
    final db = OrbitDatabase(schema.newConnection());
    addTearDown(db.close);
    // The saved schema has only the tables: add the triggers a v1 app made
    // on create, as on a real phone.
    for (final statement in ChangeTracking.createStatements([db.tags])) {
      raw.execute(statement);
    }
    const stamp = "1, 1, '0001', 'phone'";
    raw
      ..execute(
        'INSERT INTO people (created_at, updated_at, hlc, device_id, id, '
        "name, closeness) VALUES ($stamp, 'p1', 'Anna', 7)",
      )
      ..execute(
        'INSERT INTO tags (created_at, updated_at, hlc, device_id, id, '
        "label, kind) VALUES ($stamp, 't1', 'friend', 'role')",
      )
      ..execute(
        'INSERT INTO person_tags (created_at, updated_at, hlc, device_id, '
        "person_id, tag_id) VALUES ($stamp, 'p1', 't1')",
      );

    await verifier.migrateAndValidate(db, db.schemaVersion);

    final tag = await db.select(db.tags).getSingle();
    expect((tag.id, tag.label, tag.kind), ('t1', 'friend', TagKind.role));
    expect(tag.changeSeq, 1, reason: 'the row keeps its place in sync');
    expect(await db.select(db.personTags).get(), hasLength(1));

    await db.customStatement(
      'INSERT INTO tags (created_at, updated_at, hlc, device_id, id, '
      "label, kind) VALUES ($stamp, 't2', 'LLL', 'group')",
    );
    final group = await (db.select(
      db.tags,
    )..where((t) => t.id.equals('t2'))).getSingle();
    expect(group.kind, TagKind.group);
    expect(group.changeSeq, 2, reason: 'the insert trigger is back');
  });

  test('v2 to v3 keeps tags, unplaced', () async {
    final schema = await verifier.schemaAt(2);
    final db = OrbitDatabase(schema.newConnection());
    addTearDown(db.close);
    schema.rawDatabase.execute(
      'INSERT INTO tags (created_at, updated_at, hlc, device_id, id, label, '
      "kind) VALUES (1, 1, '0001', 'phone', 'g1', 'LLL', 'group')",
    );

    await verifier.migrateAndValidate(db, db.schemaVersion);

    final tag = await db.select(db.tags).getSingle();
    expect((tag.id, tag.label, tag.kind), ('g1', 'LLL', TagKind.group));
    expect(tag.position, isNull);
  });

  test('v4 to v5 keeps people and tags, takes appearance tags, and numbers '
      'photos for sync', () async {
    final schema = await verifier.schemaAt(4);
    final raw = schema.rawDatabase;
    final db = OrbitDatabase(schema.newConnection());
    addTearDown(db.close);
    for (final statement in ChangeTracking.createStatements([
      db.people,
      db.tags,
      db.personTags,
    ])) {
      raw.execute(statement);
    }
    const stamp = "1, 1, '0001', 'phone'";
    raw
      ..execute(
        'INSERT INTO people (created_at, updated_at, hlc, device_id, id, '
        "name, closeness) VALUES ($stamp, 'p1', 'Anna', 7)",
      )
      ..execute(
        'INSERT INTO tags (created_at, updated_at, hlc, device_id, id, '
        "label, kind, position) VALUES ($stamp, 't1', 'LLL', 'group', 3)",
      )
      ..execute(
        'INSERT INTO tags (created_at, updated_at, hlc, device_id, id, '
        "label, kind, mutual) VALUES ($stamp, 't2', 'friend', 'relation', 1)",
      )
      ..execute(
        'INSERT INTO person_tags (created_at, updated_at, hlc, device_id, '
        "person_id, tag_id) VALUES ($stamp, 'p1', 't1')",
      );

    await verifier.migrateAndValidate(db, db.schemaVersion);

    final person = await db.select(db.people).getSingle();
    expect((person.name, person.changeSeq), ('Anna', 1));
    final tags = {for (final t in await db.select(db.tags).get()) t.id: t};
    expect(tags['t1']!.position, 3);
    expect(tags['t2']!.mutual, isTrue);
    expect(tags['t2']!.changeSeq, 3, reason: 'the row keeps its place');
    expect(await db.select(db.personTags).get(), hasLength(1));

    await db.customStatement(
      'INSERT INTO tags (created_at, updated_at, hlc, device_id, id, '
      "label, kind) VALUES ($stamp, 't3', 'tall', 'appearance')",
    );
    await db.customStatement(
      'INSERT INTO person_photos (created_at, updated_at, hlc, device_id, '
      "person_id, photo) VALUES ($stamp, 'p1', 'AAAA')",
    );
    final photo = await db.select(db.personPhotos).getSingle();
    expect(photo.changeSeq, 6, reason: 'the new table is tracked too');
    await db.customStatement(
      "UPDATE person_photos SET photo = NULL, hlc = '0002'",
    );
    expect((await db.select(db.personPhotos).getSingle()).changeSeq, 7);
  });
}
