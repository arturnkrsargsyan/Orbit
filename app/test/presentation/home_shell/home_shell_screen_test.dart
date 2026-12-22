import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/home_shell/widgets/curved_nav_bar.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit/presentation/people/widgets/people_view_switch.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/home_tabs.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  testWidgets('opens on Today with the local date', (tester) async {
    await pumpOrbitApp(
      tester,
      clock: FakeClock(
        nowUtc: DateTime.utc(2026, 12, 11, 9),
        utcOffset: const Duration(hours: 4),
      ),
    );

    expect(find.text('Today'), findsWidgets);
    expect(find.text('Friday, 11 December'), findsOneWidget);
    expect(find.text('Welcome to Orbit'), findsOneWidget);
  });

  testWidgets('uses the saved offset to pick the local day', (tester) async {
    // 22:30 UTC is already 02:30 the next day at UTC+4.
    await pumpOrbitApp(
      tester,
      clock: FakeClock(
        nowUtc: DateTime.utc(2026, 12, 11, 22, 30),
        utcOffset: const Duration(hours: 4),
      ),
    );

    expect(find.text('Saturday, 12 December'), findsOneWidget);
  });

  testWidgets('switches between the three tabs', (tester) async {
    await pumpOrbitApp(tester);

    await openTab(tester, HomeTab.people);
    expect(find.text('No one here yet'), findsOneWidget);
    // One empty page for the map and the list: nothing to switch yet.
    expect(find.byType(PeopleViewSwitch), findsNothing);

    await openTab(tester, HomeTab.insights);
    expect(
      find.text('Insights appear as you log. These are closest.'),
      findsOneWidget,
    );
  });

  testWidgets('phones get the curved bar, wide screens a side rail', (
    tester,
  ) async {
    await pumpOrbitApp(tester);
    expect(find.byType(CurvedNavBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await pumpOrbitApp(tester, size: const Size(1200, 800));
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.destinations, hasLength(3));
    expect(find.byType(CurvedNavBar), findsNothing);
  });

  testWidgets('Settings opens from Today and switches to dark mode', (
    tester,
  ) async {
    final settings = FakeSettingsRepository();
    await pumpOrbitApp(tester, settings: settings);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final context = tester.element(find.text('Settings'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(settings.savedTheme, ThemePreference.dark);
  });

  testWidgets('starts with the saved theme', (tester) async {
    await pumpOrbitApp(
      tester,
      settings: FakeSettingsRepository(theme: ThemePreference.dark),
    );

    final context = tester.element(find.text('Today').first);
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  testWidgets('the Theme preview opens from Settings in debug builds', (
    tester,
  ) async {
    await pumpOrbitApp(tester);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Theme preview'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Built just below the edge counts as found: bring it fully in.
    await tester.ensureVisible(find.text('Theme preview'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Theme preview'));
    await tester.pumpAndSettle();

    expect(find.text('MOOD SCALE 1–10'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Theme preview'));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
