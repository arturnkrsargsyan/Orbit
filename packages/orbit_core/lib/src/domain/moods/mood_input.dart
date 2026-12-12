import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';

part 'mood_input.freezed.dart';

@freezed
abstract class MoodInput with _$MoodInput {
  const factory MoodInput({
    required LocalMoment moment,
    required Score score,
    String? note,

    /// IDs of mood tags.
    @Default(<String>{}) Set<String> tagIds,
  }) = _MoodInput;
}
