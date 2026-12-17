import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_reminder_notifications.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  FakeClock clock() => FakeClock(nowUtc: DateTime.utc(2026, 12, 17, 9));

  MoodEntry mood(int minute) => MoodEntry(
    id: 'm$minute',
    moment: LocalMoment.fromLocal(
      DateTime(2026, 12, 17, 8, minute),
      Duration.zero,
    ),
    score: Score(7),
  );

  List<MoodEntry> moods(int count) => [for (var i = 0; i < count; i++) mood(i)];

  /// Lets a plan finish: the scheduler reads the newest mood once, and the
  /// fake's stream closes on the real event loop, outside the test's time.
  Future<void> settlePlan(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }

  group('a tapped reminder', () {
    testWidgets('opens a new mood on Today', (tester) async {
      final notifications = FakeReminderNotifications();
      await pumpOrbitApp(
        tester,
        clock: clock(),
        reminderNotifications: notifications,
      );
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      notifications.tap();
      await tester.pumpAndSettle();

      expect(find.text('New mood'), findsOneWidget);
    });

    testWidgets('that started Orbit opens a new mood too', (tester) async {
      await pumpOrbitApp(
        tester,
        clock: clock(),
        reminderNotifications: FakeReminderNotifications(launchedByTap: true),
      );

      expect(find.text('New mood'), findsOneWidget);
    });
  });

  group('the suggestion', () {
    testWidgets('comes after five moods and turns reminders on', (
      tester,
    ) async {
      final settings = FakeSettingsRepository();
      final notifications = FakeReminderNotifications();
      await pumpOrbitApp(
        tester,
        clock: clock(),
        settings: settings,
        moods: FakeMoodRepository(entries: moods(5)),
        reminderNotifications: notifications,
      );
      await tester.pumpAndSettle();
      expect(find.text('Want a gentle reminder?'), findsOneWidget);

      await tester.tap(find.text('Turn on'));
      await settlePlan(tester);

      expect(settings.reminders.anyOn, isTrue);
      expect(notifications.scheduled, isNotEmpty);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Not now is said once', (tester) async {
      final settings = FakeSettingsRepository();
      await pumpOrbitApp(
        tester,
        clock: clock(),
        settings: settings,
        moods: FakeMoodRepository(entries: moods(5)),
        reminderNotifications: FakeReminderNotifications(),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(settings.reminders.suggested, isTrue);
      expect(settings.reminders.anyOn, isFalse);
    });

    testWidgets('not before five moods', (tester) async {
      await pumpOrbitApp(
        tester,
        clock: clock(),
        moods: FakeMoodRepository(entries: moods(4)),
        reminderNotifications: FakeReminderNotifications(),
      );
      await tester.pumpAndSettle();

      expect(find.text('Want a gentle reminder?'), findsNothing);
    });
  });

  group('Settings', () {
    Future<void> openSettings(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Daily reminders'), 200);
      await tester.pumpAndSettle();
    }

    testWidgets('daily reminders turn on with their times, at phone width', (
      tester,
    ) async {
      final settings = FakeSettingsRepository(
        reminders: const ReminderSettings(suggested: true),
      );
      final notifications = FakeReminderNotifications();
      await pumpOrbitApp(
        tester,
        clock: clock(),
        settings: settings,
        reminderNotifications: notifications,
        size: const Size(320, 800),
      );
      await openSettings(tester);
      expect(find.text('REMINDERS'), findsOneWidget);

      await tester.tap(find.text('Daily reminders'));
      await settlePlan(tester);

      expect(settings.reminders.dailyOn, isTrue);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text('21:00'), findsOneWidget);
      expect(find.text('Add a time'), findsOneWidget);
      expect(notifications.scheduled, isNotEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('check-ins show how many and when, at phone width', (
      tester,
    ) async {
      final settings = FakeSettingsRepository(
        reminders: const ReminderSettings(suggested: true, checkInsOn: true),
      );
      await pumpOrbitApp(
        tester,
        clock: clock(),
        settings: settings,
        reminderNotifications: FakeReminderNotifications(),
        size: const Size(320, 800),
      );
      await openSettings(tester);
      await tester.scrollUntilVisible(find.text('A day'), 200);
      await tester.pumpAndSettle();

      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();

      expect(settings.reminders.checkInsPerDay, 3);
      expect(find.text('3 a day, between 10:00 and 20:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('refused notifications are explained', (tester) async {
      await pumpOrbitApp(
        tester,
        clock: clock(),
        settings: FakeSettingsRepository(
          reminders: const ReminderSettings(suggested: true),
        ),
        reminderNotifications: FakeReminderNotifications(allowed: false),
      );
      await openSettings(tester);

      await tester.tap(find.text('Daily reminders'));
      await tester.pumpAndSettle();

      expect(find.text('Notifications are off for Orbit'), findsOneWidget);
    });

    testWidgets('no section where reminders aren’t supported', (tester) async {
      await pumpOrbitApp(tester, clock: clock());
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('REMINDERS'), findsNothing);
    });
  });
}
