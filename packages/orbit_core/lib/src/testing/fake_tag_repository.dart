import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/tags/i_tag_repository.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';

/// An in-memory [ITagRepository]. Tags are listed by label (no usage counts).
class FakeTagRepository implements ITagRepository {
  FakeTagRepository({List<Tag> tags = const []}) : _tags = [...tags];

  final List<Tag> _tags;
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Every tag, in creation order.
  List<Tag> get tags => List.unmodifiable(_tags);

  Tag? byId(String id) => _tags.where((t) => t.id == id).firstOrNull;

  @override
  Stream<Result<List<Tag>>> watchByKind(TagKind kind) {
    Result<List<Tag>> ofKind() => Right(
      _tags.where((t) => t.kind == kind).toList()..sort(
        (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
      ),
    );
    // A controller, not `async*`: cancelling must complete.
    late final StreamController<Result<List<Tag>>> controller;
    StreamSubscription<void>? changes;
    controller = StreamController<Result<List<Tag>>>(
      onListen: () {
        changes = _changes.stream.listen((_) => controller.add(ofKind()));
        controller.add(ofKind());
      },
      onCancel: () async {
        await changes?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  FutureResult<Tag> findOrCreate(TagKind kind, String label) async {
    final normalised = TagLabel.normalise(label);
    if (normalised.isEmpty) return const Left(ValidationFailure('No label'));
    final key = TagLabel.matchKey(normalised);
    final existing = _tags
        .where((t) => t.kind == kind && TagLabel.matchKey(t.label) == key)
        .firstOrNull;
    if (existing != null) return Right(existing);
    final tag = Tag(id: 'tag-${_nextId++}', kind: kind, label: normalised);
    _tags.add(tag);
    _changes.add(null);
    return Right(tag);
  }

  @override
  FutureResult<Tag> rename(String id, String label) async {
    final index = _tags.indexWhere((t) => t.id == id);
    if (index < 0) return Left(NotFoundFailure('No tag $id'));
    final renamed = _tags[index].copyWith(label: TagLabel.normalise(label));
    _tags[index] = renamed;
    _changes.add(null);
    return Right(renamed);
  }

  @override
  FutureResult<Unit> delete(String id) async {
    _tags.removeWhere((t) => t.id == id);
    _changes.add(null);
    return const Right(unit);
  }

  Future<void> dispose() => _changes.close();
}
