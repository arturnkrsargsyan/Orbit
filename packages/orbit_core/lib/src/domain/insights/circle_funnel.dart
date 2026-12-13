import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/people/person.dart';

/// Your circle, narrowing: everyone you keep (not archived), then those
/// you've seen in the last 90, 30 and 7 days. A group counts as seeing
/// everyone in it (Stage 08 answers).
final class CircleFunnel {
  const CircleFunnel({
    required this.people,
    required this.seen90,
    required this.seen30,
    required this.seen7,
  });

  factory CircleFunnel.of(
    List<Person> active,
    List<Interaction> interactions, {
    required LocalDate today,
  }) {
    final ids = {for (final p in active) p.id};
    Set<String> seenWithin(int days) {
      final start = today.addDays(1 - days);
      return {
        for (final interaction in interactions)
          if (!interaction.moment.date.isBefore(start) &&
              !interaction.moment.date.isAfter(today))
            ...interaction.participantIds.where(ids.contains),
      };
    }

    return CircleFunnel(
      people: ids.length,
      seen90: seenWithin(longDays).length,
      seen30: seenWithin(monthDays).length,
      seen7: seenWithin(DateTime.daysPerWeek).length,
    );
  }

  static const int longDays = 90;
  static const int monthDays = 30;

  final int people;
  final int seen90;
  final int seen30;
  final int seen7;
}
