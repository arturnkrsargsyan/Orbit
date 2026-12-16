import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  const syncLine =
      'Your paired devices will send their data back on the next sync.';

  Future<void> openClearAll(WidgetTester tester) async {
    // Built lazily: scroll to it, then make all of it visible.
    await tester.scrollUntilVisible(
      find.text('Clear all data'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Clear all data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all data'));
    await tester.pumpAndSettle();
  }

  testWidgets('Clear all data needs the word typed, then clears', (
    tester,
  ) async {
    final reset = FakeDataResetRepository();
    await pumpOrbitApp(tester, dataReset: reset);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    FilledButton clearButton() =>
        tester.widget(find.widgetWithText(FilledButton, 'Clear all'));

    await openClearAll(tester);
    expect(find.text('Clear all data?'), findsOneWidget);
    // Nothing paired: nothing will come back.
    expect(find.text(syncLine), findsNothing);
    expect(find.text('No backup yet.'), findsOneWidget);
    expect(clearButton().onPressed, isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(reset.clears, 0);

    await openClearAll(tester);
    await tester.enterText(find.byType(TextField), 'dele');
    await tester.pump();
    expect(clearButton().onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'Delete ');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Clear all'));
    await tester.pumpAndSettle();
    expect(reset.clears, 1);
    expect(find.text('All data cleared'), findsOneWidget);
  });

  testWidgets('with a paired device, it says the data will come back', (
    tester,
  ) async {
    final sync = FakeSyncRepository(
      paired: const [PairedDevice(deviceId: 'pc', name: 'Desk PC')],
    );
    await pumpOrbitApp(
      tester,
      sync: sync,
      // No question on opening in the way.
      settings: FakeSettingsRepository(syncOnOpen: SyncOnOpen.automatically),
    );
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await openClearAll(tester);
    expect(find.text(syncLine), findsOneWidget);
  });
}
