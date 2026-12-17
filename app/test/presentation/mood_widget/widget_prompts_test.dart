import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_widget_setup.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  FakeClock clock() => FakeClock(nowUtc: DateTime.utc(2026, 12, 17, 9));

  MoodEntry mood(int minute) => MoodEntry(
    id: 'm$minute',
    moment: LocalMoment.fromLocal(
      DateTime(2026, 12, 17, 8, minute),
      const Duration(hours: 4),
    ),
    score: Score(7),
  );

  List<MoodEntry> moods(int count) => [for (var i = 0; i < count; i++) mood(i)];

  /// The prompts are checked after the first frame, through a few reads.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets('the suggestion adds the widget, and is said once', (
    tester,
  ) async {
    final settings = FakeSettingsRepository();
    final setup = FakeWidgetSetup();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      settings: settings,
      moods: FakeMoodRepository(entries: moods(3)),
      widgetSetup: setup,
    );
    await settle(tester);
    expect(find.text('Log your mood from the home screen'), findsOneWidget);
    await tester.tap(find.text('Add widget'));
    await tester.pumpAndSettle();
    expect(setup.pins, 1);
    expect(settings.widgetPrompts.suggested, isTrue);
    // Not a Xiaomi phone: nothing more to ask.
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('on iOS the suggestion says how to add it by hand', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final settings = FakeSettingsRepository();
    final setup = FakeWidgetSetup(pinSupported: false);
    await pumpOrbitApp(
      tester,
      clock: clock(),
      settings: settings,
      moods: FakeMoodRepository(entries: moods(3)),
      widgetSetup: setup,
    );
    await settle(tester);
    expect(find.textContaining('Add Widget'), findsOneWidget);
    // Nothing to place: no Add widget button to promise it.
    expect(find.text('Add widget'), findsNothing);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(setup.pins, 0);
    expect(settings.widgetPrompts.suggested, isTrue);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the third mood brings the suggestion', (tester) async {
    final moodRepository = FakeMoodRepository(entries: moods(2));
    await pumpOrbitApp(
      tester,
      clock: clock(),
      moods: moodRepository,
      widgetSetup: FakeWidgetSetup(),
    );
    await settle(tester);
    expect(find.byType(AlertDialog), findsNothing);
    await moodRepository.create(
      MoodInput(moment: mood(5).moment, score: Score(8)),
    );
    await settle(tester);
    expect(find.text('Log your mood from the home screen'), findsOneWidget);
  });

  testWidgets('on Xiaomi, adding the widget leads on to Autostart', (
    tester,
  ) async {
    final settings = FakeSettingsRepository();
    final setup = FakeWidgetSetup(autostartState: AutostartState.blocked);
    await pumpOrbitApp(
      tester,
      clock: clock(),
      settings: settings,
      moods: FakeMoodRepository(entries: moods(3)),
      widgetSetup: setup,
    );
    await settle(tester);
    await tester.tap(find.text('Add widget'));
    await tester.pumpAndSettle();
    expect(find.text('Let the widget log moods'), findsOneWidget);
    // Orbit can read the switch here: no need to take anyone's word.
    expect(find.text('I’ve allowed it'), findsNothing);
    await tester.tap(find.text('Open Autostart'));
    await tester.pumpAndSettle();
    expect(setup.autostartOpens, 1);
    expect(settings.widgetPrompts.autostartQuietUntil, isNotNull);
  });

  testWidgets('where the switch can’t be read, one can say it’s on', (
    tester,
  ) async {
    final settings = FakeSettingsRepository();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      settings: settings,
      widgetSetup: FakeWidgetSetup(
        onHomeScreen: true,
        autostartState: AutostartState.unknown,
      ),
    );
    await settle(tester);
    await tester.tap(find.text('I’ve allowed it'));
    await tester.pumpAndSettle();
    expect(settings.widgetPrompts.autostartConfirmed, isTrue);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('it waits for the sync question instead of stacking', (
    tester,
  ) async {
    await pumpOrbitApp(
      tester,
      clock: clock(),
      sync: FakeSyncRepository(
        paired: const [PairedDevice(deviceId: 'pc', name: 'Desk PC')],
      ),
      moods: FakeMoodRepository(entries: moods(3)),
      widgetSetup: FakeWidgetSetup(),
    );
    await settle(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  group('Settings', () {
    Future<void> openSettings(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Add to home screen'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('places the widget', (tester) async {
      final setup = FakeWidgetSetup(onHomeScreen: false);
      await pumpOrbitApp(
        tester,
        settings: FakeSettingsRepository(
          widgetPrompts: const WidgetPrompts(suggested: true),
        ),
        widgetSetup: setup,
      );
      await settle(tester);
      await openSettings(tester);
      expect(find.text('Log your mood in one tap'), findsOneWidget);
      // Not a Xiaomi phone: no Autostart tile.
      expect(find.text('Allow Autostart'), findsNothing);
      await tester.tap(find.text('Add to home screen'));
      await tester.pumpAndSettle();
      expect(setup.pins, 1);
    });

    testWidgets('on iOS, says how to add it by hand', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await pumpOrbitApp(
        tester,
        settings: FakeSettingsRepository(
          widgetPrompts: const WidgetPrompts(suggested: true),
        ),
        widgetSetup: FakeWidgetSetup(pinSupported: false),
      );
      await openSettings(tester);
      expect(find.textContaining('Add Widget'), findsOneWidget);
      expect(find.text('Allow Autostart'), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('on Xiaomi, opens Autostart and says if it’s off', (
      tester,
    ) async {
      final setup = FakeWidgetSetup(
        onHomeScreen: true,
        autostartState: AutostartState.blocked,
      );
      await pumpOrbitApp(
        tester,
        settings: FakeSettingsRepository(
          widgetPrompts: WidgetPrompts(
            suggested: true,
            autostartQuietUntil: DateTime.utc(2027),
          ),
        ),
        widgetSetup: setup,
      );
      await settle(tester);
      await openSettings(tester);
      expect(find.text('It’s on your home screen'), findsOneWidget);
      expect(
        find.text('Off: this phone blocks widget taps until it’s on'),
        findsOneWidget,
      );
      await tester.tap(find.text('Allow Autostart'));
      await tester.pumpAndSettle();
      expect(setup.autostartOpens, 1);
      expect(tester.takeException(), isNull);
    });
  });
}
