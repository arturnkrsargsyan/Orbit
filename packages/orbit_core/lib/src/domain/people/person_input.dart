import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/core/value_objects/partial_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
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

    /// IDs of group, role, trait, habit and feeling tags.
    @Default(<String>{}) Set<String> tagIds,
  }) = _PersonInput;

  static const Set<TagKind> allowedTagKinds = {
    TagKind.group,
    TagKind.role,
    TagKind.trait,
    TagKind.habit,
    TagKind.feeling,
  };
}
