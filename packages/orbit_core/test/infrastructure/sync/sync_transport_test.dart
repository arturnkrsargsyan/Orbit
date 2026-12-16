import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import '../repositories/harness.dart';

/// Pairing and syncing over real TLS WebSockets on this machine
/// (vault: D041).
void main() {
  late Harness pc;
  late Harness phone;

  setUp(() {
    pc = Harness(deviceId: 'pc');
    phone = Harness(deviceId: 'phone');
  });
  tearDown(() async {
    await phone.close();
    await pc.close();
  });

  Future<PairingCode> code() async =>
      (await pc.host.openPairing(deviceName: 'Desk PC')).orThrow();

  Future<PairedDevice> pair([PairingCode? with_]) async =>
      (await phone.client.pair(
        with_ ?? await code(),
        deviceName: 'Pixel',
      )).orThrow();

  Future<SyncConnectionProblem> problemOf(Future<Result<Object?>> call) async =>
      ((await call).failure() as SyncConnectionFailure).problem;

  Future<List<String>> names(Harness h) async =>
      [for (final p in await h.people.watchAll().firstValue()) p.name]..sort();

  test('pairs, then syncs both ways', () async {
    final events = <SyncHostEvent>[];
    pc.host.events.listen(events.add);
    await pc.person('Ben');
    await phone.person('Anna');

    final paired = await pair();
    expect((paired.deviceId, paired.name), ('pc', 'Desk PC'));
    expect((await pc.sync.watchPaired().firstValue()).single.name, 'Pixel');

    // The PC finishes its side just after the phone's.
    final pcSynced = pc.host.events.firstWhere((e) => e is PhoneSynced);
    final result = (await phone.client.sync(deviceName: 'Pixel')).orThrow();
    expect((result.peerName, result.received.added), ('Desk PC', 1));
    expect(await names(phone), ['Anna', 'Ben']);
    expect(await names(pc), ['Anna', 'Ben']);
    expect(
      (await phone.sync.watchPaired().firstValue()).single.lastSyncAt,
      isNotNull,
    );

    expect(((await pcSynced) as PhoneSynced).result.received.added, 1);
    expect(events.map((e) => e.runtimeType), [PhonePaired, PhoneSynced]);
  });

  test('a code works once, and only for a few minutes', () async {
    final first = await code();
    await pair(first);
    expect(
      await problemOf(phone.client.pair(first, deviceName: 'Pixel')),
      SyncConnectionProblem.codeExpired,
    );

    final late = await code();
    pc.clock.advance(pairingLifetime + const Duration(seconds: 1));
    expect(
      await problemOf(phone.client.pair(late, deviceName: 'Pixel')),
      SyncConnectionProblem.codeExpired,
    );
  });

  test('a different certificate is refused before anything is sent', () async {
    final real = await code();
    final forged = PairingCode(
      deviceId: real.deviceId,
      deviceName: real.deviceName,
      addresses: real.addresses,
      port: real.port,
      fingerprint: '00' * 32,
      secret: real.secret,
    );
    expect(
      await problemOf(phone.client.pair(forged, deviceName: 'Pixel')),
      SyncConnectionProblem.wrongDevice,
    );
    expect(await pc.sync.watchPaired().firstValue(), isEmpty);
  });

  test('a phone the PC forgot has to pair again', () async {
    await pair();
    (await pc.sync.forget('phone')).orThrow();
    expect(
      await problemOf(phone.client.sync(deviceName: 'Pixel')),
      SyncConnectionProblem.forgotten,
    );
    await pair();
    expect((await phone.client.sync(deviceName: 'Pixel')).isRight(), isTrue);
  });

  test('not paired, or nobody answering', () async {
    expect(
      await problemOf(phone.client.sync(deviceName: 'Pixel')),
      SyncConnectionProblem.notPaired,
    );
    await pair();
    await pc.host.stop();
    expect(
      await problemOf(phone.client.sync(deviceName: 'Pixel')),
      SyncConnectionProblem.unreachable,
    );
  });

  test('a PC on a new port is reached where discovery found it', () async {
    await pair();
    await pc.host.stop();
    (await pc.host.start(deviceName: 'Desk PC')).orThrow();
    final found = SyncAddress('127.0.0.1', pc.host.port!);

    final result = await phone.client.sync(deviceName: 'Pixel', found: [found]);
    expect(result.isRight(), isTrue);
  });

  test('a refusal reaches the phone', () async {
    await pair();
    pc.clock.advance(const Duration(hours: 2));
    final failure = (await phone.client.sync(deviceName: 'Pixel')).failure();
    expect((failure as SyncRefusedFailure).refusal, SyncRefusal.clocksApart);
  });

  test('pairing again replaces the old PC', () async {
    await pair();
    final other = Harness(deviceId: 'laptop');
    addTearDown(other.close);
    final laptopCode = (await other.host.openPairing(deviceName: 'Laptop'))
        .orThrow();
    await pair(laptopCode);
    expect((await phone.sync.watchPaired().firstValue()).map((d) => d.name), [
      'Laptop',
    ]);
  });
}
