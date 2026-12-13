part of 'person_insights_watcher_cubit.dart';

@freezed
sealed class PersonInsightsWatcherState with _$PersonInsightsWatcherState {
  const factory PersonInsightsWatcherState.inProgress() = _InProgress;
  const factory PersonInsightsWatcherState.success({
    required PersonEffect effect,
    required PersonRhythm rhythm,
  }) = _Success;
  const factory PersonInsightsWatcherState.failure() = _Failure;
}
