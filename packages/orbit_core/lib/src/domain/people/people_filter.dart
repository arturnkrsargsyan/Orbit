import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/map/map_person.dart';
import 'package:orbit_core/src/domain/people/person.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';

part 'people_filter.freezed.dart';

/// "Desired closeness" as a filter: the gap between how close you are and
/// how close you'd like to be says more than the number itself (D028).
enum DesiredGapFilter {
  /// Desired closeness above closeness.
  closer,

  /// Desired closeness below closeness.
  distance,

  /// Desired closeness set and equal to closeness.
  content;

  /// Never matches someone without a desired closeness.
  bool matches(Person person) {
    final desired = person.desiredCloseness?.value;
    if (desired == null) return false;
    final closeness = person.closeness.value;
    return switch (this) {
      closer => desired > closeness,
      distance => desired < closeness,
      content => desired == closeness,
    };
  }
}

/// How long since you last met, in the same steps the map's dots fade by
/// ([MapRecency]), so what you filter is what you see there.
enum LastSeenFilter {
  /// Met within [MapPerson.recentDays].
  lastMonth,

  /// Not met within [MapPerson.recentDays], or never.
  notInAMonth,

  /// Not met within [MapPerson.fadingDays], or never.
  notInThreeMonths,

  /// Never met since you added them.
  never;

  bool matches(LocalDate? lastSeen, LocalDate today) {
    final recency = MapPerson.recencyOf(lastSeen, today);
    return switch (this) {
      lastMonth => recency == MapRecency.recent,
      notInAMonth => recency != MapRecency.recent,
      notInThreeMonths => recency == MapRecency.faded,
      never => lastSeen == null,
    };
  }
}

/// Who the People tab is about right now, on the list and on the map alike
/// (vault: D054). The list leaves everyone else out; the map fades them, so
/// nobody moves. Empty means everyone not archived.
@freezed
abstract class PeopleFilter with _$PeopleFilter {
  const factory PeopleFilter({
    /// Tags of the same kind widen (friend OR colleague); different kinds
    /// narrow (… AND kind).
    @Default(<Tag>{}) Set<Tag> tags,
    @Default(Score.min) int minCloseness,
    @Default(Score.max) int maxCloseness,
    DesiredGapFilter? desiredGap,
    LastSeenFilter? lastSeen,

    /// Archived people instead of everyone else. The list only: the map
    /// never shows them (see [onMap]).
    @Default(false) bool showArchived,
  }) = _PeopleFilter;

  const PeopleFilter._();

  /// The part of this filter that means something on the map.
  PeopleFilter get onMap => copyWith(showArchived: false);

  bool get hasClosenessRange =>
      minCloseness != Score.min || maxCloseness != Score.max;

  /// How many filters are on, for the badge on the filter button.
  int get activeCount =>
      tags.length +
      (hasClosenessRange ? 1 : 0) +
      (desiredGap == null ? 0 : 1) +
      (lastSeen == null ? 0 : 1) +
      (showArchived ? 1 : 0);

  bool get isEmpty => activeCount == 0;

  /// [lastSeen] is the day you last met [person]; null if never.
  bool matches(
    Person person, {
    required LocalDate? lastSeen,
    required LocalDate today,
  }) {
    if (person.isArchived != showArchived) return false;

    final closeness = person.closeness.value;
    if (closeness < minCloseness || closeness > maxCloseness) return false;
    if (!(desiredGap?.matches(person) ?? true)) return false;
    if (!(this.lastSeen?.matches(lastSeen, today) ?? true)) return false;

    final personTagIds = {for (final tag in person.tags) tag.id};
    final byKind = <TagKind, Set<String>>{};
    for (final tag in tags) {
      (byKind[tag.kind] ??= {}).add(tag.id);
    }
    return byKind.values.every((ids) => ids.any(personTagIds.contains));
  }
}
