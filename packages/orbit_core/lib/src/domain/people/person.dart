import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbit_core/src/domain/core/value_objects/partial_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';

part 'person.freezed.dart';

/// Someone in your orbit. Never deleted, only archived (vault: D034).
@freezed
abstract class Person with _$Person {
  const factory Person({
    required String id,
    required String name,
    required Score closeness,
    required DateTime createdAt,
    Score? desiredCloseness,
    String? howWeMet,
    String? notes,
    int? contactGoalDays,
    @Default(PartialDate.empty) PartialDate birthday,
    @Default(PartialDate.empty) PartialDate metDate,
    DateTime? archivedAt,

    /// Roles, traits, habits and feelings.
    @Default(<Tag>[]) List<Tag> tags,
  }) = _Person;

  const Person._();

  bool get isArchived => archivedAt != null;

  List<Tag> tagsOf(TagKind kind) => [
    for (final tag in tags)
      if (tag.kind == kind) tag,
  ];
}
