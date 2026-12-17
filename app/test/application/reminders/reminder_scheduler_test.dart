import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/reminders/reminder_scheduler.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_reminder_notifications.dart';

void main() {
  const offset = Duration(hours: 4);
  late FakeClock clock;
  late FakeSettingsRepository settings;
  late FakeMoodRepository moods;
  late FakeReminderNotifications notifications;

  setUp(() {
    // 08:00 in Yerevan.
    clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 17, 4), utcOffset: offset);
    settings = FakeSettingsRepository(
      reminders: const ReminderSettings(dailyOn: true),
    );
    moods = FakeMoodRepository();
    notifications = FakeReminderNotifications();
  });

  ReminderScheduler scheduler({bool supported = true}) => ReminderScheduler(
    settings,
    moods,
    supported ? notifications : FakeReminderNotifications(isSupported: false),
    clock,
  );

  test('schedules the plan with its words', () async {
    await scheduler().replan();

    expect(notifications.scheduled, hasLength(ReminderPlanner.planDays * 2));
    // 09:00 local.
    expect(notifications.scheduled.first.at, DateTime.utc(2026, 12, 17, 5));
    expect(notifications.scheduled.first.title, isNotEmpty);
  });

  test('clears everything once every kind is off', () async {
    await scheduler().replan();
    settings.reminders = const ReminderSettings();

    await scheduler().replan();

    expect(notifications.scheduled, isEmpty);
  });

  test('a logged mood plans again: no reminder within the hour', () async {
    final s = scheduler()..start();
    await pumpEventQueue();
    expect(notifications.scheduled.first.at, DateTime.utc(2026, 12, 17, 5));

    clock.setNow(DateTime.utc(2026, 12, 17, 4, 30));
    await moods.create(
      MoodInput(moment: LocalMoment.now(clock), score: Score(7)),
    );
    await pumpEventQueue();

    // Logged 08:30: 09:00 is skipped, 21:00 comes.
    expect(notifications.scheduled.first.at, DateTime.utc(2026, 12, 17, 17));
    await s.dispose();
  });

  test('does nothing where reminders aren’t supported', () async {
    final s = scheduler(supported: false)..start();
    await s.replan();

    expect(notifications.replacements, 0);
    await s.dispose();
  });
}
