part of 'person_relations_watcher_cubit.dart';

enum PersonRelationsStatus { inProgress, success, failure }

@freezed
abstract class PersonRelationsWatcherState with _$PersonRelationsWatcherState {
  const factory PersonRelationsWatcherState({
    @Default(PersonRelationsStatus.inProgress) PersonRelationsStatus status,
    @Default(<Relation>[]) List<Relation> relations,

    /// Everyone, archived included, by id: connections to archived people
    /// stay (Stage 06 answers).
    @Default(<String, Person>{}) Map<String, Person> people,
  }) = _PersonRelationsWatcherState;

  const PersonRelationsWatcherState._();

  /// Relations whose people are both known, by the other person's name.
  /// One whose person was deleted from the device is left out.
  List<Relation> visibleFor(String personId) {
    String otherName(Relation r) {
      final otherId = r.fromPersonId == personId
          ? r.toPersonId
          : r.fromPersonId;
      return people[otherId]?.name.toLowerCase() ?? '';
    }

    return [
      for (final relation in relations)
        if (people.containsKey(relation.fromPersonId) &&
            people.containsKey(relation.toPersonId))
          relation,
    ]..sort((a, b) => otherName(a).compareTo(otherName(b)));
  }
}
