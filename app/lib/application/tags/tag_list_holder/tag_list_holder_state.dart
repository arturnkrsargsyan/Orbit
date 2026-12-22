part of 'tag_list_holder_cubit.dart';

/// What went wrong with the last change, for a message.
enum TagListProblem {
  /// Something failed while saving; the list shows what's stored.
  couldNotSave,

  /// A tag of this kind already has that label.
  alreadyExists,

  /// Connections use this label: it can't go while they do.
  usedByConnections,
}

@freezed
abstract class TagListHolderState with _$TagListHolderState {
  const factory TagListHolderState({
    /// In your order; the unplaced ones after, most used first.
    @Default(<Tag>[]) List<Tag> tags,
    @Default(false) bool isLoaded,
    @Default(false) bool loadFailed,

    /// Set by a failed change; cleared by [TagListHolderCubit.problemShown]
    /// so the same problem twice still shows twice.
    TagListProblem? problem,
  }) = _TagListHolderState;
}
