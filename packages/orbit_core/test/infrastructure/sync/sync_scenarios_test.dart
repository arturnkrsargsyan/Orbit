import 'dart:convert';
import 'dart:typed_data';

import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import '../repositories/harness.dart';

/// Whole syncs between two or three in-memory devices (vault: D040), each
/// message carried as JSON, as the connection will (Stage 15).
void main() {
  final devices = <Harness>[];
  Harness device(String id) => Harness(deviceId: id)..also(devices.add);
  tearDown(() async {
    for (final h in devices) {
      await h.close();
    }
    devices.clear();
  });

  List<SyncMessage> carry(List<SyncMessage> messages) => [
    for (final message in messages)
      SyncMessage.fromJson(
        jsonDecode(jsonEncode(message.toJson())) as Map<String, Object?>,
      ),
  ];

  /// One two-way sync: hellos, both sides' changes, both merges, both acks.
  Future<({MergeSummary toA, MergeSummary toB})> sync(
    Harness a,
    Harness b,
  ) async {
    final aHello = (await a.sync.hello(
      peerId: b.deviceId,
      deviceName: a.deviceId,
    )).orThrow();
    final bHello = (await b.sync.hello(
      peerId: a.deviceId,
      deviceName: b.deviceId,
    )).orThrow();
    // Both gather before either merges, as over a real connection.
    final fromA = carry((await a.sync.changesFor(bHello)).orThrow());
    final fromB = carry((await b.sync.changesFor(aHello)).orThrow());
    final atB = (await b.sync.receive(aHello, fromA)).orThrow();
    final atA = (await a.sync.receive(bHello, fromB)).orThrow();
    (await a.sync.acknowledged(bHello, atB.ack)).orThrow();
    (await b.sync.acknowledged(aHello, atA.ack)).orThrow();
    return (toA: atA.summary, toB: atB.summary);
  }

  Future<List<String>> names(Harness h) async =>
      [for (final p in await h.people.watchAll().firstValue()) p.name]..sort();

  Future<Person> personNamed(Harness h, String name) async =>
      (await h.people.watchAll().firstValue()).singleWhere(
        (p) => p.name == name,
      );

  final evening = LocalMoment.fromLocal(
    DateTime(2026, 12, 11, 18),
    const Duration(hours: 4),
  );

  test('a first full sync, then small ones, then quiet', () async {
    final phone = device('phone');
    final pc = device('pc');
    await phone.person('Anna');
    (await phone.moods.create(MoodInput(moment: evening, score: Score(7))))
        .orThrow();
    await pc.person('Ben');

    final first = await sync(phone, pc);
    // The PC gets Anna and the mood; the phone gets Ben.
    expect((first.toA.added, first.toB.added), (1, 2));
    expect(await names(phone), ['Anna', 'Ben']);
    expect(await names(pc), ['Anna', 'Ben']);
    expect(await pc.moods.watchAll().firstValue(), hasLength(1));

    await pc.person('Cleo');
    final second = await sync(phone, pc);
    expect(second.toA.added, 1);
    expect(await names(phone), ['Anna', 'Ben', 'Cleo']);

    // What each just received comes back once, already known, and then
    // nothing moves at all.
    final echo = await sync(phone, pc);
    expect((echo.toA.added, echo.toA.updated), (0, 0));
    expect((echo.toB.added, echo.toB.updated), (0, 0));
    final quiet = await sync(phone, pc);
    expect(
      (quiet.toA.alreadyHad, quiet.toB.alreadyHad, quiet.toA.added),
      (0, 0, 0),
    );
  });

  test('both edit the same person: the later edit wins on both', () async {
    final phone = device('phone');
    final pc = device('pc');
    final anna = await phone.person('Anna');
    await sync(phone, pc);

    (await phone.people.update(
      anna.id,
      PersonInput(name: 'Anna (phone)', closeness: Score(5)),
    )).orThrow();
    pc.clock.advance(const Duration(minutes: 1));
    (await pc.people.update(
      anna.id,
      PersonInput(name: 'Anna (pc)', closeness: Score(5)),
    )).orThrow();

    await sync(phone, pc);
    expect(await names(phone), ['Anna (pc)']);
    expect(await names(pc), ['Anna (pc)']);
  });

  test('a link edit and a record edit both survive', () async {
    final phone = device('phone');
    final pc = device('pc');
    final friend = await phone.tag(TagKind.role, 'friend');
    final anna = await phone.person('Anna', tagIds: {friend.id});
    await sync(phone, pc);

    // The phone takes the tag off; the PC renames her, keeping the tag.
    (await phone.people.update(
      anna.id,
      PersonInput(name: 'Anna', closeness: Score(5)),
    )).orThrow();
    pc.clock.advance(const Duration(minutes: 1));
    (await pc.people.update(
      anna.id,
      PersonInput(name: 'Anna K', closeness: Score(5), tagIds: {friend.id}),
    )).orThrow();

    await sync(phone, pc);
    for (final h in [phone, pc]) {
      final synced = await personNamed(h, 'Anna K');
      expect(synced.tags, isEmpty);
    }
  });

  test('a delete travels as a tombstone', () async {
    final phone = device('phone');
    final pc = device('pc');
    final mood = (await phone.moods.create(
      MoodInput(moment: evening, score: Score(3)),
    )).orThrow();
    await sync(phone, pc);
    expect(await pc.moods.watchAll().firstValue(), hasLength(1));

    (await pc.moods.delete(mood.id)).orThrow();
    await sync(phone, pc);
    expect(await phone.moods.watchAll().firstValue(), isEmpty);
  });

  test('a sync cut short is simply done again', () async {
    final phone = device('phone');
    final pc = device('pc');
    await phone.person('Anna');
    final toPc = (await phone.sync.hello(
      peerId: 'pc',
      deviceName: 'Phone',
    )).orThrow();
    final toPhone = (await pc.sync.hello(
      peerId: 'phone',
      deviceName: 'PC',
    )).orThrow();
    final sent = (await phone.sync.changesFor(toPhone)).orThrow();
    // The connection drops before the end.
    expect(
      (await pc.sync.receive(
        toPc,
        sent.take(sent.length - 1).toList(),
      )).isLeft(),
      isTrue,
    );
    expect(await names(pc), isEmpty);

    await sync(phone, pc);
    expect(await names(pc), ['Anna']);
  });

  test('a backup merged on one device is passed on to the other', () async {
    final phone = device('phone');
    final pc = device('pc');
    // An old tablet's backup: its records are older than anything synced.
    final tablet = device('tablet')..clock.setNow(DateTime.utc(2025, 3, 1, 9));
    await tablet.person('Old friend');
    final backup = (await tablet.backup.export()).orThrow();

    await phone.person('Anna');
    await sync(phone, pc);
    final contents = (await phone.backup.open(backup)).orThrow();
    (await phone.backup.merge(contents)).orThrow();

    await sync(phone, pc);
    expect(await names(pc), ['Anna', 'Old friend']);
  });

  test('two phones meet through the PC', () async {
    final pc = device('pc');
    final mine = device('my-phone');
    final work = device('work-phone');
    // The work phone's person is the oldest change of all.
    work.clock.advance(const Duration(minutes: -30));
    await work.person('Colleague');
    await mine.person('Anna');

    await sync(mine, pc);
    await sync(work, pc);
    await sync(mine, pc);
    expect(await names(mine), ['Anna', 'Colleague']);
    expect(await names(work), ['Anna', 'Colleague']);
  });

  test('a photo goes over, its removal comes back', () async {
    final phone = device('phone');
    final pc = device('pc');
    final photo = Uint8List.fromList([for (var i = 0; i < 300; i++) i % 256]);
    PersonInput anna(PhotoEdit edit) =>
        PersonInput(name: 'Anna', closeness: Score(5), photo: edit);
    final id = (await phone.people.create(anna(PhotoSet(photo)))).orThrow().id;
    await sync(phone, pc);
    expect((await pc.people.loadPhoto(id)).orThrow(), photo);

    pc.clock.advance(const Duration(minutes: 1));
    (await pc.people.update(id, anna(const PhotoRemoved()))).orThrow();
    await sync(phone, pc);
    expect(await phone.people.watchPhotoVersions().firstValue(), isEmpty);
    final row = await phone.db.select(phone.db.personPhotos).getSingle();
    expect(row.photo, isNull, reason: 'the picture is gone here too');
  });

  test('after clearing data, the next sync brings it back', () async {
    final phone = device('phone');
    final pc = device('pc');
    await pc.person('Anna');
    await sync(phone, pc);

    (await phone.reset.clearAll()).orThrow();
    expect(await names(phone), isEmpty);
    await sync(phone, pc);
    expect(await names(phone), ['Anna']);
  });
}

extension<T> on T {
  /// Hands this to [action], for setting up in an expression.
  T also(void Function(T) action) {
    action(this);
    return this;
  }
}
