part of 'mood_tags_watcher_cubit.dart';

@freezed
sealed class MoodTagsWatcherState with _$MoodTagsWatcherState {
  const factory MoodTagsWatcherState.initial() = _Initial;
  const factory MoodTagsWatcherState.inProgress() = _InProgress;
  const factory MoodTagsWatcherState.success({required List<Tag> tags}) =
      _Success;
  const factory MoodTagsWatcherState.failure() = _Failure;
}
