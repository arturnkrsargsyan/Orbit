part of 'person_tags_watcher_cubit.dart';

@freezed
sealed class PersonTagsWatcherState with _$PersonTagsWatcherState {
  const factory PersonTagsWatcherState.initial() = _Initial;
  const factory PersonTagsWatcherState.inProgress() = _InProgress;

  /// Tags per kind, most used first. Every person kind has an entry.
  const factory PersonTagsWatcherState.success({
    required Map<TagKind, List<Tag>> tags,
  }) = _Success;
  const factory PersonTagsWatcherState.failure() = _Failure;
}
