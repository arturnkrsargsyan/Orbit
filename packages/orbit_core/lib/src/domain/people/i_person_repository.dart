import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/people/person.dart';
import 'package:orbit_core/src/domain/people/person_input.dart';

/// No delete: people are archived instead (vault: D034).
abstract interface class IPersonRepository {
  /// Sorted by name. Archived people only when [includeArchived].
  Stream<Result<List<Person>>> watchAll({bool includeArchived = false});

  Stream<Result<Person>> watch(String id);

  FutureResult<Person> create(PersonInput input);

  FutureResult<Person> update(String id, PersonInput input);

  FutureResult<Unit> archive(String id);

  FutureResult<Unit> restore(String id);

  /// Who has a photo: person ID to a version that changes with the
  /// picture, so a screen knows what to load, and when again, without
  /// holding the pictures themselves.
  Stream<Result<Map<String, String>>> watchPhotoVersions();

  /// The JPEG of [personId]'s photo.
  FutureResult<Uint8List> loadPhoto(String personId);
}
