import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/interactions/interaction_type.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';

part 'interaction.freezed.dart';

@freezed
abstract class Interaction with _$Interaction {
  const factory Interaction({
    required String id,
    required LocalMoment moment,
    required InteractionType type,

    /// IDs of the people taken part; never empty.
    required Set<String> participantIds,
    Score? rating,
    String? wentWell,
    String? doDifferently,

    /// Interaction and mistake tags.
    @Default(<Tag>[]) List<Tag> tags,
    MoodEntry? moodAfter,
  }) = _Interaction;

  const Interaction._();

  List<Tag> get interactionTags => [
    for (final tag in tags)
      if (tag.kind == TagKind.interaction) tag,
  ];

  List<Tag> get mistakeTags => [
    for (final tag in tags)
      if (tag.kind == TagKind.mistake) tag,
  ];
}
