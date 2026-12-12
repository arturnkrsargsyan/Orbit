import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';

part 'relation.freezed.dart';

/// "[fromPersonId] is [toPersonId]'s [label]", e.g. "Anna is Ben's teacher"
/// (vault: D005 Relations as sentences).
@freezed
abstract class Relation with _$Relation {
  const factory Relation({
    required String id,
    required String fromPersonId,
    required String toPersonId,

    /// A tag of kind relation.
    required Tag label,
    String? note,
  }) = _Relation;
}

@freezed
abstract class RelationInput with _$RelationInput {
  const factory RelationInput({
    required String fromPersonId,
    required String toPersonId,
    required String labelTagId,
    String? note,
  }) = _RelationInput;
}
