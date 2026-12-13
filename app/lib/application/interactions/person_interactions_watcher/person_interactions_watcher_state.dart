part of 'person_interactions_watcher_cubit.dart';

enum PersonInteractionsStatus { inProgress, success, failure }

@freezed
abstract class PersonInteractionsWatcherState
    with _$PersonInteractionsWatcherState {
  const factory PersonInteractionsWatcherState({
    @Default(PersonInteractionsStatus.inProgress)
    PersonInteractionsStatus status,

    /// Newest first.
    @Default(<Interaction>[]) List<Interaction> interactions,

    /// Everyone, archived included, by id.
    @Default(<String, Person>{}) Map<String, Person> people,
  }) = _PersonInteractionsWatcherState;

  const PersonInteractionsWatcherState._();

  /// The person page lists this many; the full timeline is Stage 06
  /// (Stage 05 answers).
  static const int recentCount = 5;

  List<Interaction> get recent => interactions.take(recentCount).toList();
}
