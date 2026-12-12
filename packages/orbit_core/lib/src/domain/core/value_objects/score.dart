import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';

/// A value on Orbit's one scale, 1–10: mood, how an interaction went,
/// closeness and desired closeness.
@immutable
final class Score implements Comparable<Score> {
  /// For values known to be valid (constants, database rows). Throws a
  /// [RangeError] otherwise; use [validate] for user input.
  Score(this.value) {
    RangeError.checkValueInInterval(value, min, max, 'value');
  }

  static const int min = 1;
  static const int max = 10;

  final int value;

  static Result<Score> validate(int value) => value >= min && value <= max
      ? Right(Score(value))
      : Left(ValidationFailure('A score must be $min–$max, got $value'));

  @override
  int compareTo(Score other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) => other is Score && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Score($value)';
}
