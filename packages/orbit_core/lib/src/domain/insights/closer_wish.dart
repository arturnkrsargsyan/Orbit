import 'package:orbit_core/src/domain/insights/person_frequency.dart';
import 'package:orbit_core/src/domain/people/person.dart';

/// Someone you'd like to be closer to (desired closeness above closeness),
/// with how often you've seen them lately against your usual: "you'd like
/// to be closer to Ani (9), and you've seen her twice in 2 months, less
/// than usual" (Stage 08 answers).
final class CloserWish {
  const CloserWish({required this.person, required this.frequency});

  final Person person;

  /// Over the last 60 days.
  final PersonFrequency frequency;

  @override
  String toString() =>
      '${person.name}: ${person.closeness.value} → '
      '${person.desiredCloseness?.value}, $frequency';
}
