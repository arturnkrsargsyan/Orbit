import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/people/person.dart';
import 'package:orbit_core/src/domain/plans/plan.dart';

/// Everything the insights look at, in one snapshot.
final class InsightData {
  InsightData({
    required List<MoodEntry> moods,
    required List<Interaction> interactions,
    required List<Person> people,
    required this.plans,
  }) : moods = [...moods]..sort((a, b) => a.moment.compareTo(b.moment)),
       interactions = [...interactions]
         ..sort((a, b) => a.moment.compareTo(b.moment)),
       people = {for (final person in people) person.id: person};

  /// Oldest first.
  final List<MoodEntry> moods;

  /// Oldest first.
  final List<Interaction> interactions;

  /// Everyone, archived included, by id.
  final Map<String, Person> people;
  final List<Plan> plans;

  static final InsightData empty = InsightData(
    moods: const [],
    interactions: const [],
    people: const [],
    plans: const [],
  );
}
