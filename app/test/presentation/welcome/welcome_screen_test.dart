import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  Future<FakeSettingsRepository> welcomed(
    WidgetTester tester, {
    Size size = const Size(400, 800),
  }) async {
    final settings = FakeSettingsRepository(welcomeSeen: false);
    await pumpOrbitApp(
      tester,
      settings: settings,
      showWelcome: true,
      size: size,
    );
    return settings;
  }

  testWidgets('first launch opens the welcome, noted as seen', (tester) async {
    final settings = await welcomed(tester);
    expect(find.text('Welcome to Orbit'), findsOneWidget);
    expect(settings.welcomeSeen, isTrue);
  });

  testWidgets('three pages, then a first step, at phone width', (tester) async {
    await welcomed(tester, size: const Size(320, 568));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Private by design'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Start with one thing'), findsOneWidget);
    expect(find.text('Log your first mood'), findsOneWidget);
    expect(find.text('Add someone'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Just look around'));
    await tester.pumpAndSettle();
    expect(find.text('How are you feeling?'), findsOneWidget);
  });

  testWidgets('Skip goes straight to Today', (tester) async {
    await welcomed(tester);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    // Today's own empty state also says "Welcome to Orbit".
    expect(find.text('Skip'), findsNothing);
    expect(find.text('How are you feeling?'), findsOneWidget);
  });

  Future<void> toLastPage(WidgetTester tester) async {
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
  }

  testWidgets('Log your first mood opens the mood sheet on Today', (
    tester,
  ) async {
    await welcomed(tester);
    await toLastPage(tester);
    await tester.tap(find.text('Log your first mood'));
    await tester.pumpAndSettle();
    expect(find.text('Start with one thing'), findsNothing);
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('Add someone opens the person form', (tester) async {
    await welcomed(tester);
    await toLastPage(tester);
    await tester.tap(find.text('Add someone'));
    await tester.pumpAndSettle();
    expect(find.text('Start with one thing'), findsNothing);
    expect(find.text('New person'), findsOneWidget);
  });
}
