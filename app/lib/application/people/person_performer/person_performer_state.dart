part of 'person_performer_cubit.dart';

@freezed
sealed class PersonPerformerState with _$PersonPerformerState {
  const factory PersonPerformerState.initial() = _Initial;
  const factory PersonPerformerState.inProgress() = _InProgress;
  const factory PersonPerformerState.saved({required Person person}) = _Saved;
  const factory PersonPerformerState.archived() = _Archived;
  const factory PersonPerformerState.restored() = _Restored;
  const factory PersonPerformerState.failure({required String message}) =
      _Failure;
}
