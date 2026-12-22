import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/core/value_objects/partial_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/people/person_photo.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';

part 'person_input.freezed.dart';

/// What the person form edits. Scores and dates are already validated value
/// objects; the repository checks the rest.
@freezed
abstract class PersonInput with _$PersonInput {
  const factory PersonInput({
    required String name,
    required Score closeness,
    Score? desiredCloseness,
    String? howWeMet,
    String? notes,
    @Default(PartialDate.empty) PartialDate birthday,
    @Default(PartialDate.empty) PartialDate metDate,

    /// IDs of tags of the [allowedTagKinds].
    @Default(<String>{}) Set<String> tagIds,
    @Default(PhotoUnchanged()) PhotoEdit photo,
  }) = _PersonInput;

  static const Set<TagKind> allowedTagKinds = {
    TagKind.group,
    TagKind.role,
    TagKind.trait,
    TagKind.habit,
    TagKind.feeling,
    TagKind.appearance,
  };
}
