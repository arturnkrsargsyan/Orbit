import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/insights_screen.dart';
import 'package:orbit/presentation/map/widgets/map_hover_name.dart';
import 'package:orbit/presentation/map/widgets/map_search_sheet.dart';
import 'package:orbit/presentation/map/widgets/map_view.dart';
import 'package:orbit/presentation/people/widgets/people_view_switch.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/home_tabs.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  const wide = Size(1200, 800);
  // Midday on 12 December 2026.
  FakeClock clock() => FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));

  Future<void> ctrl(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  FakePersonRepository people() => FakePersonRepository(
    people: [
      Person(
        id: 'ani',
        name: 'Ani Petrosyan',
        closeness: Score(8),
        createdAt: DateTime.utc(2026),
      ),
    ],
  );

  testWidgets('Ctrl+1–3 switch tabs', (tester) async {
    await pumpOrbitApp(tester, size: wide, people: people());
    await ctrl(tester, LogicalKeyboardKey.digit2);
    expect(find.byType(MapView), findsOneWidget);
    await ctrl(tester, LogicalKeyboardKey.digit3);
    expect(find.byType(InsightsScreen), findsOneWidget);
    await ctrl(tester, LogicalKeyboardKey.digit1);
    expect(find.text('How are you feeling?'), findsOneWidget);
  });

  testWidgets('arrows change days on Today, not while typing elsewhere', (
    tester,
  ) async {
    await pumpOrbitApp(tester, size: wide, clock: clock());
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(find.text('Yesterday'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(find.text('Yesterday'), findsNothing);
    // Already today: nowhere further to go.
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(find.text('How are you feeling?'), findsOneWidget);
  });

  testWidgets('Ctrl+N opens the form; Ctrl+S saves only when it can', (
    tester,
  ) async {
    await pumpOrbitApp(tester, size: wide, people: people());
    await ctrl(tester, LogicalKeyboardKey.keyN);
    expect(find.text('Log interaction'), findsWidgets);
    // Nobody picked yet: nothing to save, the form stays.
    await ctrl(tester, LogicalKeyboardKey.keyS);
    expect(find.byTooltip('Close'), findsOneWidget);
    // While the form is open, Today's arrows don't act behind it.
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(find.text('Yesterday'), findsNothing);
  });

  testWidgets('Ctrl+F focuses People search; Esc closes a dialog', (
    tester,
  ) async {
    await pumpOrbitApp(tester, size: wide, people: people());
    await ctrl(tester, LogicalKeyboardKey.digit2);
    // Behind the map the list's own Ctrl+F stays quiet: one sheet opens.
    await ctrl(tester, LogicalKeyboardKey.keyF);
    expect(find.byType(MapSearchSheet), findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    await showPeopleAs(tester, PeopleView.list);
    await ctrl(tester, LogicalKeyboardKey.keyF);
    expect(find.byType(MapSearchSheet), findsNothing);
    final focused = FocusManager.instance.primaryFocus?.context;
    expect(focused?.findAncestorWidgetOfExactType<TextField>(), isNotNull);

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('the Map names a person under the mouse', (tester) async {
    await pumpOrbitApp(tester, size: wide, people: people());
    await ctrl(tester, LogicalKeyboardKey.digit2);
    final view = find.byType(MapView);
    final spot = tester.widget<MapView>(view).layout.spots['ani']!;
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(view) + Offset(spot.x, spot.y));
    await tester.pump();
    expect(find.byType(MapHoverName), findsOneWidget);
    expect(find.text('Ani Petrosyan'), findsOneWidget);

    await mouse.moveTo(tester.getTopLeft(view) + const Offset(5, 300));
    await tester.pump();
    expect(find.byType(MapHoverName), findsNothing);
    await mouse.removePointer();
  });
}
