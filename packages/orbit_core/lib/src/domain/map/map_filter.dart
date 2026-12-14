import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/map/map_person.dart';
import 'package:orbit_core/src/domain/map/people_map.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';

part 'map_filter.freezed.dart';

/// "Recently seen" as a filter, in the same steps the dots fade by
/// ([MapRecency]), so what you filter is what you see.
enum MapSeenFilter {
  /// Met within [MapPerson.recentDays].
  lastMonth({MapRecency.recent}),

  /// Not met within [MapPerson.recentDays], or never.
  notInAMonth({MapRecency.fading, MapRecency.faded}),

  /// Not met within [MapPerson.fadingDays], or never.
  notInThreeMonths({MapRecency.faded});

  const MapSeenFilter(this.recencies);

  final Set<MapRecency> recencies;
}

/// Who stands out on the map (vault: D037). Everyone else fades instead
/// of disappearing, so the map doesn't move. Empty means no filter.
@freezed
abstract class MapFilter with _$MapFilter {
  const factory MapFilter({
    /// Tags of the same kind widen (friend OR colleague); different kinds
    /// narrow (… AND kind), as on People.
    @Default(<Tag>{}) Set<Tag> tags,
    @Default(Score.min) int minCloseness,
    @Default(Score.max) int maxCloseness,
    MapSeenFilter? seen,
  }) = _MapFilter;

  const MapFilter._();

  bool get hasClosenessRange =>
      minCloseness != Score.min || maxCloseness != Score.max;

  /// How many filters are on, for the badge on the filter button.
  int get activeCount =>
      tags.length + (hasClosenessRange ? 1 : 0) + (seen == null ? 0 : 1);

  bool get isEmpty => activeCount == 0;

  bool matches(MapPerson person) {
    final closeness = person.closeness;
    if (closeness < minCloseness || closeness > maxCloseness) return false;

    final seen = this.seen;
    if (seen != null && !seen.recencies.contains(person.recency)) {
      return false;
    }

    final personTagIds = {for (final tag in person.person.tags) tag.id};
    final byKind = <TagKind, Set<String>>{};
    for (final tag in tags) {
      (byKind[tag.kind] ??= {}).add(tag.id);
    }
    return byKind.values.every((ids) => ids.any(personTagIds.contains));
  }

  /// Ids of the people on [map] who match; null without a filter, when
  /// everyone stands out.
  Set<String>? matchingIn(PeopleMap map) => isEmpty
      ? null
      : {
          for (final person in map.people)
            if (matches(person)) person.id,
        };
}
