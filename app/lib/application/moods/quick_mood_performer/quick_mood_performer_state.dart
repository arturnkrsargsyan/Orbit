part of 'quick_mood_performer_cubit.dart';

@freezed
abstract class QuickMoodPerformerState with _$QuickMoodPerformerState {
  const factory QuickMoodPerformerState({
    /// The mood just saved with a tap, while it can still be corrected or
    /// undone; null once that has passed.
    MoodEntry? saved,

    /// Why the last tap or undo didn't work, in plain words.
    String? failure,
  }) = _QuickMoodPerformerState;
}
