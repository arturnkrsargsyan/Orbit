import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';

/// A date where any part may be unknown: "14 March", "June 2019", "2019".
/// Used for birthdays and the date you met (vault: D027, D030).
///
/// Rules: a day needs a month; a day must exist in its month (29 February
/// only without a year or in a leap year).
@immutable
final class PartialDate {
  const PartialDate._({this.day, this.month, this.year});

  /// Nothing known.
  static const PartialDate empty = PartialDate._();

  static Result<PartialDate> validate({int? day, int? month, int? year}) {
    if (year != null && (year < 1000 || year > 9999)) {
      return Left(ValidationFailure('Year must have 4 digits, got $year'));
    }
    if (month != null && (month < 1 || month > 12)) {
      return Left(ValidationFailure('Month must be 1–12, got $month'));
    }
    if (day != null) {
      if (month == null) {
        return const Left(ValidationFailure('A day needs a month'));
      }
      final maxDay = year == null
          ? (month == 2 ? 29 : LocalDate.daysInMonth(2000, month))
          : LocalDate.daysInMonth(year, month);
      if (day < 1 || day > maxDay) {
        return Left(
          ValidationFailure('Day $day does not exist in month $month'),
        );
      }
    }
    return Right(PartialDate._(day: day, month: month, year: year));
  }

  /// For values known to be valid (database rows). Throws otherwise.
  factory PartialDate({int? day, int? month, int? year}) => validate(
    day: day,
    month: month,
    year: year,
  ).getOrElse((failure) => throw ArgumentError(failure.message));

  final int? day;
  final int? month;
  final int? year;

  bool get isEmpty => day == null && month == null && year == null;
  bool get hasDayAndMonth => day != null && month != null;

  /// Full years on [today]. Needs the year; without day and month it counts
  /// calendar years only.
  int? yearsOn(LocalDate today) {
    final year = this.year;
    if (year == null) return null;
    var years = today.year - year;
    final month = this.month;
    if (month != null) {
      final day = this.day ?? 1;
      final notYetThisYear =
          today.month < month || (today.month == month && today.day < day);
      if (notYetThisYear) years--;
    }
    return years < 0 ? null : years;
  }

  /// The next time this day and month comes around, on or after [from].
  /// 29 February falls on 28 February in years without it.
  LocalDate? nextAnniversary(LocalDate from) {
    final day = this.day;
    final month = this.month;
    if (day == null || month == null) return null;
    LocalDate inYear(int year) => LocalDate(
      year,
      month,
      day.clamp(1, LocalDate.daysInMonth(year, month)),
    );
    final thisYear = inYear(from.year);
    return thisYear.isBefore(from) ? inYear(from.year + 1) : thisYear;
  }

  @override
  bool operator ==(Object other) =>
      other is PartialDate &&
      other.day == day &&
      other.month == month &&
      other.year == year;

  @override
  int get hashCode => Object.hash(day, month, year);

  @override
  String toString() => 'PartialDate(day: $day, month: $month, year: $year)';
}
