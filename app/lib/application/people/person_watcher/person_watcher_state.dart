part of 'person_watcher_cubit.dart';

@freezed
sealed class PersonWatcherState with _$PersonWatcherState {
  const factory PersonWatcherState.initial() = _Initial;
  const factory PersonWatcherState.inProgress() = _InProgress;
  const factory PersonWatcherState.success({required Person person}) = _Success;
  const factory PersonWatcherState.failure() = _Failure;
}
