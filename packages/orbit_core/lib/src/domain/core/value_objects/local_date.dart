import 'package:meta/meta.dart';

/// A calendar day with no time and no time zone, e.g. the day a mood
/// belongs to (vault: D006 Time and dates).
@immutable
final class LocalDate implements Comparable<LocalDate> {
  /// Normalises overflow, so `LocalDate(2026, 1, 32)` is 1 February.
  factory LocalDate(int year, int month, int day) {
    final normalised = DateTime.utc(year, month, day);
    return LocalDate._(normalised.year, normalised.month, normalised.day);
  }

  const LocalDate._(this.year, this.month, this.day);

  /// The date part of a wall-clock [dateTime], ignoring its time zone flag.
  factory LocalDate.of(DateTime dateTime) =>
      LocalDate._(dateTime.year, dateTime.month, dateTime.day);

  final int year;
  final int month;
  final int day;

  LocalDate addDays(int days) => LocalDate(year, month, day + days);

  /// Monday is 1, Sunday 7, like [DateTime.weekday].
  int get weekday => _utcMidnight.weekday;

  /// The Monday of this date's week (weeks start on Monday).
  LocalDate get startOfWeek => addDays(1 - weekday);

  /// Whole days from this date to [other]; negative if [other] is earlier.
  int daysUntil(LocalDate other) =>
      other._utcMidnight.difference(_utcMidnight).inDays;

  bool isBefore(LocalDate other) => compareTo(other) < 0;
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  /// Midnight of this day as a UTC [DateTime]. Used as a "wall clock" value:
  /// its fields are the local date, not a real instant.
  DateTime get _utcMidnight => DateTime.utc(year, month, day);

  /// Milliseconds of this day's midnight on the wall-clock scale used for
  /// day queries (UTC millis + offset).
  int get wallMillis => _utcMidnight.millisecondsSinceEpoch;

  static bool isLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

  static int daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  @override
  int compareTo(LocalDate other) => _utcMidnight.compareTo(other._utcMidnight);

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}
