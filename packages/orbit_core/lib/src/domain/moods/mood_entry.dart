import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';

part 'mood_entry.freezed.dart';

@freezed
abstract class MoodEntry with _$MoodEntry {
  const factory MoodEntry({
    required String id,
    required LocalMoment moment,
    required Score score,
    String? note,

    /// Mood tags.
    @Default(<Tag>[]) List<Tag> tags,

    /// Set when logged as "mood after" an interaction.
    String? interactionId,
  }) = _MoodEntry;
}
