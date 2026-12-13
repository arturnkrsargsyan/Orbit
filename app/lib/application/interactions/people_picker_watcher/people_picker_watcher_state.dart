part of 'people_picker_watcher_cubit.dart';

enum PeoplePickerStatus { inProgress, success, failure }

@freezed
abstract class PeoplePickerWatcherState with _$PeoplePickerWatcherState {
  const factory PeoplePickerWatcherState({
    @Default(PeoplePickerStatus.inProgress) PeoplePickerStatus status,

    /// Everyone, archived included.
    @Default(<Person>[]) List<Person> people,

    /// Latest interaction per person ID.
    @Default(<String, LocalMoment>{}) Map<String, LocalMoment> lastContacts,
  }) = _PeoplePickerWatcherState;

  const PeoplePickerWatcherState._();

  /// One row of chips on a phone, roughly: more would wrap into a wall the
  /// eye has to search, which is what the search sheet is for.
  static const int chipCount = 6;

  /// The chips under "Who": the people you talk to most recently (closest
  /// first when there is no history yet), then anyone picked who isn't
  /// among them, so a pick from search stays visible. Archived people only
  /// appear when picked (vault: Log an interaction).
  List<Person> chips(Set<String> pickedIds) {
    final active = [
      for (final person in people)
        if (!person.isArchived) person,
    ];
    int byRecent(Person a, Person b) {
      final aLast = lastContacts[a.id];
      final bLast = lastContacts[b.id];
      if (aLast != null && bLast != null) return bLast.compareTo(aLast);
      if (aLast != null) return -1;
      if (bLast != null) return 1;
      return b.closeness.value.compareTo(a.closeness.value);
    }

    final usual = (active..sort(byRecent)).take(chipCount).toList();
    final usualIds = {for (final person in usual) person.id};
    return [
      ...usual,
      for (final person in people)
        if (pickedIds.contains(person.id) && !usualIds.contains(person.id))
          person,
    ];
  }

  /// The search sheet's list: without a [query], everyone not archived by
  /// name; with one, every name containing it, archived people last.
  List<Person> search(String query) {
    final needle = query.trim().toLowerCase();
    final found = [
      for (final person in people)
        if (needle.isEmpty
            ? !person.isArchived
            : person.name.toLowerCase().contains(needle))
          person,
    ];
    return found..sort((a, b) {
      if (a.isArchived != b.isArchived) return a.isArchived ? 1 : -1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  }

  /// Whether someone is already called exactly [query]: then the sheet
  /// doesn't offer to add them again.
  bool hasName(String query) {
    final name = query.trim().toLowerCase();
    return people.any((person) => person.name.toLowerCase() == name);
  }
}
