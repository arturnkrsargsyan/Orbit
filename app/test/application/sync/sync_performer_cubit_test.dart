import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit/application/sync/sync_performer/sync_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_sync_device.dart';

void main() {
  late FakeSyncRepository repository;
  late FakeSyncClient client;
  late SyncPerformerCubit cubit;

  setUp(() {
    repository = FakeSyncRepository();
    client = FakeSyncClient(repository: repository);
    cubit = SyncPerformerCubit(
      client,
      repository,
      const FakeSyncDevice(SyncRole.client),
    );
  });
  tearDown(() => cubit.close());

  const code = PairingCode(
    deviceId: 'pc',
    deviceName: 'Desk PC',
    addresses: ['192.168.1.20'],
    port: 47820,
    fingerprint: 'ab',
    secret: 's',
  );

  test('another QR is turned away without connecting', () async {
    await cubit.pair('https://example.com');
    expect(
      cubit.state,
      const SyncPerformerState.failure(
        'That isn’t an Orbit code. On the PC, open Settings → Sync → '
        'Pair a phone.',
      ),
    );
    expect(client.pairedWith, isEmpty);
  });

  test('pairing is followed by a sync', () async {
    client.received = const MergeSummary(added: 3, updated: 0, alreadyHad: 0);
    final states = <SyncPerformerState>[];
    final subscription = cubit.stream.listen(states.add);
    await cubit.pair(code.toText());
    await subscription.cancel();

    expect(states.take(3), [
      const SyncPerformerState.pairing(),
      const SyncPerformerState.paired('Desk PC'),
      const SyncPerformerState.syncing(),
    ]);
    expect(states.last, isA<SyncPerformerState>());
    expect(client.syncs, 1);
    expect(repository.paired.single.name, 'Desk PC');
  });

  test('connection problems are said in plain words', () async {
    client.failNext = SyncConnectionFailure(
      SyncConnectionProblem.unreachable,
      peerName: 'Desk PC',
    );
    await cubit.syncNow();
    expect(
      cubit.state,
      const SyncPerformerState.failure(
        'Can’t find Desk PC. Is Orbit open on it, on the same Wi-Fi?',
      ),
    );
  });

  test('anything unexpected gets a general line', () async {
    client.failNext = const UnexpectedFailure('boom');
    await cubit.syncNow();
    expect(
      cubit.state,
      const SyncPerformerState.failure(
        'Something went wrong. Please try again.',
      ),
    );
  });
}
