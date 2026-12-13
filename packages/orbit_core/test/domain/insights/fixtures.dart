import 'package:orbit_core/orbit_core.dart';

/// Saturday 12 December 2026; the week started on Monday 7 December.
final LocalDate today = LocalDate(2026, 12, 12);

LocalDate daysAgo(int days) => today.addDays(-days);

LocalMoment at(LocalDate day, int hour, {Duration offset = Duration.zero}) =>
    LocalMoment.fromLocal(DateTime(day.year, day.month, day.day, hour), offset);

/// Noon today, the moment reports are built at.
LocalMoment get now => at(today, 12);

var _ids = 0;

MoodEntry mood(
  LocalDate day,
  int score, {
  int hour = 9,
  List<Tag> tags = const [],
  Duration offset = Duration.zero,
}) => MoodEntry(
  id: 'm${_ids++}',
  moment: at(day, hour, offset: offset),
  score: Score(score),
  tags: tags,
);

Interaction talk(
  LocalDate day,
  Set<String> people, {
  int hour = 12,
  int? rating,
  InteractionType type = InteractionType.inPerson,
  List<Tag> tags = const [],
}) => Interaction(
  id: 'i${_ids++}',
  moment: at(day, hour),
  type: type,
  participantIds: people,
  rating: rating == null ? null : Score(rating),
  tags: tags,
);

/// [talk], with a mood of [before] an hour earlier and [after] an hour
/// later: one usable before-and-after point.
(Interaction, List<MoodEntry>) moodTalk(
  LocalDate day,
  Set<String> people, {
  required int before,
  required int after,
  int? rating,
  InteractionType type = InteractionType.inPerson,
}) => (
  talk(day, people, rating: rating, type: type),
  [mood(day, before, hour: 11), mood(day, after, hour: 13)],
);

Person person(
  String id, {
  int closeness = 5,
  int? desired,
  bool archived = false,
}) => Person(
  id: id,
  name: id,
  closeness: Score(closeness),
  desiredCloseness: desired == null ? null : Score(desired),
  createdAt: DateTime.utc(2026),
  archivedAt: archived ? DateTime.utc(2026) : null,
);

Tag tag(String label, TagKind kind) =>
    Tag(id: '$kind-$label', kind: kind, label: label);

Plan plan(
  Set<String> people,
  PlanStatus status, {
  DateTime? endedAt,
  DateTime? createdAt,
}) => Plan(
  id: 'p${_ids++}',
  title: 'plan',
  when: PlanWhen.someday,
  status: status,
  personIds: people,
  createdAt: createdAt ?? DateTime.utc(2026),
  endedAt: status == PlanStatus.open ? null : endedAt ?? DateTime.utc(2026),
);
