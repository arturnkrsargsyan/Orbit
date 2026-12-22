import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';

abstract interface class ITagRepository {
  /// Tags of [kind] in your order (vault: D049); those you haven't placed
  /// after, most used first, then by label.
  Stream<Result<List<Tag>>> watchByKind(TagKind kind);

  /// The existing tag with this label (ignoring case and extra spaces), or
  /// a new one. The first spelling is kept.
  FutureResult<Tag> findOrCreate(TagKind kind, String label);

  /// Fails if another tag of the same kind already has this label.
  FutureResult<Tag> rename(String id, String label);

  /// Removes the tag and its links. Fails while relations use it as label.
  FutureResult<Unit> delete(String id);

  /// Marks a connection label as going both ways or one way (vault: D050).
  /// Fails for other kinds.
  FutureResult<Tag> setMutual(String id, {required bool mutual});

  /// Puts the tags of [kind] in the order of [ids], first to last. [ids]
  /// must be every active tag of that kind, so nothing is left unplaced
  /// by accident.
  FutureResult<Unit> reorder(TagKind kind, List<String> ids);
}
