import 'dart:typed_data';

import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/sync/sync_repository_impl.dart';
import 'package:test/test.dart';

import '../repositories/harness.dart';

void main() {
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

  Future<SyncHello> helloFrom(Harness h, {required String to}) async =>
      (await h.sync.hello(
        peerId: to,
        deviceName: h == phone ? 'Phone' : 'PC',
      )).orThrow();

  /// The phone sends its changes to the laptop, one way.
  Future<MergeSummary> phoneToLaptop() async {
    final toLaptop = await helloFrom(phone, to: 'laptop');
    final toPhone = await helloFrom(laptop, to: 'phone');
    final messages = (await phone.sync.changesFor(toPhone)).orThrow();
    final got = (await laptop.sync.receive(toLaptop, messages)).orThrow();
    (await phone.sync.acknowledged(toPhone, got.ack)).orThrow();
    return got.summary;
  }

  test('first everything, then only what changed', () async {
    final anna = await phone.person('Anna');
    await phone.person('Ben');
    expect((await phoneToLaptop()).added, 2);
    expect(
      (await laptop.people.watchAll().firstValue()).map((p) => p.name),
      unorderedEquals(['Anna', 'Ben']),
    );

    (await phone.people.update(
      anna.id,
      PersonInput(name: 'Anna K', closeness: Score(6)),
    )).orThrow();
    final second = await phoneToLaptop();
    expect((second.added, second.updated, second.alreadyHad), (0, 1, 0));

    // Nothing new: nothing sent but the end.
    final toPhone = await helloFrom(laptop, to: 'phone');
    expect((await phone.sync.changesFor(toPhone)).orThrow(), [isA<SyncDone>()]);
  });

  test('the hello says how far the peer is heard from', () async {
    expect((await helloFrom(laptop, to: 'phone')).since, 0);
    await phone.person('Anna');
    await phoneToLaptop();
    final since = (await helloFrom(laptop, to: 'phone')).since;
    expect(since, greaterThan(0));
    final peer = await laptop.db.select(laptop.db.syncPeers).getSingle();
    expect(
      (peer.deviceId, peer.name, peer.receivedUpTo),
      ('phone', 'Phone', since),
    );
    expect(peer.lastSyncAt, isNotNull);
  });

  test('many changes come in batches', () async {
    for (var i = 0; i < SyncRepositoryImpl.batchSize + 1; i++) {
      await phone.person('Person $i');
    }
    final messages = (await phone.sync.changesFor(
      await helloFrom(laptop, to: 'phone'),
    )).orThrow();
    expect(messages, hasLength(3));
    expect((messages[0] as SyncChanges).length, SyncRepositoryImpl.batchSize);
    expect((messages[1] as SyncChanges).length, 1);
    expect(messages[2], isA<SyncDone>());
    expect((await phoneToLaptop()).added, SyncRepositoryImpl.batchSize + 1);
  });

  test('photos come in batches by size, each arriving', () async {
    const people = 10;
    for (var i = 0; i < people; i++) {
      (await phone.people.create(
        PersonInput(
          name: 'Person $i',
          closeness: Score(5),
          photo: PhotoSet(Uint8List(PersonPhoto.maxBytes)),
        ),
      )).orThrow();
    }
    final messages = (await phone.sync.changesFor(
      await helloFrom(laptop, to: 'phone'),
    )).orThrow();
    // Base64 is a third longer than the bytes: two of the largest photos
    // fit in one message.
    expect(messages, hasLength(greaterThanOrEqualTo(people ~/ 2 + 1)));
    for (final message in messages.whereType<SyncChanges>()) {
      final photos = message.records['person_photos'] ?? const [];
      expect(photos.length, lessThanOrEqualTo(2));
    }
    await phoneToLaptop();
    expect(
      await laptop.people.watchPhotoVersions().firstValue(),
      hasLength(people),
    );
  });

  test('a sync cut short saves nothing', () async {
    await phone.person('Anna');
    final toLaptop = await helloFrom(phone, to: 'laptop');
    final messages = (await phone.sync.changesFor(
      await helloFrom(laptop, to: 'phone'),
    )).orThrow();
    final cut = messages.take(messages.length - 1).toList();

    final failure = (await laptop.sync.receive(toLaptop, cut)).failure();
    expect(failure, isA<SyncDataFailure>());
    expect(await laptop.people.watchAll().firstValue(), isEmpty);
    expect((await helloFrom(laptop, to: 'phone')).since, 0);

    final shuffled = [messages.last, ...messages];
    expect(
      (await laptop.sync.receive(toLaptop, shuffled)).failure(),
      isA<SyncDataFailure>(),
    );
  });

  test('records that don’t fit together save nothing', () async {
    final toLaptop = await helloFrom(phone, to: 'laptop');
    const orphan = SyncChanges({
      'person_tags': [
        {
          'person_id': 'nobody',
          'tag_id': 'nothing',
          'created_at': 1,
          'updated_at': 1,
          'hlc': '000000000000001-00000-phone',
          'device_id': 'phone',
          'deleted_at': null,
        },
      ],
    });
    final failure = (await laptop.sync.receive(toLaptop, [
      orphan,
      const SyncDone(upTo: 5),
    ])).failure();
    expect(failure, isA<SyncDataFailure>());
    expect((await helloFrom(laptop, to: 'phone')).since, 0);
  });

  group('refuses', () {
    SyncHello hello({int? schemaVersion, Duration clockOff = Duration.zero}) =>
        SyncHello(
          deviceId: 'phone',
          deviceName: 'Phone',
          schemaVersion: schemaVersion ?? laptop.db.schemaVersion,
          sentAt: laptop.clock.nowUtc().add(clockOff).millisecondsSinceEpoch,
          since: 0,
        );

    Future<SyncRefusal> refusal(SyncHello peer) async {
      final failure = (await laptop.sync.changesFor(peer)).failure();
      expect(
        (await laptop.sync.receive(peer, const [SyncDone(upTo: 0)])).failure(),
        isA<SyncRefusedFailure>(),
      );
      return (failure as SyncRefusedFailure).refusal;
    }

    test('different app versions, naming which to update', () async {
      final current = laptop.db.schemaVersion;
      expect(
        await refusal(hello(schemaVersion: current + 1)),
        SyncRefusal.updateThisDevice,
      );
      expect(
        await refusal(hello(schemaVersion: current - 1)),
        SyncRefusal.updatePeer,
      );
      final failure = (await laptop.sync.changesFor(
        hello(schemaVersion: current - 1),
      )).failure();
      expect(failure.message, 'Update Orbit on Phone');
    });

    test('clocks more than an hour apart, either way', () async {
      const gap = SyncRepositoryImpl.maxClockGap;
      const minute = Duration(minutes: 1);
      expect(
        await refusal(hello(clockOff: gap + minute)),
        SyncRefusal.clocksApart,
      );
      expect(
        await refusal(hello(clockOff: -(gap + minute))),
        SyncRefusal.clocksApart,
      );
      // Within the hour is fine.
      expect(
        (await laptop.sync.changesFor(hello(clockOff: gap - minute))).isRight(),
        isTrue,
      );
    });

    test('syncing with itself', () async {
      final own = await helloFrom(laptop, to: 'phone');
      expect(
        (await laptop.sync.changesFor(own)).failure(),
        isA<SyncDataFailure>(),
      );
    });
  });
}
