part of 'mood_effect_watcher_cubit.dart';

@freezed
sealed class MoodEffectWatcherState with _$MoodEffectWatcherState {
  const factory MoodEffectWatcherState.inProgress() = _InProgress;
  const factory MoodEffectWatcherState.success(MoodEffect effect) = _Success;
  const factory MoodEffectWatcherState.failure() = _Failure;
}
