import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:test/test.dart';

import 'database_helpers.dart';

final Matcher rejected = throwsA(isA<Exception>());

void main() {
  late OrbitDatabase db;

  setUp(() => db = OrbitDatabase.inMemory());
  tearDown(() => db.close());

  test('a busy database is waited for, not failed', () async {
    final row = await db.customSelect('PRAGMA busy_timeout').getSingle();
    expect(row.data.values.single, OrbitDatabase.busyWaitMillis);
  });

  group('people rules', () {
    test('accepts a minimal person', () async {
      await insertPerson(db);
      final people = await db.select(db.people).get();
      expect(people.single.name, 'Anna');
    });

    test('closeness and desired closeness must be 1–10', () async {
      await expectLater(insertPerson(db, closeness: 0), rejected);
      await expectLater(insertPerson(db, closeness: 11), rejected);
      await expectLater(
        insertPerson(
          db,
          extraColumns: ', desired_closeness',
          extraValues: ', 11',
        ),
        rejected,
      );
    });

    test('name must not be blank', () async {
      await expectLater(insertPerson(db, name: '   '), rejected);
    });

    test(
      'birthday: a month or a year alone is fine, a day needs a month',
      () async {
        await insertPerson(
          db,
          extraColumns: ', birth_day, birth_month',
          extraValues: ', 14, 3',
        );
        await insertPerson(
          db,
          id: 'month',
          extraColumns: ', birth_month',
          extraValues: ', 3',
        );
        await insertPerson(
          db,
          id: 'year',
          extraColumns: ', birth_year',
          extraValues: ', 1990',
        );
        await expectLater(
          insertPerson(
            db,
            id: 'p2',
            extraColumns: ', birth_day',
            extraValues: ', 14',
          ),
          rejected,
        );
        await expectLater(
          insertPerson(
            db,
            id: 'p3',
            extraColumns: ', birth_day, birth_year',
            extraValues: ', 14, 1990',
          ),
          rejected,
        );
        await expectLater(
          insertPerson(
            db,
            id: 'p4',
            extraColumns: ', birth_day, birth_month',
            extraValues: ', 32, 1',
          ),
          rejected,
        );
      },
    );

    test('date met: year alone is fine, a day needs a month', () async {
      await insertPerson(db, extraColumns: ', met_year', extraValues: ', 2019');
      await insertPerson(
        db,
        id: 'p2',
        extraColumns: ', met_month, met_year',
        extraValues: ', 6, 2019',
      );
      await expectLater(
        insertPerson(
          db,
          id: 'p3',
          extraColumns: ', met_day',
          extraValues: ', 5',
        ),
        rejected,
      );
    });
  });

  group('tags', () {
    test('every TagKind is accepted and stored by name', () async {
      for (final kind in TagKind.values) {
        await insertTag(db, id: kind.name, kind: kind.name);
      }
      final tags = await db.select(db.tags).get();
      expect(tags.map((t) => t.kind), unorderedEquals(TagKind.values));
    });

    test('unknown kinds are rejected', () async {
      await expectLater(insertTag(db, kind: 'colour'), rejected);
    });
  });

  group('foreign keys', () {
    test(
      'a link may be written before its person inside a transaction',
      () async {
        await db.transaction(() async {
          await db.customStatement(
            'INSERT INTO person_tags (person_id, tag_id, $syncColumns) '
            "VALUES ('p1', 't1', $syncValues)",
          );
          await insertTag(db);
          await insertPerson(db);
        });
        expect(await db.select(db.personTags).get(), hasLength(1));
      },
    );

    test(
      'a link to a missing person fails when the transaction ends',
      () async {
        await insertTag(db);
        await expectLater(
          db.transaction(
            () => db.customStatement(
              'INSERT INTO person_tags (person_id, tag_id, $syncColumns) '
              "VALUES ('missing', 't1', $syncValues)",
            ),
          ),
          rejected,
        );
      },
    );

    test('a relation cannot point a person at themselves', () async {
      await insertPerson(db);
      await insertTag(db, kind: 'relation', label: 'teacher');
      await expectLater(
        db.customStatement(
          'INSERT INTO relations '
          '(id, from_person_id, to_person_id, label_tag_id, $syncColumns) '
          "VALUES ('r1', 'p1', 'p1', 't1', $syncValues)",
        ),
        rejected,
      );
    });
  });

  group('latestHlc', () {
    test('is null for an empty database', () async {
      expect(await db.latestHlc(), isNull);
    });

    test('finds the newest value across tables', () async {
      await insertPerson(db);
      await db.customStatement(
        'INSERT INTO tags (id, label, kind, $syncColumns) '
        "VALUES ('t9', 'calm', 'mood', 1, 1, '000000000000009-00002-x', 'x')",
      );
      expect(await db.latestHlc(), '000000000000009-00002-x');
    });
  });

  test('local tables are not synced', () {
    const local = {'settings', 'change_counter', 'sync_peers'};
    expect(
      db.syncedTables.map((t) => t.actualTableName),
      isNot(anyOf([for (final name in local) contains(name)])),
    );
    expect(db.syncedTables, hasLength(db.allTables.length - local.length));
  });

  test('interaction offset is limited to real UTC offsets', () async {
    await expectLater(
      db
          .into(db.interactions)
          .insert(
            InteractionsCompanion.insert(
              id: 'i1',
              occurredAt: 1,
              utcOffsetMinutes: 2000,
              type: .call,
              createdAt: 1,
              updatedAt: 1,
              hlc: 'h',
              deviceId: 'd',
            ),
          ),
      rejected,
    );
  });
}
