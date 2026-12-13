part of 'interaction_form_holder_cubit.dart';

@freezed
abstract class InteractionFormHolderState with _$InteractionFormHolderState {
  const factory InteractionFormHolderState({
    required LocalMoment moment,

    /// Set when editing an existing interaction.
    String? editingId,
    @Default(<String>{}) Set<String> participantIds,

    /// In person by default; no "last used" memory (Stage 05 answers).
    @Default(InteractionType.inPerson) InteractionType type,
    Score? rating,
    @Default('') String wentWell,
    @Default('') String doDifferently,

    /// Interaction and mistake tags.
    @Default(<String>{}) Set<String> tagIds,

    /// Whether the "Mood after" section is open. Open without a score
    /// saves no mood.
    @Default(false) bool showsMoodAfter,
    Score? moodScore,
    @Default(<String>{}) Set<String> moodTagIds,
    @Default('') String moodNote,
  }) = _InteractionFormHolderState;

  const InteractionFormHolderState._();

  bool get isEditing => editingId != null;

  bool get canSave => participantIds.isNotEmpty;

  /// What the repository saves, or null while nobody is picked.
  InteractionInput? toInput() {
    if (!canSave) return null;
    final score = moodScore;
    return InteractionInput(
      moment: moment,
      participantIds: participantIds,
      type: type,
      rating: rating,
      wentWell: _orNull(wentWell),
      doDifferently: _orNull(doDifferently),
      tagIds: tagIds,
      moodAfter: showsMoodAfter && score != null
          ? MoodAfterInput(
              score: score,
              note: _orNull(moodNote),
              tagIds: moodTagIds,
            )
          : null,
    );
  }

  static String? _orNull(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
