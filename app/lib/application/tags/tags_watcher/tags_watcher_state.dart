part of 'tags_watcher_cubit.dart';

@freezed
sealed class TagsWatcherState with _$TagsWatcherState {
  const factory TagsWatcherState.initial() = _Initial;
  const factory TagsWatcherState.inProgress() = _InProgress;

  /// Tags per kind, most used first. Every watched kind has an entry.
  const factory TagsWatcherState.success({
    required Map<TagKind, List<Tag>> tags,
  }) = _Success;
  const factory TagsWatcherState.failure() = _Failure;
}
