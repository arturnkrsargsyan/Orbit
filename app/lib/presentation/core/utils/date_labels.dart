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
}
