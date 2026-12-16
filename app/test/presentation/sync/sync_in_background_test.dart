import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_sync_discovery.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  FakeClock clock() => FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));

  Future<void> leaveAndComeBack(WidgetTester tester) async {
    final binding = tester.binding;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  group('on a phone', () {
    testWidgets('syncs on opening, says only news, and on coming back', (
      tester,
    ) async {
      final testClock = clock();
      final sync = FakeSyncRepository(
        paired: const [PairedDevice(deviceId: 'pc', name: 'Desk PC')],
      );
      final client = FakeSyncClient(repository: sync, now: testClock.nowUtc)
        ..received = const MergeSummary(added: 2, updated: 0, alreadyHad: 0);
      await pumpOrbitApp(
        tester,
        clock: testClock,
        sync: sync,
        syncClient: client,
        settings: FakeSettingsRepository(syncOnOpen: SyncOnOpen.automatically),
      );
      expect(client.syncs, 1);
      expect(find.text('Synced with Desk PC: 2 new'), findsOneWidget);

      // Straight back: too soon to sync again.
      await leaveAndComeBack(tester);
      expect(client.syncs, 1);

      testClock.advance(const Duration(minutes: 2));
      client.received = const MergeSummary(added: 0, updated: 0, alreadyHad: 4);
      await leaveAndComeBack(tester);
      expect(client.syncs, 2);
    });

    testWidgets('asks first, unless told not now', (tester) async {
      final testClock = clock();
      final sync = FakeSyncRepository(
        paired: const [PairedDevice(deviceId: 'pc', name: 'Desk PC')],
      );
      final client = FakeSyncClient(repository: sync, now: testClock.nowUtc);
      await pumpOrbitApp(
        tester,
        clock: testClock,
        sync: sync,
        syncClient: client,
      );
      expect(find.text('Sync with Desk PC?'), findsOneWidget);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(client.syncs, 0);

      testClock.advance(const Duration(minutes: 2));
      await leaveAndComeBack(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Sync'));
      await tester.pumpAndSettle();
      expect(client.syncs, 1);
    });

    testWidgets('asked once, it can stop asking', (tester) async {
      final testClock = clock();
      final settings = FakeSettingsRepository();
      final sync = FakeSyncRepository(
        paired: const [PairedDevice(deviceId: 'pc', name: 'Desk PC')],
      );
      final client = FakeSyncClient(repository: sync, now: testClock.nowUtc);
      await pumpOrbitApp(
        tester,
        clock: testClock,
        settings: settings,
        sync: sync,
        syncClient: client,
      );
      await tester.tap(find.text('Sync automatically from now on'));
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, 'Sync'));
      await tester.pumpAndSettle();
      expect(settings.syncOnOpen, SyncOnOpen.automatically);
      expect(client.syncs, 1);

      testClock.advance(const Duration(minutes: 2));
      await leaveAndComeBack(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(client.syncs, 2);
    });

    testWidgets('not paired: no question', (tester) async {
      await pumpOrbitApp(tester);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('a PC that’s off stays quiet', (tester) async {
      final client = FakeSyncClient()
        ..failNext = SyncConnectionFailure(
          SyncConnectionProblem.unreachable,
          peerName: 'Desk PC',
        );
      await pumpOrbitApp(tester, syncClient: client);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('on a PC', () {
    testWidgets('listens and announces once a phone is paired', (tester) async {
      final sync = FakeSyncRepository();
      final host = FakeSyncHost(repository: sync);
      final discovery = FakeSyncDiscovery();
      await pumpOrbitApp(
        tester,
        sync: sync,
        syncHost: host,
        syncDiscovery: discovery,
        syncRole: SyncRole.host,
        size: const Size(1200, 800),
      );
      // Nobody paired: no listening, so no firewall question.
      expect(host.isListening, isFalse);

      host.phonePairs('Pixel 8');
      await tester.pumpAndSettle();
      expect(host.isListening, isTrue);
      expect(discovery.announcedPort, 47820);

      host.emit(
        const PhoneSynced(
          'Pixel 8',
          SyncResult(
            peerName: 'Pixel 8',
            received: MergeSummary(added: 1, updated: 0, alreadyHad: 0),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Synced with Pixel 8: 1 new'), findsOneWidget);
    });
  });
}
