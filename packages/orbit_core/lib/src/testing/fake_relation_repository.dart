import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/relations/i_relation_repository.dart';
import 'package:orbit_core/src/domain/relations/relation.dart';
import 'package:orbit_core/src/domain/tags/tag_kind.dart';
import 'package:orbit_core/src/testing/fake_tag_repository.dart';
import 'package:orbit_core/src/testing/fake_watch.dart';

/// An in-memory [IRelationRepository] with the real one's checks: two
/// different people and a relation label. Labels resolve through [tags].
class FakeRelationRepository implements IRelationRepository {
  FakeRelationRepository({FakeTagRepository? tags})
    : _tags = tags ?? FakeTagRepository();

  final FakeTagRepository _tags;
  final List<Relation> _relations = [];
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// When set, the next write fails with it (and clears it).
  Failure? failNextWrite;

  /// When set, every watch emits it instead of data.
  Failure? failWatch;

  List<Relation> get relations => List.unmodifiable(_relations);

  @override
  Stream<Result<List<Relation>>> watchForPerson(String personId) => fakeWatch(
    _changes.stream,
    () => [
      for (final relation in _relations)
        if (relation.fromPersonId == personId ||
            relation.toPersonId == personId)
          relation,
    ],
    failure: () => failWatch,
  );

  @override
  Stream<Result<List<Relation>>> watchAll() =>
      fakeWatch(_changes.stream, () => relations, failure: () => failWatch);

  @override
  FutureResult<Relation> create(RelationInput input) async {
    final checked = _check(input);
    return checked.map((relation) {
      final created = relation.copyWith(id: 'relation-${_nextId++}');
      _relations.add(created);
      _changes.add(null);
      return created;
    });
  }

  @override
  FutureResult<Relation> update(String id, RelationInput input) async {
    final index = _relations.indexWhere((r) => r.id == id);
    if (index < 0) return Left(NotFoundFailure('No relation $id'));
    return _check(input).map((relation) {
      final updated = relation.copyWith(id: id);
      _relations[index] = updated;
      _changes.add(null);
      return updated;
    });
  }

  @override
  FutureResult<Unit> delete(String id) async {
    final failure = _takeFailure();
    if (failure != null) return Left(failure);
    final before = _relations.length;
    _relations.removeWhere((r) => r.id == id);
    if (_relations.length == before) {
      return Left(NotFoundFailure('No relation $id'));
    }
    _changes.add(null);
    return const Right(unit);
  }

  /// The relation [input] describes (without an id yet), or why not.
  Result<Relation> _check(RelationInput input) {
    final failure = _takeFailure();
    if (failure != null) return Left(failure);
    if (input.fromPersonId == input.toPersonId) {
      return const Left(
        ValidationFailure('A relation needs two different people'),
      );
    }
    final label = _tags.byId(input.labelTagId);
    if (label == null || label.kind != TagKind.relation) {
      return const Left(ValidationFailure('Unknown relation label'));
    }
    final note = input.note?.trim();
    return Right(
      Relation(
        id: '',
        fromPersonId: input.fromPersonId,
        toPersonId: input.toPersonId,
        label: label,
        note: note == null || note.isEmpty ? null : note,
      ),
    );
  }

  Failure? _takeFailure() {
    final failure = failNextWrite;
    failNextWrite = null;
    return failure;
  }

  Future<void> dispose() => _changes.close();
}
