import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/partial_date.dart';

/// How precisely a plan's time is known.
enum PlanWhenKind { someday, year, month, day }

/// When a plan should happen: someday, a year ("in 2027"), a month ("in
/// March 2027") or a day (vault: Stage 07 answers).
///
/// Unlike a birthday, the year is always known once anything is: a plan
/// happens once.
@immutable
final class PlanWhen {
  const PlanWhen._({this.year, this.month, this.day});

  /// No time set.
  static const PlanWhen someday = PlanWhen._();

  /// Month needs a year, a day needs a month, and the day must exist.
  static Result<PlanWhen> validate({int? year, int? month, int? day}) {
    if (month != null && year == null) {
      return const Left(ValidationFailure('A plan month needs a year'));
    }
    return PartialDate.validate(
      day: day,
      month: month,
      year: year,
    ).map((_) => PlanWhen._(year: year, month: month, day: day));
  }

  /// For values known to be valid (database rows). Throws otherwise.
  factory PlanWhen({int? year, int? month, int? day}) => validate(
    year: year,
    month: month,
    day: day,
  ).getOrElse((failure) => throw ArgumentError(failure.message));

  factory PlanWhen.inYear(int year) => PlanWhen(year: year);

  factory PlanWhen.inMonth(int year, int month) =>
      PlanWhen(year: year, month: month);

  factory PlanWhen.onDay(LocalDate day) =>
      PlanWhen(year: day.year, month: day.month, day: day.day);

  final int? year;
  final int? month;
  final int? day;

  PlanWhenKind get kind => day != null
      ? PlanWhenKind.day
      : month != null
      ? PlanWhenKind.month
      : year != null
      ? PlanWhenKind.year
      : PlanWhenKind.someday;

  /// The first day it can happen on; null for someday.
  LocalDate? get start {
    final year = this.year;
    if (year == null) return null;
    return LocalDate(year, month ?? 1, day ?? 1);
  }

  /// The last day it can happen on; null for someday.
  LocalDate? get end {
    final year = this.year;
    if (year == null) return null;
    final month = this.month;
    if (month == null) return LocalDate(year, 12, 31);
    return LocalDate(year, month, day ?? LocalDate.daysInMonth(year, month));
  }

  /// The exact day, for a day plan.
  LocalDate? get date => kind == PlanWhenKind.day ? start : null;

  /// Its time has fully passed by [today]: an open plan is then "still
  /// open". Someday never passes.
  bool hasPassed(LocalDate today) => end?.isBefore(today) ?? false;

  @override
  bool operator ==(Object other) =>
      other is PlanWhen &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => 'PlanWhen(year: $year, month: $month, day: $day)';
}
