part of 'mood_performer_cubit.dart';

@freezed
sealed class MoodPerformerState with _$MoodPerformerState {
  const factory MoodPerformerState.initial() = _Initial;
  const factory MoodPerformerState.inProgress() = _InProgress;
  const factory MoodPerformerState.saved({required MoodEntry entry}) = _Saved;
  const factory MoodPerformerState.deleted() = _Deleted;
  const factory MoodPerformerState.failure({required String message}) =
      _Failure;
}
