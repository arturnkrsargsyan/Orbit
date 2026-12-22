import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/interactions/interaction_type.dart';

part 'interaction_input.freezed.dart';

/// What the "log an interaction" form edits. Only [participantIds] must be
/// filled; the rest has defaults (vault: Log an interaction).
@freezed
abstract class InteractionInput with _$InteractionInput {
  const factory InteractionInput({
    required LocalMoment moment,
    required Set<String> participantIds,
    @Default(InteractionType.inPerson) InteractionType type,
    Score? rating,
    String? wentWell,
    String? doDifferently,

    /// IDs of interaction and mistake tags.
    @Default(<String>{}) Set<String> tagIds,
    MoodAfterInput? moodAfter,
  }) = _InteractionInput;
}

/// The optional "mood after". Always ends up as a normal mood entry at the
/// interaction's time, linked to it.
@freezed
sealed class MoodAfterInput with _$MoodAfterInput {
  /// Written with the interaction: a new mood, or new values for the one
  /// it already has.
  const factory MoodAfterInput({
    required Score score,
    String? note,
    @Default(<String>{}) Set<String> tagIds,
  }) = WrittenMoodAfter;

  /// A mood logged on its own just before the interaction was (vault: D052).
  /// It keeps its score, tags and note; only its time and link change, so
  /// it stops counting as the mood *before*.
  const factory MoodAfterInput.existing(String moodId) = ExistingMoodAfter;
}
