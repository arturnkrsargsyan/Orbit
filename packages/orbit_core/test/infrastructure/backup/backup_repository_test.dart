import 'dart:typed_data';

import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/backup/backup_codec.dart';
import 'package:test/test.dart';

import '../repositories/harness.dart';

void main() {
  // Two installations: the one that exports and the one that imports.
  late Harness phone;
  late Harness laptop;

  setUp(() {
    phone = Harness(deviceId: 'phone');
    laptop = Harness(deviceId: 'laptop');
  });
  tearDown(() async {
    await phone.close();
    await laptop.close();
  });

  final moment = LocalMoment.fromLocal(
    DateTime(2026, 12, 10, 18),
    const Duration(hours: 4),
  );

  /// Anna (a friend) and Ben, Anna is Ben's teacher, one talk with both
  /// and a mood after it: 2 people, 2 tags, 1 relation, 1 interaction,
  /// 1 mood.
  Future<Person> fill(Harness h) async {
    final friend = await h.tag(TagKind.role, 'friend');
    final teacher = await h.tag(TagKind.relation, 'teacher');
    final anna = await h.person('Anna', tagIds: {friend.id});
    final ben = await h.person('Ben');
    (await h.relations.create(
      RelationInput(
        fromPersonId: anna.id,
        toPersonId: ben.id,
        labelTagId: teacher.id,
      ),
    )).orThrow();
    (await h.interactions.create(
      InteractionInput(
        moment: moment,
        participantIds: {anna.id, ben.id},
        doDifferently: 'Listen more',
        moodAfter: MoodAfterInput(score: Score(8)),
      ),
    )).orThrow();
    return anna;
  }

  Future<BackupContents> carry(
    Harness from,
    Harness to, {
    String? password,
  }) async {
    final bytes = (await from.backup.export(password: password)).orThrow();
    return (await to.backup.open(bytes, password: password)).orThrow();
  }

  Future<MergeSummary> sync(Harness from, Harness to) async =>
      (await to.backup.merge(await carry(from, to))).orThrow();

  Future<List<Person>> peopleOf(Harness h) =>
      h.people.watchAll(includeArchived: true).firstValue();

  test('a backup restores everything into an empty app', () async {
    await fill(phone);

    final contents = await carry(phone, laptop);
    expect(
      contents.preview.counts,
      const BackupCounts(
        moods: 1,
        people: 2,
        interactions: 1,
        relations: 1,
        plans: 0,
        tags: 2,
      ),
    );
    expect(contents.preview.fromThisDevice, isFalse);
    expect(contents.preview.protected, isFalse);
    expect(contents.preview.exportedAt, phone.clock.nowUtc());

    final summary = (await laptop.backup.merge(contents)).orThrow();
    expect(summary, const MergeSummary(added: 7, updated: 0, alreadyHad: 0));

    final people = await peopleOf(laptop);
    final anna = people.firstWhere((p) => p.name == 'Anna');
    expect(people.map((p) => p.name), unorderedEquals(['Anna', 'Ben']));
    expect(anna.tags.single.label, 'friend');
    final relation = (await laptop.relations.watchAll().firstValue()).single;
    expect(relation.label.label, 'teacher');
    final talk = (await laptop.interactions.watchAll().firstValue()).single;
    expect(talk.participantIds, hasLength(2));
    expect(talk.doDifferently, 'Listen more');
    final mood = (await laptop.moods.watchAll().firstValue()).single;
    expect(mood.score, Score(8));
    expect(mood.interactionId, talk.id);
  });

  test('photos come back, protected or not', () async {
    final photo = Uint8List.fromList([for (var i = 0; i < 300; i++) i % 256]);
    final anna = (await phone.people.create(
      PersonInput(name: 'Anna', closeness: Score(5), photo: PhotoSet(photo)),
    )).orThrow();
    final contents = await carry(phone, laptop, password: 'secret');
    (await laptop.backup.merge(contents)).orThrow();
    expect((await laptop.people.loadPhoto(anna.id)).orThrow(), photo);

    // On the same device: export, clear, import.
    final own = await carry(phone, phone);
    (await phone.reset.clearAll()).orThrow();
    expect(await phone.people.watchPhotoVersions().firstValue(), isEmpty);
    (await phone.backup.merge(own)).orThrow();
    expect((await phone.people.loadPhoto(anna.id)).orThrow(), photo);
  });

  test('importing the same backup twice changes nothing', () async {
    await fill(phone);
    final bytes = (await phone.backup.export()).orThrow();
    Future<MergeSummary> import() async =>
        (await laptop.backup.merge((await laptop.backup.open(bytes)).orThrow()))
            .orThrow();

    await import();
    final again = await import();
    expect(again, const MergeSummary(added: 0, updated: 0, alreadyHad: 7));
    expect(await peopleOf(laptop), hasLength(2));
  });

  test('a backup opens on the device that made it', () async {
    await fill(phone);
    final contents = await carry(phone, phone);
    expect(contents.preview.fromThisDevice, isTrue);
    final summary = (await phone.backup.merge(contents)).orThrow();
    expect(summary.added + summary.updated, 0);
  });

  group('the newer edit wins', () {
    test('a later edit in the backup replaces an older one here', () async {
      final anna = await fill(phone);
      await sync(phone, laptop);

      laptop.clock.advance(const Duration(hours: 1));
      (await laptop.people.update(
        anna.id,
        PersonInput(name: 'Anna K', closeness: Score(9)),
      )).orThrow();

      final summary = await sync(laptop, phone);
      expect(summary.updated, 1);
      final merged = (await peopleOf(phone)).firstWhere((p) => p.id == anna.id);
      expect(merged.name, 'Anna K');
      expect(merged.closeness, Score(9));
    });

    test('an older backup doesn’t undo a newer edit here', () async {
      final anna = await fill(phone);
      final old = (await phone.backup.export()).orThrow();

      phone.clock.advance(const Duration(hours: 1));
      (await phone.people.update(
        anna.id,
        PersonInput(name: 'Anna K', closeness: Score(9)),
      )).orThrow();

      final summary = (await phone.backup.merge(
        (await phone.backup.open(old)).orThrow(),
      )).orThrow();
      expect(summary.updated, 0);
      final kept = (await peopleOf(phone)).firstWhere((p) => p.id == anna.id);
      expect(kept.name, 'Anna K');
    });

    test(
      'edits after an import order after it, even with a clock behind',
      () async {
        // The phone's clock runs a day ahead of the laptop's.
        phone.clock.advance(const Duration(days: 1));
        final anna = await fill(phone);
        await sync(phone, laptop);

        (await laptop.people.update(
          anna.id,
          PersonInput(name: 'Anna K', closeness: Score(5)),
        )).orThrow();
        await sync(laptop, phone);

        final merged = (await peopleOf(phone))
            .firstWhere((p) => p.id == anna.id);
        expect(merged.name, 'Anna K');
      },
    );
  });

  test('deletes carry over', () async {
    await fill(phone);
    await sync(phone, laptop);

    phone.clock.advance(const Duration(hours: 1));
    final mood = (await phone.moods.watchAll().firstValue()).single;
    (await phone.moods.delete(mood.id)).orThrow();

    final contents = await carry(phone, laptop);
    expect(contents.preview.counts.moods, 0);
    final summary = (await laptop.backup.merge(contents)).orThrow();
    expect(summary.updated, 1);
    expect(await laptop.moods.watchAll().firstValue(), isEmpty);
  });

  group('password', () {
    test('a protected backup opens with its password', () async {
      await fill(phone);
      final contents = await carry(phone, laptop, password: 'orbit rocks');
      expect(contents.preview.protected, isTrue);
      final summary = (await laptop.backup.merge(contents)).orThrow();
      expect(summary.added, 7);
    });

    test('without the password it asks for one', () async {
      await fill(phone);
      final bytes = (await phone.backup.export(password: 'secret')).orThrow();
      final failure = (await laptop.backup.open(bytes)).failure();
      expect(failure, isA<PasswordNeededFailure>());
    });

    test('a wrong password doesn’t open it', () async {
      await fill(phone);
      final bytes = (await phone.backup.export(password: 'secret')).orThrow();
      final failure = (await laptop.backup.open(
        bytes,
        password: 'Secret',
      )).failure();
      expect(failure, isA<WrongPasswordFailure>());
    });

    test('the records aren’t readable inside a protected file', () async {
      await fill(phone);
      final bytes = (await phone.backup.export(password: 'secret')).orThrow();
      expect(String.fromCharCodes(bytes), isNot(contains('Listen more')));
    });

    test('an empty password is refused', () async {
      final failure = (await phone.backup.export(password: '')).failure();
      expect(failure, isA<ValidationFailure>());
    });
  });

  group('not a backup', () {
    test('random bytes', () async {
      final failure = (await laptop.backup.open(
        Uint8List.fromList(List.generate(100, (i) => i)),
      )).failure();
      expect(failure, isA<InvalidBackupFailure>());
    });

    test('made by a newer Orbit', () async {
      final bytes = await BackupCodec.encode(
        const BackupPayload(
          schemaVersion: 99,
          exportedAt: 0,
          deviceId: 'future',
          records: {},
        ),
      );
      final failure = (await laptop.backup.open(bytes)).failure();
      expect(
        failure,
        isA<InvalidBackupFailure>().having(
          (f) => f.fromNewerApp,
          'fromNewerApp',
          isTrue,
        ),
      );
    });

    test('records that don’t fit together merge nothing', () async {
      // A person tag pointing at a person who isn't there.
      final bytes = await BackupCodec.encode(
        const BackupPayload(
          schemaVersion: 1,
          exportedAt: 0,
          deviceId: 'broken',
          records: {
            'people': [
              {
                'id': 'p1',
                'name': 'Anna',
                'closeness': 5,
                'created_at': 0,
                'updated_at': 0,
                'hlc': '000000000000001-00000-broken',
                'device_id': 'broken',
              },
            ],
            'person_tags': [
              {
                'person_id': 'p1',
                'tag_id': 'missing',
                'created_at': 0,
                'updated_at': 0,
                'hlc': '000000000000001-00000-broken',
                'device_id': 'broken',
              },
            ],
          },
        ),
      );
      final contents = (await laptop.backup.open(bytes)).orThrow();
      final failure = (await laptop.backup.merge(contents)).failure();
      expect(failure, isA<InvalidBackupFailure>());
      expect(await peopleOf(laptop), isEmpty);
    });
  });

  group('status', () {
    Future<BackupStatus> statusOf(Harness h) =>
        h.backup.watchStatus().firstValue();

    test('counts from the first use until the first backup', () async {
      final first = phone.clock.nowUtc();
      final status = await statusOf(phone);
      expect(status.lastExport, isNull);
      expect(status.firstUsedAt, first);

      // The first use stays put when asked again later.
      phone.clock.advance(const Duration(days: 3));
      expect((await statusOf(phone)).firstUsedAt, first);
    });

    test('remembers when a backup last left the app', () async {
      (await phone.backup.recordExport()).orThrow();
      expect((await statusOf(phone)).lastExport, phone.clock.nowUtc());
    });

    test('a snooze is kept and the watch follows changes', () async {
      final seen = <BackupStatus>[];
      final subscription = phone.backup.watchStatus().listen(
        (result) => seen.add(result.orThrow()),
      );
      addTearDown(subscription.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      (await phone.backup.snoozeReminder()).orThrow();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(seen.last.snoozedAt, phone.clock.nowUtc());
    });
  });
}
