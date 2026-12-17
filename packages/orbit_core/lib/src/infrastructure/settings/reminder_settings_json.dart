import 'package:orbit_core/src/domain/reminders/reminder_settings.dart';
import 'package:orbit_core/src/domain/reminders/reminder_time.dart';

/// [ReminderSettings] as stored in the settings table: times as minutes
/// since midnight. Missing or broken values fall back to the defaults, so
/// an older or damaged entry never stops Orbit.
abstract final class ReminderSettingsJson {
  static Map<String, Object?> toJson(ReminderSettings s) => {
    'dailyOn': s.dailyOn,
    'dailyTimes': [for (final t in s.dailyTimes) t.minuteOfDay],
    'checkInsOn': s.checkInsOn,
    'checkInsPerDay': s.checkInsPerDay,
    'windowStart': s.windowStart.minuteOfDay,
    'windowEnd': s.windowEnd.minuteOfDay,
    'followUpOn': s.followUpOn,
    'suggested': s.suggested,
  };

  static ReminderSettings fromJson(Map<String, Object?> json) {
    const defaults = ReminderSettings();
    final times = json['dailyTimes'];
    return ReminderSettings(
      dailyOn: _bool(json['dailyOn']) ?? defaults.dailyOn,
      dailyTimes: times is List
          ? [for (final m in times) ?_time(m)]
          : defaults.dailyTimes,
      checkInsOn: _bool(json['checkInsOn']) ?? defaults.checkInsOn,
      checkInsPerDay: switch (json['checkInsPerDay']) {
        final int n
            when n >= ReminderSettings.minCheckInsPerDay &&
                n <= ReminderSettings.maxCheckInsPerDay =>
          n,
        _ => defaults.checkInsPerDay,
      },
      windowStart: _time(json['windowStart']) ?? defaults.windowStart,
      windowEnd: _time(json['windowEnd']) ?? defaults.windowEnd,
      followUpOn: _bool(json['followUpOn']) ?? defaults.followUpOn,
      suggested: _bool(json['suggested']) ?? defaults.suggested,
    );
  }

  static bool? _bool(Object? value) => value is bool ? value : null;

  static ReminderTime? _time(Object? value) =>
      value is int && value >= 0 && value <= ReminderTime.lastMinute
      ? ReminderTime.fromMinuteOfDay(value)
      : null;
}
