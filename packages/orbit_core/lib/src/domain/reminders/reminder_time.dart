import 'package:meta/meta.dart';

/// A time of day on the wall clock, like 09:00, for reminders (vault: D047).
/// No date and no zone: it means that time wherever you are.
@immutable
final class ReminderTime implements Comparable<ReminderTime> {
  const ReminderTime.hm(int hour, int minute)
    : this._(hour * Duration.minutesPerHour + minute);

  /// Minutes since midnight, as stored.
  factory ReminderTime.fromMinuteOfDay(int minuteOfDay) {
    RangeError.checkValueInInterval(minuteOfDay, 0, lastMinute, 'minuteOfDay');
    return ReminderTime._(minuteOfDay);
  }

  const ReminderTime._(this.minuteOfDay);

  /// 23:59.
  static const int lastMinute = Duration.minutesPerDay - 1;

  final int minuteOfDay;

  int get hour => minuteOfDay ~/ Duration.minutesPerHour;
  int get minute => minuteOfDay % Duration.minutesPerHour;

  @override
  int compareTo(ReminderTime other) => minuteOfDay.compareTo(other.minuteOfDay);

  @override
  bool operator ==(Object other) =>
      other is ReminderTime && other.minuteOfDay == minuteOfDay;

  @override
  int get hashCode => minuteOfDay.hashCode;

  @override
  String toString() =>
      '${'$hour'.padLeft(2, '0')}:${'$minute'.padLeft(2, '0')}';
}
