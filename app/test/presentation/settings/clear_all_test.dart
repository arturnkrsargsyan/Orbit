import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  testWidgets('Clear all data asks first, then clears', (tester) async {
    final reset = FakeDataResetRepository();
    await pumpOrbitApp(tester, dataReset: reset);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    Future<void> openClearAll() async {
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

    await openClearAll();
    expect(find.text('Clear all data?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(reset.clears, 0);

    await openClearAll();
    await tester.tap(find.widgetWithText(FilledButton, 'Clear all'));
    await tester.pumpAndSettle();
    expect(reset.clears, 1);
    expect(find.text('All data cleared'), findsOneWidget);
  });
}
