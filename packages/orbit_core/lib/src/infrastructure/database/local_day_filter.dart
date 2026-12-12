import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';

const int _msPerMinute = 60000;
const int _maxOffsetMs = 18 * 60 * _msPerMinute;

/// Rows whose own local day (UTC time + their saved offset) is within
/// [from]..[to], both included (vault: D006 Time and dates).
///
/// The first condition is a wide range on the indexed UTC column; the second
/// is the exact check on wall-clock time.
Expression<bool> localDayFilter(
  Expression<int> occurredAt,
  Expression<int> offsetMinutes,
  LocalDate from,
  LocalDate to,
) {
  final start = from.wallMillis;
  final end = to.addDays(1).wallMillis;
  final wallTime = occurredAt + offsetMinutes * const Constant(_msPerMinute);
  return occurredAt.isBetweenValues(start - _maxOffsetMs, end + _maxOffsetMs) &
      wallTime.isBiggerOrEqualValue(start) &
      wallTime.isSmallerThanValue(end);
}
