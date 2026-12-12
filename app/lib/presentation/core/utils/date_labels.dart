import 'package:orbit_core/orbit_core.dart';

/// English date labels (vault: D013 English only).
abstract final class DateLabels {
  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// "Thursday, 11 December".
  static String weekdayDayMonth(DateTime local) =>
      '${_weekdays[local.weekday - 1]}, ${local.day} ${_months[local.month - 1]}';

  /// The big title for [day]: "Today", "Yesterday", a weekday within the last
  /// week, otherwise "3 December" (with the year when it isn't this year).
  static String dayTitle(LocalDate day, LocalDate today) {
    final daysAgo = day.daysUntil(today);
    if (daysAgo == 0) return 'Today';
    if (daysAgo == 1) return 'Yesterday';
    if (daysAgo > 1 && daysAgo < 7) return _weekdays[_weekday(day) - 1];
    final dayMonth = '${day.day} ${_months[day.month - 1]}';
    return day.year == today.year ? dayMonth : '$dayMonth ${day.year}';
  }

  /// "Thursday, 11 December", with the year when it isn't this year.
  static String fullDate(LocalDate day, LocalDate today) {
    final label =
        '${_weekdays[_weekday(day) - 1]}, ${day.day} ${_months[day.month - 1]}';
    return day.year == today.year ? label : '$label ${day.year}';
  }

  /// "Sat, 12 Dec", with the year when it isn't this year. For narrow screens.
  static String compactDate(LocalDate day, LocalDate today) {
    final label =
        '${_weekdays[_weekday(day) - 1].substring(0, 3)}, ${day.day} '
        '${_months[day.month - 1].substring(0, 3)}';
    return day.year == today.year ? label : '$label ${day.year}';
  }

  /// Short, for chips: "Today", "Yesterday", "Wed 10 Dec" (+ year if needed).
  static String shortDay(LocalDate day, LocalDate today) {
    final daysAgo = day.daysUntil(today);
    if (daysAgo == 0) return 'Today';
    if (daysAgo == 1) return 'Yesterday';
    final label =
        '${_weekdays[_weekday(day) - 1].substring(0, 3)} ${day.day} '
        '${_months[day.month - 1].substring(0, 3)}';
    return day.year == today.year ? label : '$label ${day.year}';
  }

  /// "UTC+4", "UTC+5:30", "UTC−3", "UTC".
  static String utcOffset(Duration offset) {
    final minutes = offset.inMinutes;
    if (minutes == 0) return 'UTC';
    final sign = minutes > 0 ? '+' : '−';
    final hours = minutes.abs() ~/ 60;
    final rest = minutes.abs() % 60;
    return rest == 0
        ? 'UTC$sign$hours'
        : 'UTC$sign$hours:${rest.toString().padLeft(2, '0')}';
  }

  static int _weekday(LocalDate day) =>
      DateTime.utc(day.year, day.month, day.day).weekday;
}
