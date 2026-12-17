import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_mood_widget.dart';
import '../../helpers/fake_reminder_notifications.dart';
import '../../helpers/fake_widget_setup.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  /// A phone with the widget and reminders unless said otherwise.
  Future<FakeSettingsRepository> welcomed(
    WidgetTester tester, {
    Size size = const Size(400, 800),
    FakeWidgetSetup? widgetSetup,
    FakeReminderNotifications? notifications,
    bool phone = true,
  }) async {
    final settings = FakeSettingsRepository(welcomeSeen: false);
    await pumpOrbitApp(
      tester,
      clock: FakeClock(nowUtc: DateTime.utc(2026, 12, 17, 9)),
      settings: settings,
      showWelcome: true,
      size: size,
      moodWidget: FakeMoodWidget(isSupported: phone),
      widgetSetup: widgetSetup ?? FakeWidgetSetup(),
      reminderNotifications:
          notifications ?? FakeReminderNotifications(isSupported: phone),
    );
    return settings;
  }

  /// Scrolls to it first: the reminders page is taller than a small phone.
  Future<void> tapAndSettle(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  /// The reminders page saves through the scheduler, which reads the
  /// newest mood from a fake stream that closes on the real event loop.
  Future<void> settlePlan(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  testWidgets('first launch opens the welcome, noted as seen', (tester) async {
    final settings = await welcomed(tester);
    expect(find.text('Welcome to Orbit'), findsOneWidget);
    expect(settings.welcomeSeen, isTrue);
  });

  testWidgets('every page in order, then a first step, at phone width', (
    tester,
  ) async {
    await welcomed(tester, size: const Size(320, 568));
    await tapAndSettle(tester, 'Next');
    expect(find.text('Private by design'), findsOneWidget);
    await tapAndSettle(tester, 'Next');
    expect(find.text('Log from your home screen'), findsOneWidget);
    expect(find.text('Add widget'), findsOneWidget);
    await tapAndSettle(tester, 'Not now');
    expect(find.text('A gentle reminder?'), findsOneWidget);
    expect(find.text('Turn on reminders'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tapAndSettle(tester, 'Not now');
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
    while (find.text('Log your first mood').evaluate().isEmpty) {
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
    }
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

  testWidgets('without the widget or reminders, their pages are left out', (
    tester,
  ) async {
    await welcomed(tester, phone: false);
    await tapAndSettle(tester, 'Next');
    await tapAndSettle(tester, 'Next');
    expect(find.text('Start with one thing'), findsOneWidget);
  });

  group('the widget page', () {
    Future<void> toWidgetPage(WidgetTester tester) async {
      await tapAndSettle(tester, 'Next');
      await tapAndSettle(tester, 'Next');
    }

    testWidgets('Add widget places it, and it isn’t suggested again', (
      tester,
    ) async {
      final setup = FakeWidgetSetup();
      final settings = await welcomed(tester, widgetSetup: setup);
      await toWidgetPage(tester);

      await tapAndSettle(tester, 'Add widget');

      expect(setup.pins, 1);
      expect(settings.widgetPrompts.suggested, isTrue);
      expect(find.text('A gentle reminder?'), findsOneWidget);
    });

    testWidgets('Not now leaves the later suggestion', (tester) async {
      final settings = await welcomed(tester);
      await toWidgetPage(tester);

      await tapAndSettle(tester, 'Not now');

      expect(settings.widgetPrompts.suggested, isFalse);
    });

    testWidgets('where it can’t be placed, it says how', (tester) async {
      await welcomed(tester, widgetSetup: FakeWidgetSetup(pinSupported: false));
      await toWidgetPage(tester);

      expect(find.textContaining('Widgets → Orbit'), findsOneWidget);
      expect(find.text('Add widget'), findsNothing);
      await tapAndSettle(tester, 'Next');
      expect(find.text('A gentle reminder?'), findsOneWidget);
    });

    testWidgets('on Xiaomi it says Autostart comes next', (tester) async {
      await welcomed(
        tester,
        widgetSetup: FakeWidgetSetup(autostartState: AutostartState.blocked),
      );
      await toWidgetPage(tester);

      expect(find.textContaining('Autostart'), findsOneWidget);
    });
  });

  group('the reminders page', () {
    Future<void> toRemindersPage(WidgetTester tester) async {
      await tapAndSettle(tester, 'Next');
      await tapAndSettle(tester, 'Next');
      await tapAndSettle(tester, 'Not now');
    }

    testWidgets('turns on what is ticked, after asking the phone', (
      tester,
    ) async {
      final notifications = FakeReminderNotifications();
      final settings = await welcomed(tester, notifications: notifications);
      await toRemindersPage(tester);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text('21:00'), findsOneWidget);

      await tapAndSettle(tester, 'A random check-in or two');
      await tester.tap(find.text('Turn on reminders'));
      await settlePlan(tester);

      expect(notifications.permissionRequests, 1);
      expect(settings.reminders.dailyOn, isTrue);
      expect(settings.reminders.checkInsOn, isFalse);
      expect(settings.reminders.followUpOn, isTrue);
      expect(settings.reminders.suggested, isTrue);
      expect(notifications.scheduled, isNotEmpty);
      expect(find.text('Start with one thing'), findsOneWidget);
    });

    testWidgets('nothing ticked: nothing to turn on', (tester) async {
      await welcomed(tester);
      await toRemindersPage(tester);

      await tapAndSettle(tester, 'Morning and evening');
      await tapAndSettle(tester, 'A random check-in or two');
      await tapAndSettle(tester, 'Again later, after a low mood');

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Turn on reminders'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('refused notifications: off, said so, and on to the start', (
      tester,
    ) async {
      final settings = await welcomed(
        tester,
        notifications: FakeReminderNotifications(allowed: false),
      );
      await toRemindersPage(tester);

      await tapAndSettle(tester, 'Turn on reminders');

      expect(settings.reminders.anyOn, isFalse);
      expect(find.textContaining('Notifications are off'), findsOneWidget);
      expect(find.text('Start with one thing'), findsOneWidget);
    });

    testWidgets('Not now leaves the later suggestion', (tester) async {
      final settings = await welcomed(tester);
      await toRemindersPage(tester);

      await tapAndSettle(tester, 'Not now');

      expect(settings.reminders, const ReminderSettings());
    });
  });
}
