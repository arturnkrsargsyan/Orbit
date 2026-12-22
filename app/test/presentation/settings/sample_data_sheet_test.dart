import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';
import '../../helpers/settings_pages.dart';

void main() {
  testWidgets('one button opens the options; generating clears first', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final reset = FakeDataResetRepository();
    await pumpOrbitApp(tester, dataReset: reset);
    await openSettingsPage(tester, 'About');

    expect(find.text('Add sample moods'), findsNothing);
    await scrollToAndTap(tester, find.text('Add sample data'));

    expect(find.text('Sample data'), findsOneWidget);
    expect(find.text('Moods a day: 2 to 4'), findsOneWidget);
    await tester.tap(find.text('Month'));
    await tester.tap(find.text('Random'));
    await tester.pumpAndSettle();
    expect(find.text('About one day in three has no moods.'), findsOneWidget);

    final go = find.text('Delete all and add sample data');
    await tester.ensureVisible(go);
    await tester.pumpAndSettle();
    await tester.tap(go);
    await tester.pumpAndSettle();

    // Nothing is deleted until the word is typed.
    expect(find.text('Replace everything with sample data?'), findsOneWidget);
    expect(reset.clears, 0);
    final replace = find.widgetWithText(FilledButton, 'Replace');
    expect(tester.widget<FilledButton>(replace).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'delete');
    await tester.pumpAndSettle();
    await tester.tap(replace);
    await tester.pumpAndSettle();

    expect(reset.clears, 1);
    expect(find.textContaining('Sample data ready:'), findsOneWidget);
  });

  testWidgets('cancelling the check keeps everything', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final reset = FakeDataResetRepository();
    await pumpOrbitApp(tester, dataReset: reset);
    await openSettingsPage(tester, 'About');
    await scrollToAndTap(tester, find.text('Add sample data'));
    final go = find.text('Delete all and add sample data');
    await tester.ensureVisible(go);
    await tester.pumpAndSettle();
    await tester.tap(go);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(reset.clears, 0);
    expect(find.textContaining('Sample data ready:'), findsNothing);
  });

  testWidgets('the check knows the last backup and the paired devices', (
    tester,
  ) async {
    final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 16, 9));
    await pumpOrbitApp(
      tester,
      clock: clock,
      backup: FakeBackupRepository(clock: clock, lastExport: clock.nowUtc()),
      sync: FakeSyncRepository(
        paired: const [PairedDevice(deviceId: 'pc', name: 'Desk PC')],
      ),
      // No question on opening in the way.
      settings: FakeSettingsRepository(syncOnOpen: SyncOnOpen.automatically),
    );
    await openSettingsPage(tester, 'About');
    await scrollToAndTap(tester, find.text('Add sample data'));
    final go = find.text('Delete all and add sample data');
    await tester.ensureVisible(go);
    await tester.pumpAndSettle();
    await tester.tap(go);
    await tester.pumpAndSettle();

    expect(find.text('Last backup: today.'), findsOneWidget);
    expect(find.textContaining('Forget them first'), findsOneWidget);
  });
}
