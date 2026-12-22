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

    /// The number picked for the mood after; none saves no mood.
    Score? moodScore,

    /// When editing: the mood after it already has. The form only changes
    /// its number, and hands its tags and note back untouched.
    MoodEntry? savedMood,

    /// A mood logged on its own shortly before, which may well be the mood
    /// after this interaction (vault: D052).
    MoodEntry? recentMood,

    /// Whether [recentMood] was taken as the mood after.
    @Default(false) bool usesRecentMood,

    /// Whether the time is still "now", as the form set it.
    @Default(true) bool isNow,

    /// Whether [moment] is on today's date.
    @Default(true) bool isToday,
  }) = _InteractionFormHolderState;

  const InteractionFormHolderState._();

  bool get isEditing => editingId != null;

  bool get canSave => participantIds.isNotEmpty;

  /// Whether any of the fields that wait under More is filled in.
  bool get hasMoreDetails => wentWell.isNotEmpty || tagIds.isNotEmpty;

  /// Asked right after: "How do you feel now?". Later it can only be
  /// remembered.
  bool get asksAboutNow => !isEditing && isToday;

  /// The recent mood is worth offering only while the interaction is "now":
  /// at an earlier time it would come after it by itself.
  bool get offersRecentMood =>
      recentMood != null && isNow && !usesRecentMood && moodScore == null;

  /// The number the mood after shows, picked here or taken over.
  Score? get shownMoodScore => usesRecentMood ? recentMood?.score : moodScore;

  MoodAfterInput? get _moodAfter {
    final recent = recentMood;
    if (usesRecentMood && recent != null) {
      return MoodAfterInput.existing(recent.id);
    }
    final score = moodScore;
    if (score == null) return null;
    return MoodAfterInput(
      score: score,
      note: savedMood?.note,
      tagIds: {for (final tag in savedMood?.tags ?? const <Tag>[]) tag.id},
    );
  }

  /// What the repository saves, or null while nobody is picked.
  InteractionInput? toInput() {
    if (!canSave) return null;
    return InteractionInput(
      moment: moment,
      participantIds: participantIds,
      type: type,
      rating: rating,
      wentWell: _orNull(wentWell),
      doDifferently: _orNull(doDifferently),
      tagIds: tagIds,
      moodAfter: _moodAfter,
    );
  }

  static String? _orNull(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
