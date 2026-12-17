import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/application/reminders/reminder_scheduler.dart';
import 'package:orbit/application/reminders/reminder_settings_holder/reminder_settings_holder_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_reminder_notifications.dart';
import '../../helpers/fake_widget_setup.dart';

void main() {
  late FakeSettingsRepository settings;
  late FakeReminderNotifications notifications;
  late FakeWidgetSetup setup;

  setUp(() {
    settings = FakeSettingsRepository();
    notifications = FakeReminderNotifications();
    setup = FakeWidgetSetup();
  });

  Future<ReminderSettingsHolderCubit> loaded() async {
    final cubit = ReminderSettingsHolderCubit(
      settings,
      notifications,
      ReminderScheduler(
        settings,
        FakeMoodRepository(),
        notifications,
        FakeClock(nowUtc: DateTime.utc(2026, 12, 17, 4)),
      ),
      setup,
    );
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  test(
    'turning the first kind on asks the phone, then saves and plans',
    () async {
      final cubit = await loaded();

      await cubit.setDaily(on: true);

      expect(notifications.permissionRequests, 1);
      expect(settings.reminders.dailyOn, isTrue);
      // Changing them here answers the suggestion too.
      expect(settings.reminders.suggested, isTrue);
      expect(notifications.scheduled, isNotEmpty);

      await cubit.setFollowUp(on: true);
      expect(notifications.permissionRequests, 1);
    },
  );

  test('refused notifications keep them off and say so', () async {
    notifications.allowed = false;
    final cubit = await loaded();

    await cubit.setCheckIns(on: true);

    expect(settings.reminders.checkInsOn, isFalse);
    expect(cubit.state.notificationsBlocked, isTrue);
  });

  test('notifications turned off in the phone’s settings show', () async {
    settings.reminders = const ReminderSettings(dailyOn: true);
    notifications.allowed = false;

    final cubit = await loaded();

    expect(cubit.state.notificationsBlocked, isTrue);
  });

  test('daily times: added in order, up to four, never zero', () async {
    final cubit = await loaded();

    await cubit.addDailyTime(const ReminderTime.hm(13, 0));
    expect(cubit.state.settings.dailyTimes, const [
      ReminderTime.hm(9, 0),
      ReminderTime.hm(13, 0),
      ReminderTime.hm(21, 0),
    ]);

    await cubit.addDailyTime(const ReminderTime.hm(13, 0));
    await cubit.addDailyTime(const ReminderTime.hm(17, 0));
    await cubit.addDailyTime(const ReminderTime.hm(19, 0));
    expect(
      cubit.state.settings.dailyTimes,
      hasLength(ReminderSettings.maxDailyTimes),
    );

    for (final time in [...cubit.state.settings.dailyTimes]) {
      await cubit.removeDailyTime(time);
    }
    expect(cubit.state.settings.dailyTimes, hasLength(1));
  });

  test('a changed time keeps the list in order', () async {
    final cubit = await loaded();

    await cubit.changeDailyTime(
      const ReminderTime.hm(21, 0),
      const ReminderTime.hm(7, 30),
    );

    expect(settings.reminders.dailyTimes, const [
      ReminderTime.hm(7, 30),
      ReminderTime.hm(9, 0),
    ]);
  });

  test('the check-in window must end after it starts', () async {
    final cubit = await loaded();

    await cubit.setWindow(
      const ReminderTime.hm(18, 0),
      const ReminderTime.hm(9, 0),
    );
    expect(cubit.state.settings.windowStart, const ReminderTime.hm(10, 0));

    await cubit.setWindow(
      const ReminderTime.hm(9, 0),
      const ReminderTime.hm(18, 0),
    );
    expect(settings.reminders.windowEnd, const ReminderTime.hm(18, 0));
  });

  test('Autostart is read for Xiaomi phones', () async {
    setup.autostartState = AutostartState.blocked;

    final cubit = await loaded();

    expect(cubit.state.autostart, AutostartState.blocked);
  });

  test('nothing to show where reminders aren’t supported', () async {
    notifications = FakeReminderNotifications(isSupported: false);

    final cubit = await loaded();

    expect(cubit.state.isSupported, isFalse);
  });
}
