import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/reminders/reminder_time.dart';

part 'reminder_settings.freezed.dart';

/// Which mood reminders this phone gives, and when (vault: D047). All off
/// until you turn them on; kept per device, never synced.
@freezed
abstract class ReminderSettings with _$ReminderSettings {
  const factory ReminderSettings({
    /// Reminders at the same times every day.
    @Default(false) bool dailyOn,
    @Default([ReminderTime.hm(9, 0), ReminderTime.hm(21, 0)])
    List<ReminderTime> dailyTimes,

    /// "How are you feeling right now?" at random times in a window.
    @Default(false) bool checkInsOn,
    @Default(2) int checkInsPerDay,
    @Default(ReminderTime.hm(10, 0)) ReminderTime windowStart,
    @Default(ReminderTime.hm(20, 0)) ReminderTime windowEnd,

    /// "Did things get better?" a while after a low mood.
    @Default(false) bool followUpOn,

    /// The one-time "want reminders?" suggestion was answered.
    @Default(false) bool suggested,
  }) = _ReminderSettings;

  const ReminderSettings._();

  /// More times would run past iOS's 64 waiting notifications over the
  /// planned week.
  static const int maxDailyTimes = 4;

  /// A choice of 1–3: more would stop feeling like a gentle nudge.
  static const int minCheckInsPerDay = 1;
  static const int maxCheckInsPerDay = 3;

  bool get anyOn => dailyOn || checkInsOn || followUpOn;
}
