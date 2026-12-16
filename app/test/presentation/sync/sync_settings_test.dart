import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  const wide = Size(1200, 800);
  // Midday on 12 December 2026.
  FakeClock clock() => FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  group('on a PC', () {
    testWidgets('shows a code; a phone pairs with it', (tester) async {
      final sync = FakeSyncRepository();
      final host = FakeSyncHost(repository: sync);
      await pumpOrbitApp(
        tester,
        clock: clock(),
        sync: sync,
        syncHost: host,
        syncRole: SyncRole.host,
        size: wide,
      );
      await openSettings(tester);
      await tester.tap(find.text('Pair a phone'));
      await tester.pumpAndSettle();

      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Works for 5:00'), findsOneWidget);
      expect(host.openCode, isNotNull);

      host.phonePairs('Pixel 8');
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Paired with Pixel 8'), findsOneWidget);
      expect(find.text('Not synced yet'), findsOneWidget);
      // Closing the code withdrew it.
      expect(host.openCode, isNull);
    });

    testWidgets('a code past its minutes offers a new one', (tester) async {
      final testClock = clock();
      final host = FakeSyncHost();
      await pumpOrbitApp(
        tester,
        clock: testClock,
        syncHost: host,
        syncRole: SyncRole.host,
        size: wide,
      );
      await openSettings(tester);
      await tester.tap(find.text('Pair a phone'));
      await tester.pumpAndSettle();

      testClock.advance(pairingLifetime);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('New code'));
      await tester.pumpAndSettle();
      expect(host.openCode?.secret, 'secret-2');
      expect(find.text('Works for 5:00'), findsOneWidget);
    });

    testWidgets('a phone can be forgotten', (tester) async {
      final testClock = clock();
      final sync = FakeSyncRepository(
        paired: [
          PairedDevice(
            deviceId: 'phone',
            name: 'Pixel 8',
            lastSyncAt: testClock.nowUtc().subtract(const Duration(hours: 3)),
          ),
        ],
      );
      await pumpOrbitApp(
        tester,
        clock: testClock,
        sync: sync,
        syncRole: SyncRole.host,
        size: wide,
      );
      await openSettings(tester);
      expect(find.text('Last synced 3 hours ago'), findsOneWidget);

      await tester.tap(find.byTooltip('Forget'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Forget'));
      await tester.pumpAndSettle();
      expect(find.text('Pixel 8'), findsNothing);
      expect(find.text('Forgot Pixel 8'), findsOneWidget);
    });
  });

  group('on a phone', () {
    testWidgets('unpaired, it offers to pair', (tester) async {
      await pumpOrbitApp(tester, size: const Size(320, 640));
      await openSettings(tester);
      expect(find.text('Pair with your PC'), findsOneWidget);
      expect(find.text('Pair a phone'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('syncs now, and says how it went', (tester) async {
      final testClock = clock();
      final sync = FakeSyncRepository(
        paired: [
          PairedDevice(
            deviceId: 'pc',
            name: 'Desk PC',
            lastSyncAt: testClock.nowUtc().subtract(const Duration(minutes: 5)),
          ),
        ],
      );
      final client = FakeSyncClient(repository: sync, now: testClock.nowUtc)
        ..received = const MergeSummary(added: 3, updated: 2, alreadyHad: 0)
        // The sync on opening the app finds the PC off.
        ..failNext = SyncConnectionFailure(
          SyncConnectionProblem.unreachable,
          peerName: 'Desk PC',
        );
      await pumpOrbitApp(
        tester,
        clock: testClock,
        sync: sync,
        syncClient: client,
        settings: FakeSettingsRepository(syncOnOpen: SyncOnOpen.automatically),
        size: const Size(320, 640),
      );
      await openSettings(tester);
      expect(find.text('Last synced 5 min ago'), findsOneWidget);

      expect(client.syncs, 0);
      await tester.tap(find.text('Sync now'));
      await tester.pumpAndSettle();
      expect(client.syncs, 1);
      expect(
        find.text('Synced with Desk PC: 3 new, 2 updated'),
        findsOneWidget,
      );
      expect(find.text('Last synced just now'), findsOneWidget);

      client.failNext = SyncConnectionFailure(
        SyncConnectionProblem.unreachable,
        peerName: 'Desk PC',
      );
      await tester.tap(find.text('Sync now'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Can’t find Desk PC. Is Orbit open on it, on the same Wi-Fi?',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the switch chooses between syncing and asking', (
      tester,
    ) async {
      final settings = FakeSettingsRepository();
      final sync = FakeSyncRepository(
        paired: const [PairedDevice(deviceId: 'pc', name: 'Desk PC')],
      );
      await pumpOrbitApp(tester, sync: sync, settings: settings);
      // Asks first until chosen otherwise.
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      await openSettings(tester);
      expect(find.text('When Orbit opens, it asks first'), findsOneWidget);

      await tester.tap(find.text('Sync automatically'));
      await tester.pumpAndSettle();
      expect(settings.syncOnOpen, SyncOnOpen.automatically);
      expect(find.text('When Orbit opens, without asking'), findsOneWidget);
    });

    testWidgets('forgetting the PC offers pairing again', (tester) async {
      final sync = FakeSyncRepository(
        paired: const [PairedDevice(deviceId: 'pc', name: 'Desk PC')],
      );
      await pumpOrbitApp(
        tester,
        sync: sync,
        settings: FakeSettingsRepository(syncOnOpen: SyncOnOpen.automatically),
      );
      await openSettings(tester);
      await tester.tap(find.text('Forget this PC'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Forget'));
      await tester.pumpAndSettle();
      expect(find.text('Pair with your PC'), findsOneWidget);
    });
  });
}
