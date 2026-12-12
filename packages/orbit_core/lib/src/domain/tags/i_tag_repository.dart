import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';

abstract interface class ITagRepository {
  /// Tags of [kind], most used first, then by label. For autocomplete.
  Stream<Result<List<Tag>>> watchByKind(TagKind kind);

  /// The existing tag with this label (ignoring case and extra spaces), or
  /// a new one. The first spelling is kept.
  FutureResult<Tag> findOrCreate(TagKind kind, String label);

  /// Fails if another tag of the same kind already has this label.
  FutureResult<Tag> rename(String id, String label);

  /// Removes the tag and its links. Fails while relations use it as label.
  FutureResult<Unit> delete(String id);
}
