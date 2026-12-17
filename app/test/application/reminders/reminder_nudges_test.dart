import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/reminders/reminder_nudges.dart';
import 'package:orbit/application/reminders/reminder_scheduler.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_reminder_notifications.dart';

void main() {
  late FakeSettingsRepository settings;
  late FakeReminderNotifications notifications;

  setUp(() {
    settings = FakeSettingsRepository();
    notifications = FakeReminderNotifications();
  });

  ReminderNudges nudges() => ReminderNudges(
    settings,
    notifications,
    ReminderScheduler(
      settings,
      FakeMoodRepository(),
      notifications,
      FakeClock(nowUtc: DateTime.utc(2026, 12, 17, 4)),
    ),
  );

  test('suggests once five moods are logged', () async {
    expect(await nudges().shouldSuggest(moodCount: 4), isFalse);
    expect(await nudges().shouldSuggest(moodCount: 5), isTrue);
  });

  test('Not now is final', () async {
    await nudges().decline();

    expect(settings.reminders.suggested, isTrue);
    expect(settings.reminders.anyOn, isFalse);
    expect(await nudges().shouldSuggest(moodCount: 5), isFalse);
  });

  test('Turn on turns every kind on and schedules them', () async {
    expect(await nudges().accept(), isTrue);

    expect(settings.reminders.dailyOn, isTrue);
    expect(settings.reminders.checkInsOn, isTrue);
    expect(settings.reminders.followUpOn, isTrue);
    expect(notifications.scheduled, isNotEmpty);
  });

  test('refused notifications leave them off, and ask no more', () async {
    notifications.allowed = false;

    expect(await nudges().accept(), isFalse);

    expect(settings.reminders.anyOn, isFalse);
    expect(settings.reminders.suggested, isTrue);
  });

  test('not suggested when already on, or without notifications', () async {
    settings.reminders = const ReminderSettings(dailyOn: true);
    expect(await nudges().shouldSuggest(moodCount: 5), isFalse);

    settings.reminders = const ReminderSettings();
    notifications = FakeReminderNotifications(isSupported: false);
    expect(await nudges().shouldSuggest(moodCount: 5), isFalse);
  });
}
