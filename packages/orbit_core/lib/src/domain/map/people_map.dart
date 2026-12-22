import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/insights/insight_data.dart';
import 'package:orbit_core/src/domain/insights/mood_effect.dart';
import 'package:orbit_core/src/domain/insights/person_effect.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/map/map_group.dart';
import 'package:orbit_core/src/domain/map/map_person.dart';
import 'package:orbit_core/src/domain/people/person.dart';
import 'package:orbit_core/src/domain/relations/relation.dart';

/// Everything the Map tab draws, worked out from one snapshot (vault: D037
/// People map as a sky). Pure: same data and day, same map.
///
/// Archived people and their relations are left out.
final class PeopleMap {
  PeopleMap._({
    required this.people,
    required this.links,
    required this.groups,
  });

  factory PeopleMap.build(
    InsightData data,
    Iterable<Relation> relations, {
    required LocalDate today,
  }) {
    final active = [
      for (final person in data.people.values)
        if (!person.isArchived) person,
    ]..sort((a, b) => a.id.compareTo(b.id));
    final ids = {for (final person in active) person.id};

    final byPerson = <String, List<Interaction>>{};
    for (final interaction in data.interactions) {
      for (final id in interaction.participantIds) {
        if (ids.contains(id)) (byPerson[id] ??= []).add(interaction);
      }
    }

    // The size window is the last [MapPerson.sizeDays] days, today
    // included.
    final sizeStart = today.addDays(1 - MapPerson.sizeDays);
    final recentCounts = {
      for (final id in ids)
        id: (byPerson[id] ?? const <Interaction>[])
            .where((i) => !i.moment.date.isBefore(sizeStart))
            .length,
    };
    final busiest = recentCounts.values.fold(0, (a, b) => a > b ? a : b);
    // Sorted once for everyone's lift, not once a person.
    final moods = MoodEffect.sortByMoment(data.moods);

    MapPerson dotOf(Person person) {
      final interactions = byPerson[person.id] ?? const <Interaction>[];
      LocalDate? lastSeen;
      for (final interaction in interactions) {
        final date = interaction.moment.date;
        if (lastSeen == null || date.isAfter(lastSeen)) lastSeen = date;
      }
      final count = recentCounts[person.id]!;
      return MapPerson(
        person: person,
        recentCount: count,
        size: busiest == 0 ? 0 : count / busiest,
        lift: interactions.isEmpty
            ? null
            : PersonEffect.liftOf(MoodEffect.ofSorted(interactions, moods)),
        lastSeen: lastSeen,
        recency: MapPerson.recencyOf(lastSeen, today),
      );
    }

    final people = [for (final person in active) dotOf(person)];

    final links = [
      for (final relation in relations)
        if (relation.fromPersonId != relation.toPersonId &&
            ids.contains(relation.fromPersonId) &&
            ids.contains(relation.toPersonId))
          relation,
    ]..sort((a, b) => a.id.compareTo(b.id));

    return PeopleMap._(
      people: people,
      links: links,
      groups: MapGroup.islandsOf(active, links),
    );
  }

  /// Sorted by id.
  final List<MapPerson> people;

  /// Relations between people on the map, sorted by id.
  final List<Relation> links;

  /// The islands: group tags first, then relations (vault: D048). Sorted
  /// by id.
  final List<MapGroup> groups;

  bool get isEmpty => people.isEmpty;

  /// [personId]'s relations, either way round.
  List<Relation> linksOf(String personId) => [
    for (final link in links)
      if (link.fromPersonId == personId || link.toPersonId == personId) link,
  ];
}
