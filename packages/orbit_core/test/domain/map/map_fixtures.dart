import 'package:orbit_core/orbit_core.dart';

import '../insights/fixtures.dart';

var _links = 0;

/// "[from] is [to]'s [label]".
Relation link(String from, String to, [String label = 'friend']) => Relation(
  id: 'r${(_links++).toString().padLeft(4, '0')}',
  fromPersonId: from,
  toPersonId: to,
  label: tag(label, TagKind.relation),
);

/// [id] in the group tags [groups].
Person member(String id, List<String> groups, {int closeness = 5}) => person(
  id,
  closeness: closeness,
).copyWith(tags: [for (final group in groups) tag(group, TagKind.group)]);

/// Links each of [ids] to every other: a tight group.
List<Relation> everyPair(List<String> ids, [String label = 'friend']) => [
  for (var i = 0; i < ids.length; i++)
    for (var j = i + 1; j < ids.length; j++) link(ids[i], ids[j], label),
];

PeopleMap mapOf(
  List<Person> people, [
  List<Relation> links = const [],
  List<Interaction> interactions = const [],
  List<MoodEntry> moods = const [],
]) => PeopleMap.build(
  InsightData(
    moods: moods,
    interactions: interactions,
    people: people,
    plans: const [],
  ),
  links,
  today: today,
);
