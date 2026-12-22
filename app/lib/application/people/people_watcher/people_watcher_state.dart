part of 'people_watcher_cubit.dart';

enum PeopleStatus { inProgress, success, failure }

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

  bool get _isSearching => query.trim().isNotEmpty;

  /// Who stands out on the map: the same search and filters as [visible],
  /// less the archived part. Null without any, when everyone does.
  Set<String>? get standingOut {
    if (!_isSearching && filter.onMap.isEmpty) return null;
    return {
      for (final person in people)
        if (_passes(person, filter.onMap)) person.id,
    };
  }

  /// The tags people have, by kind, A to Z, for the filter sheet: no chip
  /// that would match nobody.
  Map<TagKind, List<Tag>> get usedTags {
    final byKind = <TagKind, Set<Tag>>{};
    for (final person in people) {
      for (final tag in person.tags) {
        (byKind[tag.kind] ??= {}).add(tag);
      }
    }
    return {
      for (final MapEntry(key: kind, value: tags) in byKind.entries)
        kind: tags.toList()
          ..sort(
            (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
          ),
    };
  }

  /// The list as shown: searched, filtered and sorted. Done in memory, which
  /// stays instant for the few hundred people anyone tracks.
  List<Person> get visible {
    final shown = [
      for (final person in people)
        if (_passes(person, filter)) person,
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

  bool _passes(Person person, PeopleFilter filter) =>
      person.name.toLowerCase().contains(query.trim().toLowerCase()) &&
      filter.matches(
        person,
        lastSeen: lastContacts[person.id]?.date,
        today: today,
      );
}
