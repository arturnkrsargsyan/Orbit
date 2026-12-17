import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  testWidgets('one button opens the options; generating clears first', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final reset = FakeDataResetRepository();
    await pumpOrbitApp(tester, dataReset: reset);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Add sample moods'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Add sample data'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Built just below the edge counts as found: bring it fully in.
    await tester.ensureVisible(find.text('Add sample data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add sample data'));
    await tester.pumpAndSettle();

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

    expect(reset.clears, 1);
    expect(find.textContaining('Sample data ready:'), findsOneWidget);
  });
}
