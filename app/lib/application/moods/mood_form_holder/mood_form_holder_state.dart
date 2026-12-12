part of 'mood_form_holder_cubit.dart';

@freezed
abstract class MoodFormHolderState with _$MoodFormHolderState {
  const factory MoodFormHolderState({
    required LocalMoment moment,

    /// Set when editing an existing mood.
    String? editingId,
    Score? score,
    @Default(<String>{}) Set<String> tagIds,
    @Default('') String note,
  }) = _MoodFormHolderState;

  const MoodFormHolderState._();

  bool get isEditing => editingId != null;

  bool get canSave => score != null;

  /// What the repository saves, or null while no score is picked.
  MoodInput? toInput() {
    final picked = score;
    if (picked == null) return null;
    return MoodInput(moment: moment, score: picked, note: note, tagIds: tagIds);
  }
}
