import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/layout/breakpoints.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  const wide = Size(1200, 800);
  const phone = Size(320, 640);

  /// The mood sheet, on the mood just tapped.
  Future<void> openMoodSheet(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Mood 7 of 10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add details'));
  }

  testWidgets('wide: Today reads in the middle, sheets open as dialogs', (
    tester,
  ) async {
    await pumpOrbitApp(tester, size: wide);

    final logger = tester.getRect(find.text('How are you feeling?'));
    final rail = tester.getRect(find.byType(NavigationRail));
    final content = wide.width - rail.right;
    // The page column is centred in what's beside the rail.
    final columnLeft = rail.right + (content - OrbitBreakpoints.readable) / 2;
    expect(logger.left, greaterThanOrEqualTo(columnLeft));
    expect(logger.left, lessThan(columnLeft + 40));

    await openMoodSheet(tester);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('wide: the rail has Log interaction and Settings', (
    tester,
  ) async {
    await pumpOrbitApp(tester, size: wide);
    // Settings only on the rail, not twice.
    expect(find.byTooltip('Settings'), findsOneWidget);
    expect(find.byTooltip('Log interaction'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Everyday'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone: gear on Today, sheets stay sheets', (tester) async {
    await pumpOrbitApp(tester, size: phone);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byTooltip('Settings'), findsOneWidget);

    await openMoodSheet(tester);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
