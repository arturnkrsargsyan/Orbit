part of 'interaction_performer_cubit.dart';

@freezed
sealed class InteractionPerformerState with _$InteractionPerformerState {
  const factory InteractionPerformerState.initial() = _Initial;
  const factory InteractionPerformerState.inProgress() = _InProgress;
  const factory InteractionPerformerState.saved({
    required Interaction interaction,
  }) = _Saved;
  const factory InteractionPerformerState.deleted() = _Deleted;
  const factory InteractionPerformerState.failure({required String message}) =
      _Failure;
}
