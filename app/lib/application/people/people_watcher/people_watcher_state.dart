part of 'people_watcher_cubit.dart';

enum PeopleStatus { inProgress, success, failure }

/// "Desired closeness" as a filter: the gap between how close you are and
/// how close you'd like to be says more than the number itself (D028).
enum DesiredGapFilter {
  /// Desired closeness above closeness.
  closer,

  /// Desired closeness below closeness.
  distance,

  /// Desired closeness set and equal to closeness.
  content,
}

/// Time since you last spoke. Each option includes people you've never
/// spoken to, except [never], which shows only them.
enum LastContactFilter {
  notInTwoWeeks(days: 14),
  notInAMonth(days: 30),
  never(days: null);

  const LastContactFilter({required this.days});

  /// More days than this since the last contact; null for [never].
  final int? days;
}

/// What the People list is narrowed to. Empty means everyone not archived.
@freezed
abstract class PeopleFilter with _$PeopleFilter {
  const factory PeopleFilter({
    /// Role, trait, interest and feeling tags. Tags of the same kind widen the
    /// list (friend OR colleague); different kinds narrow it (… AND kind).
    @Default(<Tag>{}) Set<Tag> tags,
    @Default(Score.min) int minCloseness,
    @Default(Score.max) int maxCloseness,
    DesiredGapFilter? desiredGap,
    LastContactFilter? lastContact,
    @Default(false) bool showArchived,
  }) = _PeopleFilter;

  const PeopleFilter._();

  bool get hasClosenessRange =>
      minCloseness != Score.min || maxCloseness != Score.max;

  /// How many filters are on, for the badge on the filter button.
  int get activeCount =>
      tags.length +
      (hasClosenessRange ? 1 : 0) +
      (desiredGap == null ? 0 : 1) +
      (lastContact == null ? 0 : 1) +
      (showArchived ? 1 : 0);

  bool get isEmpty => activeCount == 0;
}

@freezed
abstract class PeopleWatcherState with _$PeopleWatcherState {
  const factory PeopleWatcherState({
    /// For "days since last contact"; set again whenever data arrives.
    required LocalDate today,
    @Default(PeopleStatus.inProgress) PeopleStatus status,

    /// Everyone, archived included; [visible] narrows it down.
    @Default(<Person>[]) List<Person> people,

    /// Latest interaction per person ID; people never contacted are missing.
    @Default(<String, LocalMoment>{}) Map<String, LocalMoment> lastContacts,

    /// Each person's latest ratings, newest first, at most [latelyRatings].
    @Default(<String, List<Score>>{}) Map<String, List<Score>> recentRatings,
    @Default('') String query,
    @Default(PeopleFilter()) PeopleFilter filter,
    @Default(PeopleSort.name) PeopleSort sort,
  }) = _PeopleWatcherState;

  const PeopleWatcherState._();

  /// "Lately" is the average of this many latest rated interactions...
  static const int latelyRatings = 3;

  /// ...shown only from this many on: one rating says little about "how
  /// things are going" (Stage 04 answers).
  static const int latelyMinRatings = 2;

  /// How things went lately with [personId], rounded to a score, or null
  /// with too few ratings.
  Score? latelyFor(String personId) {
    final ratings = recentRatings[personId];
    if (ratings == null || ratings.length < latelyMinRatings) return null;
    final sum = ratings.fold<int>(0, (total, s) => total + s.value);
    return Score((sum / ratings.length).round());
  }

  /// Whether anyone was ever added (archived people count).
  bool get hasAnyone => people.isNotEmpty;

  /// The list as shown: searched, filtered and sorted. Done in memory, which
  /// stays instant for the few hundred people anyone tracks.
  List<Person> get visible {
    final search = query.trim().toLowerCase();
    final shown = [
      for (final person in people)
        if (person.name.toLowerCase().contains(search) && _passes(person))
          person,
    ];
    int byName(Person a, Person b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return shown..sort(switch (sort) {
      PeopleSort.name => byName,
      PeopleSort.closeness => (a, b) {
        final order = b.closeness.value.compareTo(a.closeness.value);
        return order != 0 ? order : byName(a, b);
      },
      PeopleSort.lastContact => (a, b) {
        final aLast = lastContacts[a.id];
        final bLast = lastContacts[b.id];
        if (aLast == null || bLast == null) {
          if (aLast == bLast) return byName(a, b);
          return aLast == null ? 1 : -1;
        }
        final order = bLast.compareTo(aLast);
        return order != 0 ? order : byName(a, b);
      },
    });
  }

  bool _passes(Person person) {
    if (person.isArchived != filter.showArchived) return false;

    final closeness = person.closeness.value;
    if (closeness < filter.minCloseness || closeness > filter.maxCloseness) {
      return false;
    }

    final gap = filter.desiredGap;
    if (gap != null) {
      final desired = person.desiredCloseness?.value;
      if (desired == null) return false;
      final matches = switch (gap) {
        DesiredGapFilter.closer => desired > closeness,
        DesiredGapFilter.distance => desired < closeness,
        DesiredGapFilter.content => desired == closeness,
      };
      if (!matches) return false;
    }

    final contactFilter = filter.lastContact;
    if (contactFilter != null) {
      final last = lastContacts[person.id];
      final days = contactFilter.days;
      final matches = days == null
          ? last == null
          : last == null || last.date.daysUntil(today) > days;
      if (!matches) return false;
    }

    // Same kind: any of them. Different kinds: all of them.
    final personTagIds = {for (final tag in person.tags) tag.id};
    final byKind = <TagKind, Set<String>>{};
    for (final tag in filter.tags) {
      (byKind[tag.kind] ??= {}).add(tag.id);
    }
    return byKind.values.every((ids) => ids.any(personTagIds.contains));
  }
}
