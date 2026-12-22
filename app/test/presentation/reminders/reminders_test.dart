import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_reminder_notifications.dart';
import '../../helpers/home_tabs.dart';
import '../../helpers/pump_orbit_app.dart';
import '../../helpers/settings_pages.dart';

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
    Finder number(int value) => find.bySemanticsLabel('Mood $value of 10');

    testWidgets('asks for a number, saves it, and Today says so', (
      tester,
    ) async {
      final notifications = FakeReminderNotifications();
      final moods = FakeMoodRepository();
      await pumpOrbitApp(
        tester,
        clock: clock(),
        moods: moods,
        reminderNotifications: notifications,
        size: const Size(320, 640),
      );
      // On a past day of Today, then on another tab.
      await tester.tap(find.byTooltip('Previous day'));
      await tester.pumpAndSettle();
      await openTab(tester, HomeTab.people);

      notifications.tap();
      await tester.pumpAndSettle();
      expect(find.text('New mood'), findsNothing, reason: 'only the numbers');
      await tester.tap(number(7).last);
      await tester.pumpAndSettle();

      expect(moods.entries.single.score, Score(7));
      expect(find.textContaining('Saved 7 at '), findsOneWidget);

      // A second reminder is a second mood, however soon.
      notifications.tap();
      await tester.pumpAndSettle();
      await tester.tap(number(5).last);
      await tester.pumpAndSettle();
      expect(moods.entries.map((m) => m.score.value), [7, 5]);
    });

    testWidgets('that started Orbit asks too', (tester) async {
      await pumpOrbitApp(
        tester,
        clock: clock(),
        reminderNotifications: FakeReminderNotifications(launchedByTap: true),
      );

      expect(find.text('How are you feeling?'), findsNWidgets(2));
      expect(number(7), findsNWidgets(2), reason: 'the sheet over Today');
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
      await openSettingsPage(tester, 'Reminders');
      await tester.tap(find.text('Daily reminders'));
      await settlePlan(tester);

      expect(settings.reminders.dailyOn, isTrue);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text('21:00'), findsOneWidget);
      expect(find.text('Add a time'), findsOneWidget);
      expect(notifications.scheduled, isNotEmpty);
      expect(tester.takeException(), isNull);

      // Back on Settings the row counts them.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('2 a day'), findsOneWidget);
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
      await openSettingsPage(tester, 'Reminders');
      await tester.scrollUntilVisible(find.text('A day'), 200);
      await tester.pumpAndSettle();

      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();

      expect(settings.reminders.checkInsPerDay, 3);
      expect(find.text('10:00 – 20:00'), findsOneWidget);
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
      await openSettingsPage(tester, 'Reminders');

      await tester.tap(find.text('Daily reminders'));
      await tester.pumpAndSettle();

      expect(find.text('Notifications are off for Orbit'), findsOneWidget);
    });

    testWidgets('blocked ones say so on the row already', (tester) async {
      await pumpOrbitApp(
        tester,
        clock: clock(),
        settings: FakeSettingsRepository(
          reminders: const ReminderSettings(suggested: true, dailyOn: true),
        ),
        reminderNotifications: FakeReminderNotifications(allowed: false),
      );
      await openSettings(tester);
      expect(find.text('Notifications off'), findsOneWidget);
    });

    testWidgets('no row where reminders aren’t supported', (tester) async {
      await pumpOrbitApp(tester, clock: clock());
      await openSettings(tester);

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Reminders'), findsNothing);
    });
  });
}
