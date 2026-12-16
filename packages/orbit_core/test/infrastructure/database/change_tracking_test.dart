import 'package:drift/drift.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:test/test.dart';

import '../repositories/harness.dart';

void main() {
  late Harness h;

  setUp(() => h = Harness());
  tearDown(() => h.close());

  Future<int> seqOf(String table, String id) async =>
      (await h.db
              .customSelect(
                'SELECT change_seq FROM "$table" WHERE id = ?',
                variables: [Variable(id)],
              )
              .getSingle())
          .read<int>('change_seq');

  Future<int> counter() async =>
      (await h.db.customSelect('SELECT value FROM change_counter').getSingle())
          .read<int>('value');

  test('every write takes the next number', () async {
    final anna = await h.person('Anna');
    final ben = await h.person('Ben');
    final annaFirst = await seqOf('people', anna.id);
    final benFirst = await seqOf('people', ben.id);
    expect(annaFirst, greaterThan(0));
    expect(benFirst, greaterThan(annaFirst));

    (await h.people.update(
      anna.id,
      PersonInput(name: 'Anna K', closeness: Score(6)),
    )).orThrow();
    expect(await seqOf('people', anna.id), greaterThan(benFirst));
    // Ben wasn't touched.
    expect(await seqOf('people', ben.id), benFirst);
    expect(await counter(), await seqOf('people', anna.id));
  });

  test('links are numbered too', () async {
    final friend = await h.tag(TagKind.role, 'friend');
    final anna = await h.person('Anna', tagIds: {friend.id});
    final row = await h.db
        .customSelect(
          'SELECT change_seq FROM person_tags WHERE person_id = ?',
          variables: [Variable(anna.id)],
        )
        .getSingle();
    expect(row.read<int>('change_seq'), greaterThan(0));
  });

  test('merged rows are numbered here; ones already had are not', () async {
    final other = Harness(deviceId: 'other');
    addTearDown(other.close);
    final anna = await other.person('Anna');
    final export = (await other.backup.export()).orThrow();
    final contents = (await h.backup.open(export)).orThrow();

    final mine = await h.person('Mine');
    (await h.backup.merge(contents)).orThrow();
    final merged = await seqOf('people', anna.id);
    expect(merged, greaterThan(await seqOf('people', mine.id)));

    // The same again: nothing newer, nothing rewritten.
    (await h.backup.merge(contents)).orThrow();
    expect(await seqOf('people', anna.id), merged);
  });

  test('backups leave change_seq out', () async {
    await h.person('Anna');
    final export = (await h.backup.export()).orThrow();
    final contents = (await h.backup.open(export)).orThrow();
    for (final rows in contents.records.values) {
      for (final row in rows) {
        expect(row.keys, isNot(contains('change_seq')));
      }
    }
  });

  test('clearing data forgets what peers sent, not the count', () async {
    await h.person('Anna');
    await h.db
        .into(h.db.syncPeers)
        .insert(
          SyncPeersCompanion.insert(
            deviceId: 'laptop',
            receivedUpTo: const Value(42),
          ),
        );
    final before = await counter();
    (await h.reset.clearAll()).orThrow();

    final peer = await h.db.select(h.db.syncPeers).getSingle();
    expect(peer.receivedUpTo, 0);
    final ben = await h.person('Ben');
    expect(await seqOf('people', ben.id), greaterThan(before));
  });
}
